`timescale 1ns/1ps

module tb_rca_addsub;

    parameter WIDTH = 32;

    reg  [WIDTH-1:0] a, b;
    reg  ctrl, a_signed, b_signed;

    wire [WIDTH+1:0] result;
    wire cout, borrow, overflow;

    reg  [7:0] a8, b8;
    reg        ctrl8, as8, bs8;
    wire [9:0] res8;
    wire       cout8, borrow8, ovf8;

    integer errors;

    //========================================
    // DUT
    //========================================
    rca_addsub #(.WIDTH(WIDTH)) DUT (
        .a(a), .b(b),
        .ctrl(ctrl),
        .a_signed(a_signed),
        .b_signed(b_signed),
        .result(result),
        .cout(cout),
        .borrow(borrow),
        .overflow(overflow)
    );

    rca_addsub #(.WIDTH(8)) DUT8 (
        .a(a8), .b(b8),
        .ctrl(ctrl8),
        .a_signed(as8),
        .b_signed(bs8),
        .result(res8),
        .cout(cout8),
        .borrow(borrow8),
        .overflow(ovf8)
    );


    //========================================
    // CHECK
    //========================================
    task check;
        input integer id;
        input [WIDTH-1:0] ta, tb;
        input tctrl, tas, tbs;
        // expected
        reg [WIDTH+1:0] ea, eb, exp;
        reg [WIDTH:0]   tmp;
        reg ec, eborrow, eoverflow;

        begin
            a = ta; b = tb;
            ctrl = tctrl;
            a_signed = tas;
            b_signed = tbs;
            #1;

            // Extension
            ea = tas ? {{2{ta[WIDTH-1]}},ta} : {{2{1'b0}},ta};
            eb = tbs ? {{2{tb[WIDTH-1]}},tb} : {{2{1'b0}},tb};

            // Expected result
            exp = tctrl ? ea + (~eb) + 1'b1 : ea + eb;

            // Flags
            // Cout: U + U / U - U
            if (!tctrl)
                tmp = {1'b0, ta} + {1'b0, tb};  // add
            else
                tmp = {1'b0, ta} + {1'b0, ~tb} + 1'b1;  // sub
            ec = tmp[WIDTH];

            // Borrow: U - U
            eborrow = tctrl && !tas && !tbs && (ta < tb);   //  check  phép trừ, a b unsig, a < b -> mới có borrow\

            // Signed overflow: S + S / S - S
            eoverflow = tas && tbs &&           // check signed, check add/sub
            (tctrl
            ? (ta[WIDTH-1] ^ tb[WIDTH-1]) &     // nếu add thì overflow khi ab cùng dấu, kqua khác dấu
            (exp[WIDTH-1] ^ ta[WIDTH-1])
            : ~(ta[WIDTH-1] ^ tb[WIDTH-1]) &    // nếu sub thì overflow khi ab trái dấu, kqua cùng dấu a
            (exp[WIDTH-1] ^ ta[WIDTH-1]));

            // Compare
            if ((result !== exp) || (cout !== ec) || (borrow !== eborrow) || (overflow !== eoverflow)) begin
                $display("CASE %0d : FAIL (got res=%h cout=%b borrow=%b ovf=%b, exp res=%h cout=%b borrow=%b ovf=%b)",
                         id, result, cout, borrow, overflow, exp, ec, eborrow, eoverflow);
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

        check(1, 5, 3, 0, 0, 0);                  // U + U
        check(2, {WIDTH{1'b1}}, 1, 0, 0, 0);     // U + U, cout

        check(3, 10, 3, 1, 0, 0);               // U - U
        check(4, 3, 7, 1, 0, 0);                // U - U, borrow

        check(5, -5, 3, 0, 1, 1);               // S + S
        check(6, -3, 7, 1, 1, 1);               // S - S

        check(7, -3, 5, 0, 1, 0);               // S + U
        check(8, 5, -3, 1, 0, 1);               // U - S

        // Exhaustive W=8 across all 8 (ctrl, a_signed, b_signed) modes
        begin : EXH_W8
            integer m, ia, ib;
            reg [9:0] ea8, eb8, exp8;
            reg [8:0] tmp8;
            reg ec8, ebor8, eovf8;
            for (m = 0; m < 8; m = m + 1) begin
                ctrl8 = m[2]; as8 = m[1]; bs8 = m[0];
                for (ia = 0; ia < 256; ia = ia + 1) begin
                    for (ib = 0; ib < 256; ib = ib + 1) begin
                        a8 = ia[7:0]; b8 = ib[7:0];
                        #1;
                        ea8  = as8 ? {{2{a8[7]}}, a8} : {2'b00, a8};
                        eb8  = bs8 ? {{2{b8[7]}}, b8} : {2'b00, b8};
                        exp8 = ctrl8 ? (ea8 + ~eb8 + 10'd1) : (ea8 + eb8);
                        tmp8 = ctrl8 ? ({1'b0, a8} + {1'b0, ~b8} + 9'd1) : ({1'b0, a8} + {1'b0, b8});
                        ec8  = tmp8[8];
                        ebor8 = ctrl8 && !as8 && !bs8 && (a8 < b8);
                        eovf8 = as8 && bs8 && (ctrl8 ? ((a8[7]^b8[7]) & (exp8[7]^a8[7])) : (~(a8[7]^b8[7]) & (exp8[7]^a8[7])));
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

        if (errors == 0) begin
            $display("EXH_W8: 524288 vectors, 0 mismatches");
            $display("ALL TESTS PASSED");
        end
        else
            $fatal(1, "FAILED: %0d ERRORS", errors);

        $finish;
    end

endmodule
