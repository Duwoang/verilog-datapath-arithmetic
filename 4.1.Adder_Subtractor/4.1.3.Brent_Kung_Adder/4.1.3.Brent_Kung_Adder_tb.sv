`timescale 1ns/1ps

module tb_bka_addsub;

    parameter WIDTH = 32;

    reg  [WIDTH-1:0] a, b;
    reg              ctrl, a_signed, b_signed;
    wire [WIDTH+1:0] result;
    wire             cout, borrow, overflow;

    // Non-power-of-2 width: exercises the incomplete prefix tree
    reg  [9:0] a10, b10;
    reg        ctrl10, as10, bs10;
    wire [11:0] res10;
    wire       cout10, borrow10, ovf10;

    reg  [7:0] a8, b8;
    reg        ctrl8, as8, bs8;
    wire [9:0] res8;
    wire       cout8, borrow8, ovf8;

    integer errors;

    //========================================
    // DUT
    //========================================
    bka_addsub #(.WIDTH(WIDTH)) DUT (
        .a(a), .b(b), .ctrl(ctrl),
        .a_signed(a_signed), .b_signed(b_signed),
        .result(result), 
        .cout(cout), .borrow(borrow), .overflow(overflow)
    );

    bka_addsub #(.WIDTH(10)) DUT10 (
        .a(a10), .b(b10), .ctrl(ctrl10),
        .a_signed(as10), .b_signed(bs10),
        .result(res10), .cout(cout10), .borrow(borrow10), .overflow(ovf10)
    );

    bka_addsub #(.WIDTH(8)) DUT8 (
        .a(a8), .b(b8), .ctrl(ctrl8),
        .a_signed(as8), .b_signed(bs8),
        .result(res8), .cout(cout8), .borrow(borrow8), .overflow(ovf8)
    );

    //========================================
    // TEST TASK
    //========================================
    task check;
        input integer id;
        input [WIDTH-1:0] ta, tb;
        input tctrl, tas, tbs;

        reg [WIDTH+1:0] exp;
        reg signed [WIDTH+2:0] sa, sb, sexp;   // independent reference: true signed value
        reg [WIDTH:0]    tmp;
        reg              ec, eborrow, eoverflow;

        begin
            a = ta; b = tb;
            ctrl = tctrl; a_signed = tas; b_signed = tbs;
            #1;
            // Reference model: exact integer value in WIDTH+3 bits (no a + ~b + 1 trick)
            sa   = tas ? $signed({{3{ta[WIDTH-1]}}, ta}) : $signed({3'b000, ta});
            sb   = tbs ? $signed({{3{tb[WIDTH-1]}}, tb}) : $signed({3'b000, tb});
            sexp = tctrl ? (sa - sb) : (sa + sb);
            exp  = sexp[WIDTH+1:0];

            // Cout (carry-out of the WIDTH-bit operation): add -> sum >= 2^W, sub -> a >= b
            tmp = {1'b0, ta} + {1'b0, tb};
            ec  = tctrl ? (ta >= tb) : tmp[WIDTH];

            // Borrow: U - U only
            eborrow = tctrl && !tas && !tbs && (ta < tb);

            // Overflow: S + S / S - S only
            eoverflow = tas && tbs && (sexp[WIDTH+2:WIDTH-1] != {4{sexp[WIDTH+2]}});   // value outside [-2^(W-1), 2^(W-1)-1]

            // Compare
            if ((result !== exp) || (cout !== ec) || (borrow !== eborrow) || (overflow !== eoverflow)) begin
                $display("CASE %0d : FAIL", id);
                errors = errors + 1;
            end
            else
                $display("CASE %0d : PASS", id);
        end
    endtask

    //========================================
    // TEST CASES
    //========================================
    initial begin
        errors = 0;

        // U + U
        check(1, 5, 3, 0, 0, 0);
        check(2, {WIDTH{1'b1}}, 1, 0, 0, 0);

        // U - U
        check(3, 10, 3, 1, 0, 0);
        check(4, 3, 7, 1, 0, 0);

        // S + S
        check(5, 5, 3, 0, 1, 1);
        check(6, {1'b0,{(WIDTH-1){1'b1}}}, 1, 0, 1, 1);

        // S - S
        check(7, 5, 3, 1, 1, 1);
        check(8, {1'b1,{(WIDTH-1){1'b0}}}, 1, 1, 1, 1);

        // MIXED
        check(9,  5, 3, 0, 1, 0);   // S + U
        check(10, 5, 3, 0, 0, 1);   // U + S
        check(11, 5, 3, 1, 1, 0);   // S - U
        check(12, 5, 3, 1, 0, 1);   // U - S

        // Exhaustive W=8 across all 8 (ctrl, a_signed, b_signed) modes
        begin : EXH_W8
            integer m, ia, ib;
            reg [9:0] exp8;
            integer va8, vb8, vr8;   // independent reference: plain integers
            reg [8:0] tmp8;
            reg ec8, ebor8, eovf8;
            for (m = 0; m < 8; m = m + 1) begin
                ctrl8 = m[2]; as8 = m[1]; bs8 = m[0];
                for (ia = 0; ia < 256; ia = ia + 1) begin
                    for (ib = 0; ib < 256; ib = ib + 1) begin
                        a8 = ia[7:0]; b8 = ib[7:0];
                        #1;
                        va8  = (as8 && a8[7]) ? ia - 256 : ia;
                        vb8  = (bs8 && b8[7]) ? ib - 256 : ib;
                        vr8  = ctrl8 ? (va8 - vb8) : (va8 + vb8);
                        exp8 = vr8[9:0];
                        tmp8 = {1'b0, a8} + {1'b0, b8};
                        ec8  = ctrl8 ? (a8 >= b8) : tmp8[8];
                        ebor8 = ctrl8 && !as8 && !bs8 && (a8 < b8);
                        eovf8 = as8 && bs8 && ((vr8 < -128) || (vr8 > 127));
                        if ((res8 !== exp8) || (cout8 !== ec8) || (borrow8 !== ebor8) || (ovf8 !== eovf8)) begin
                            if (errors < 10)
                                $display("EXH FAIL: m=%0d a=%0d b=%0d got=(%h,%b,%b,%b) exp=(%h,%b,%b,%b)",
                                         m, a8, b8, res8, cout8, borrow8, ovf8, exp8, ec8, ebor8, eovf8);
                            errors = errors + 1;
                        end
                    end
                end
            end
        end

        // Exhaustive W=10 (non-power-of-2) across all 8 modes
        begin : EXH_W10
            integer m, ia, ib, va, vb, vr;
            reg [11:0] expn;
            reg [10:0]   tmpn;
            reg ecn, eborn, eovfn;
            for (m = 0; m < 8; m = m + 1) begin
                ctrl10 = m[2]; as10 = m[1]; bs10 = m[0];
                for (ia = 0; ia < 1024; ia = ia + 1) begin
                    for (ib = 0; ib < 1024; ib = ib + 1) begin
                        a10 = ia[9:0]; b10 = ib[9:0];
                        #1;
                        va    = (as10 && a10[9]) ? ia - 1024 : ia;
                        vb    = (bs10 && b10[9]) ? ib - 1024 : ib;
                        vr    = ctrl10 ? (va - vb) : (va + vb);
                        expn  = vr[11:0];
                        tmpn  = {1'b0, a10} + {1'b0, b10};
                        ecn   = ctrl10 ? (a10 >= b10) : tmpn[10];
                        eborn = ctrl10 && !as10 && !bs10 && (a10 < b10);
                        eovfn = as10 && bs10 && ((vr < -512) || (vr > 511));
                        if ((res10 !== expn) || (cout10 !== ecn) || (borrow10 !== eborn) || (ovf10 !== eovfn)) begin
                            if (errors < 10)
                                $display("EXH_W10 FAIL: m=%0d a=%0d b=%0d got=(%h,%b,%b,%b) exp=(%h,%b,%b,%b)",
                                         m, a10, b10, res10, cout10, borrow10, ovf10, expn, ecn, eborn, eovfn);
                            errors = errors + 1;
                        end
                    end
                end
            end
        end

        if (errors == 0) begin
            $display("EXH_W8: 524288 vectors, 0 mismatches");
            $display("EXH_W10: 8388608 vectors, 0 mismatches");
            $display("ALL TESTS PASSED");
        end
        else
            $fatal(1, "FAILED: %0d ERRORS", errors);

        $finish;
    end

endmodule
