`timescale 1ns/1ps

module tb_booth_radix2;

    parameter WIDTH = 8;

    reg  [WIDTH-1:0]   a, b;
    reg                a_signed, b_signed;
    reg                clk, rst, start;
    wire [2*WIDTH-1:0] result;
    wire               done;

    integer errors;

    booth_radix2 #(.WIDTH(WIDTH)) DUT (
        .a(a),
        .b(b),
        .a_signed(a_signed),
        .b_signed(b_signed),
        .clk(clk),
        .rst(rst),
        .start(start),
        .result(result),
        .done(done)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task run_case;
        input integer id;
        input [WIDTH-1:0] ta, tb;
        input tas, tbs;
        reg signed [2*WIDTH:0] ea, eb, exp;
        begin
            @(negedge clk);
            a = ta;
            b = tb;
            a_signed = tas;
            b_signed = tbs;
            start = 1'b1;
            @(negedge clk);
            start = 1'b0;

            wait (done === 1'b1);
            @(negedge clk);

            ea  = tas ? $signed({{(WIDTH+1){ta[WIDTH-1]}}, ta}) : $signed({{(WIDTH+1){1'b0}}, ta});
            eb  = tbs ? $signed({{(WIDTH+1){tb[WIDTH-1]}}, tb}) : $signed({{(WIDTH+1){1'b0}}, tb});
            exp = ea * eb;

            if (result !== exp[2*WIDTH-1:0]) begin
                $display("FAIL [Case %0d]: a=%0d (s=%0b) * b=%0d (s=%0b) -> got %0d (0x%h), expected %0d (0x%h)",
                         id, ea, tas, eb, tbs, $signed(result), result, exp, exp[2*WIDTH-1:0]);
                errors = errors + 1;
            end else begin
                if (tas || tbs)
                    $display("PASS [Case %0d]: %0d * %0d = %0d (0x%h)", id, ea, eb, $signed(result), result);
                else
                    $display("PASS [Case %0d]: %0d * %0d = %0d (0x%h)", id, ea, eb, result, result);
            end
        end
    endtask

    initial begin
        errors   = 0;
        rst      = 1'b1;
        start    = 1'b0;
        a        = 0;
        b        = 0;
        a_signed = 0;
        b_signed = 0;
        #20;
        @(negedge clk);
        rst = 1'b0;

        // Unsigned x Unsigned
        run_case(1, 8'd13,  8'd11,  1'b0, 1'b0);
        run_case(2, 8'd255, 8'd255, 1'b0, 1'b0);
        run_case(3, 8'd0,   8'd123, 1'b0, 1'b0);

        // Signed x Signed
        run_case(4, -8'sd12, 8'sd9,   1'b1, 1'b1);
        run_case(5, -8'sd15, -8'sd10, 1'b1, 1'b1);
        run_case(6, -8'sd128, 8'sd2,  1'b1, 1'b1);

        // Mixed Signed / Unsigned
        run_case(7, -8'sd7, 8'd200, 1'b1, 1'b0);
        run_case(8, 8'd200, -8'sd3, 1'b0, 1'b1);
        run_case(9, 8'd1,   8'd128, 1'b0, 1'b0);
        run_case(10, 8'd128, 8'd128, 1'b0, 1'b0);

        // Exhaustive W=8 across all 4 signed/unsigned modes (262,144 cases)
        begin : EXH_W8
            integer m, ia, ib;
            reg signed [2*WIDTH:0] ea, eb, exp;
            for (m = 0; m < 4; m = m + 1) begin
                for (ia = 0; ia < 256; ia = ia + 1) begin
                    for (ib = 0; ib < 256; ib = ib + 1) begin
                        @(negedge clk);
                        a = ia[7:0]; b = ib[7:0];
                        a_signed = m[1]; b_signed = m[0];
                        start = 1'b1;
                        @(negedge clk);
                        start = 1'b0;
                        wait (done === 1'b1);
                        @(negedge clk);
                        ea  = m[1] ? $signed({{(WIDTH+1){a[WIDTH-1]}}, a}) : $signed({{(WIDTH+1){1'b0}}, a});
                        eb  = m[0] ? $signed({{(WIDTH+1){b[WIDTH-1]}}, b}) : $signed({{(WIDTH+1){1'b0}}, b});
                        exp = ea * eb;
                        if (result !== exp[2*WIDTH-1:0]) begin
                            if (errors < 10)
                                $display("EXH FAIL: m=%0d a=%0d b=%0d got=%h exp=%h", m, ea, eb, result, exp[2*WIDTH-1:0]);
                            errors = errors + 1;
                        end
                    end
                end
            end
        end

        if (errors == 0) begin
            $display("EXH_W8: 262144 vectors, 0 mismatches");
            $display("ALL TESTS PASSED");
        end
        else
            $fatal(1, "FAILED: %0d ERRORS", errors);

        $finish;
    end

endmodule
