`timescale 1ns/1ps

module tb_csa_addsub;

    parameter WIDTH = 32;

    reg [WIDTH-1:0]   a,b,c;
    reg               a_signed,b_signed,c_signed;
    reg               sub_a,sub_b,sub_c;
    wire [WIDTH+2:0]  result;
    wire              cout,borrow,overflow;

    reg  [3:0]        a4, b4, c4;
    reg               as4, bs4, cs4, sa4, sb4, sc4;
    wire [6:0]        res4;
    wire              cout4, borrow4, ovf4;

    integer           errors;

    //========================================
    // DUT
    //========================================
    csa_addsub #(.WIDTH(WIDTH)) DUT (
        .a(a),.b(b),.c(c),
        .a_signed(a_signed),.b_signed(b_signed),.c_signed(c_signed),
        .sub_a(sub_a),.sub_b(sub_b),.sub_c(sub_c),
        .result(result),
        .cout(cout),.borrow(borrow),.overflow(overflow)
    );

    csa_addsub #(.WIDTH(4)) DUT4 (
        .a(a4), .b(b4), .c(c4),
        .a_signed(as4), .b_signed(bs4), .c_signed(cs4),
        .sub_a(sa4), .sub_b(sb4), .sub_c(sc4),
        .result(res4), .cout(cout4), .borrow(borrow4), .overflow(ovf4)
    );

    //========================================
    // TEST TASK
    //========================================
    task check;
        input integer id;
        input [WIDTH-1:0] ta,tb,tc;
        input tas,tbs,tcs;
        input tsa,tsb,tsc;

        reg signed [WIDTH+2:0] sa,sb,sc,exp;
        reg [WIDTH+2:0] ua,ub,uc,uexp;
        reg ec,eb,eo;

        begin
            a=ta; b=tb; c=tc;
            a_signed=tas; b_signed=tbs; c_signed=tcs;
            sub_a=tsa; sub_b=tsb; sub_c=tsc;
            #1;

            // Sign / zero extension
            sa=tas ? $signed({{3{ta[WIDTH-1]}},ta}) : $signed({3'b000,ta});
            sb=tbs ? $signed({{3{tb[WIDTH-1]}},tb}) : $signed({3'b000,tb});
            sc=tcs ? $signed({{3{tc[WIDTH-1]}},tc}) : $signed({3'b000,tc});

            // Expected full result
            exp=(tsa ? -sa:sa)+(tsb ? -sb:sb)+(tsc ? -sc:sc);

            // Expected unsigned result
            ua={{3{1'b0}},ta}; ub={{3{1'b0}},tb}; uc={{3{1'b0}},tc};
            uexp=(tsa ? -ua:ua)+(tsb ? -ub:ub)+(tsc ? -uc:uc);

            // Flags
            // cout: U+U+U sum >= 2^WIDTH (does not fit in WIDTH bits)
            ec=!tas&&!tbs&&!tcs&&!tsa&&!tsb&&!tsc&&(|uexp[WIDTH+2:WIDTH]);
            eb=!tas&&!tbs&&!tcs&&(tsa||tsb||tsc)&&uexp[WIDTH+2];
            eo=tas&&tbs&&tcs&&(exp[WIDTH+2:WIDTH]!={3{exp[WIDTH-1]}});

            // Compare
            if ((result!==exp)||(cout!==ec)||(borrow!==eb)||(overflow!==eo)) begin
                $display("CASE %0d : FAIL",id);
                errors=errors+1;
            end
            else $display("CASE %0d : PASS",id);
        end
    endtask

    //========================================
    // TEST CASES
    //========================================
    initial begin
        errors=0;

        // U + U + U
        check(1,5,3,2,0,0,0,0,0,0);
        check(2,{WIDTH{1'b1}},1,1,0,0,0,0,0,0);
        check(17,{WIDTH{1'b1}},{WIDTH{1'b1}},{WIDTH{1'b1}},0,0,0,0,0,0); // max+max+max: sum >= 2^(WIDTH+1), cout = 1

        // U - U + U
        check(3,10,3,2,0,0,0,0,1,0);
        check(4,3,7,2,0,0,0,0,1,0);

        // U + U - U
        check(5,5,3,10,0,0,0,0,0,1);

        // U - U - U
        check(6,3,5,2,0,0,0,0,1,1);

        // S + S + S
        check(7,5,3,2,1,1,1,0,0,0);

        // S - S + S
        check(8,5,3,2,1,1,1,0,1,0);

        // S + S - S
        check(9,5,3,2,1,1,1,0,0,1);

        // S - S - S
        check(10,5,3,2,1,1,1,0,1,1);

        // MIXED
        check(11,5,3,2,1,0,1,0,1,0);
        check(12,5,3,2,0,1,0,0,0,1);

        // SUB_A cases (-A + B + C, -A + B - C)
        check(13,10,3,2,0,0,0,1,0,0); // -10 + 3 + 2 = -5 (borrow)
        check(14,4,3,2,0,0,0,1,0,0);  // -4 + 3 + 2 = 1 (no borrow)
        check(15,2,10,3,0,0,0,1,0,1); // -2 + 10 - 3 = 5 (no borrow)
        check(16,8,5,3,0,0,0,1,0,1);  // -8 + 5 - 3 = -6 (borrow)

        // Exhaustive W=4 across all 64 (signed/sub) modes (262,144 cases)
        begin : EXH_W4
            integer m, ia, ib, ic;
            reg signed [6:0] sa_v, sb_v, sc_v, exp4;
            reg [6:0] ua_v, ub_v, uc_v, uexp4;
            reg ec4, eb4, eo4;
            for (m = 0; m < 64; m = m + 1) begin
                as4 = m[5]; bs4 = m[4]; cs4 = m[3];
                sa4 = m[2]; sb4 = m[1]; sc4 = m[0];
                for (ia = 0; ia < 16; ia = ia + 1) begin
                    for (ib = 0; ib < 16; ib = ib + 1) begin
                        for (ic = 0; ic < 16; ic = ic + 1) begin
                            a4 = ia[3:0]; b4 = ib[3:0]; c4 = ic[3:0];
                            #1;
                            sa_v = as4 ? $signed({{3{a4[3]}}, a4}) : $signed({3'b000, a4});
                            sb_v = bs4 ? $signed({{3{b4[3]}}, b4}) : $signed({3'b000, b4});
                            sc_v = cs4 ? $signed({{3{c4[3]}}, c4}) : $signed({3'b000, c4});
                            exp4 = (sa4 ? -sa_v : sa_v) + (sb4 ? -sb_v : sb_v) + (sc4 ? -sc_v : sc_v);
                            ua_v = {3'b000, a4}; ub_v = {3'b000, b4}; uc_v = {3'b000, c4};
                            uexp4 = (sa4 ? -ua_v : ua_v) + (sb4 ? -ub_v : ub_v) + (sc4 ? -uc_v : uc_v);
                            ec4 = !as4 && !bs4 && !cs4 && !sa4 && !sb4 && !sc4 && (|uexp4[6:4]);
                            eb4 = !as4 && !bs4 && !cs4 && (sa4 || sb4 || sc4) && uexp4[6];
                            eo4 = as4 && bs4 && cs4 && (exp4[6:4] != {3{exp4[3]}});
                            if ((res4 !== exp4) || (cout4 !== ec4) || (borrow4 !== eb4) || (ovf4 !== eo4)) begin
                                if (errors < 10)
                                    $display("EXH FAIL: m=%0d a=%0d b=%0d c=%0d", m, a4, b4, c4);
                                errors = errors + 1;
                            end
                        end
                    end
                end
            end
        end

        if (errors == 0) begin
            $display("EXH_W4: 262144 vectors, 0 mismatches");
            $display("ALL TESTS PASSED");
        end
        else $fatal(1, "FAILED: %0d ERRORS", errors);

        $finish;
    end

endmodule
