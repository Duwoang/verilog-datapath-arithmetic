`timescale 1ns/1ps

module tb_srt_radix4_divider;

    parameter WIDTH = 8;

    reg  [WIDTH-1:0] a, b;
    reg              a_signed, b_signed;
    reg              clk, rst, start;
    wire [WIDTH-1:0] quotient, remainder;
    wire             div_by_zero, done;

    integer errors;

    srt_radix4_divider #(.WIDTH(WIDTH)) DUT (
        .a(a), .b(b),
        .a_signed(a_signed), .b_signed(b_signed),
        .clk(clk), .rst(rst), .start(start),
        .quotient(quotient), .remainder(remainder),
        .div_by_zero(div_by_zero), .done(done)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task run_case;
        input integer id;
        input [WIDTH-1:0] ta, tb;
        input tas, tbs;
        reg signed [WIDTH:0] ea, eb, exp_q, exp_r;
        begin
            @(negedge clk);
            a = ta; b = tb;
            a_signed = tas; b_signed = tbs;
            start = 1'b1;
            @(negedge clk);
            start = 1'b0;

            wait (done === 1'b1);
            @(negedge clk);

            if (tb == 0) begin
                if (!div_by_zero) begin
                    $display("FAIL [Case %0d]: div_by_zero not asserted", id);
                    errors = errors + 1;
                end else begin
                    $display("PASS [Case %0d]: div_by_zero asserted", id);
                end
            end else begin
                ea    = tas ? $signed({ta[WIDTH-1], ta}) : $signed({1'b0, ta});
                eb    = tbs ? $signed({tb[WIDTH-1], tb}) : $signed({1'b0, tb});
                exp_q = ea / eb;
                exp_r = ea % eb;

                if (quotient !== exp_q[WIDTH-1:0] || remainder !== exp_r[WIDTH-1:0]) begin
                    $display("FAIL [Case %0d]: %0d / %0d -> q=%0d r=%0d, expected q=%0d r=%0d",
                             id, ea, eb, $signed(quotient), $signed(remainder), exp_q, exp_r);
                    errors = errors + 1;
                end else begin
                    // print the mathematical values (quotient/remainder bits match them)
                    $display("PASS [Case %0d]: %0d / %0d -> q=%0d r=%0d",
                             id, ea, eb, exp_q, exp_r);
                end
            end
        end
    endtask

    initial begin
        errors = 0;
        rst = 1'b1; start = 1'b0;
        a = 0; b = 0; a_signed = 0; b_signed = 0;
        #20;
        @(negedge clk);
        rst = 1'b0;

        run_case(1, 8'd100,  8'd7,   1'b0, 1'b0);
        run_case(2, 8'd255,  8'd16,  1'b0, 1'b0);
        run_case(3, -8'sd53, 8'sd8,  1'b1, 1'b1);
        run_case(4, -8'sd53, -8'sd8, 1'b1, 1'b1);
        run_case(5, 8'sd53,  -8'sd8, 1'b1, 1'b1);
        run_case(6, 8'd42,   8'd0,   1'b0, 1'b0);
        run_case(7, 8'd171,  8'd1,   1'b0, 1'b0); // Regression for large dividend

        // Exhaustive W=8 across all 4 signed/unsigned modes (b != 0)
        begin : EXH_W8
            integer m, ia, ib;
            reg signed [WIDTH:0] ea, eb, exp_q, exp_r;
            for (m = 0; m < 4; m = m + 1) begin
                for (ia = 0; ia < 256; ia = ia + 1) begin
                    for (ib = 1; ib < 256; ib = ib + 1) begin
                        @(negedge clk);
                        a = ia[7:0]; b = ib[7:0];
                        a_signed = m[1]; b_signed = m[0];
                        start = 1'b1;
                        @(negedge clk);
                        start = 1'b0;
                        wait (done === 1'b1);
                        @(negedge clk);
                        ea    = m[1] ? $signed({a[WIDTH-1], a}) : $signed({1'b0, a});
                        eb    = m[0] ? $signed({b[WIDTH-1], b}) : $signed({1'b0, b});
                        exp_q = ea / eb;
                        exp_r = ea % eb;
                        if (quotient !== exp_q[WIDTH-1:0] || remainder !== exp_r[WIDTH-1:0] || div_by_zero !== 1'b0) begin
                            if (errors < 10)
                                $display("EXH FAIL: m=%0d a=%0d b=%0d q=%h r=%h exp_q=%h exp_r=%h",
                                         m, ea, eb, quotient, remainder, exp_q[WIDTH-1:0], exp_r[WIDTH-1:0]);
                            errors = errors + 1;
                        end
                    end
                end
            end
        end

        if (errors == 0) begin
            $display("EXH_W8: 261120 vectors, 0 mismatches");
            $display("ALL TESTS PASSED");
        end
        else
            $fatal(1, "FAILED: %0d ERRORS", errors);

        $finish;
    end

endmodule
