`timescale 1ns/1ps

module tb_radix4_dadda_multiplier;

    parameter WIDTH = 8;

    reg  [WIDTH-1:0]   a, b;
    reg                a_signed, b_signed;
    wire [2*WIDTH-1:0] result;

    integer errors;

    radix4_dadda_multiplier #(.WIDTH(WIDTH)) DUT (
        .a(a),
        .b(b),
        .a_signed(a_signed),
        .b_signed(b_signed),
        .result(result)
    );

    reg  [31:0] a32, b32;
    reg         as32, bs32;
    wire [63:0] res32;

    radix4_dadda_multiplier #(.WIDTH(32)) DUT32 (
        .a(a32),
        .b(b32),
        .a_signed(as32),
        .b_signed(bs32),
        .result(res32)
    );

    task check;
        input integer id;
        input [WIDTH-1:0] ta, tb;
        input tas, tbs;
        reg signed [2*WIDTH:0] ea, eb, exp;
        begin
            a = ta; b = tb;
            a_signed = tas; b_signed = tbs;
            #1;

            ea  = tas ? $signed({{(WIDTH+1){ta[WIDTH-1]}}, ta}) : $signed({{(WIDTH+1){1'b0}}, ta});
            eb  = tbs ? $signed({{(WIDTH+1){tb[WIDTH-1]}}, tb}) : $signed({{(WIDTH+1){1'b0}}, tb});
            exp = ea * eb;

            if (result !== exp[2*WIDTH-1:0]) begin
                $display("FAIL [Case %0d]: %0d * %0d -> got %0d (0x%h), expected %0d (0x%h)",
                         id, ea, eb, $signed(result), result, exp, exp[2*WIDTH-1:0]);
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
        errors = 0;

        check(1, 8'd13,   8'd11,   1'b0, 1'b0);
        check(2, 8'd255,  8'd255,  1'b0, 1'b0);
        check(3, 8'd0,    8'd123,  1'b0, 1'b0);
        check(4, -8'sd12, 8'sd9,   1'b1, 1'b1);
        check(5, -8'sd15, -8'sd10, 1'b1, 1'b1);
        check(6, -8'sd128, 8'sd2,  1'b1, 1'b1);
        check(7, -8'sd7,  8'd200,  1'b1, 1'b0);
        check(8, 8'd200,  -8'sd3,  1'b0, 1'b1);

        // Exhaustive W=8 across all 4 signed/unsigned modes (262,144 cases)
        begin : EXH_W8
            integer m, ia, ib;
            reg signed [2*WIDTH:0] ea, eb, exp;
            for (m = 0; m < 4; m = m + 1) begin
                a_signed = m[1]; b_signed = m[0];
                for (ia = 0; ia < 256; ia = ia + 1) begin
                    for (ib = 0; ib < 256; ib = ib + 1) begin
                        a = ia[7:0]; b = ib[7:0];
                        #1;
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
            // W=32 directed corner cases + 10,000 random vectors across all 4 modes
            begin : RAND_W32
                integer k, seed;
                reg signed [64:0] ea32, eb32, exp32;
                reg [31:0] ca [0:5];
                reg [31:0] cb [0:5];
                reg [1:0]  cm [0:5];
                ca[0] = 32'hFFFFFFFF; cb[0] = 32'hFFFFFFFF; cm[0] = 2'b00;
                ca[1] = 32'h80000000; cb[1] = 32'h80000000; cm[1] = 2'b11;
                ca[2] = 32'h80000000; cb[2] = 32'hFFFFFFFF; cm[2] = 2'b11;
                ca[3] = 32'h80000000; cb[3] = 32'hFFFFFFFF; cm[3] = 2'b10;
                ca[4] = 32'hFFFFFFFF; cb[4] = 32'h80000000; cm[4] = 2'b01;
                ca[5] = 32'd0;        cb[5] = 32'h12345678; cm[5] = 2'b00;
                for (k = 0; k < 6; k = k + 1) begin
                    a32 = ca[k]; b32 = cb[k]; as32 = cm[k][1]; bs32 = cm[k][0];
                    #1;
                    ea32  = as32 ? $signed({{33{a32[31]}}, a32}) : $signed({33'd0, a32});
                    eb32  = bs32 ? $signed({{33{b32[31]}}, b32}) : $signed({33'd0, b32});
                    exp32 = ea32 * eb32;
                    if (res32 !== exp32[63:0]) begin
                        $display("W32 CORNER FAIL k=%0d got=%h exp=%h", k, res32, exp32[63:0]);
                        errors = errors + 1;
                    end
                end
                seed = 32'hCAFEBABE;
                for (k = 0; k < 10000; k = k + 1) begin
                    a32 = $random(seed); b32 = $random(seed);
                    as32 = k[0]; bs32 = k[1];
                    #1;
                    ea32  = as32 ? $signed({{33{a32[31]}}, a32}) : $signed({33'd0, a32});
                    eb32  = bs32 ? $signed({{33{b32[31]}}, b32}) : $signed({33'd0, b32});
                    exp32 = ea32 * eb32;
                    if (res32 !== exp32[63:0]) begin
                        if (errors < 10)
                            $display("W32 RAND FAIL k=%0d got=%h exp=%h", k, res32, exp32[63:0]);
                        errors = errors + 1;
                    end
                end
            end
        end

        if (errors == 0) begin
            $display("EXH_W8: 262144 vectors, 0 mismatches");
            $display("RAND_W32: 10006 vectors, 0 mismatches");
            $display("ALL TESTS PASSED");
        end
        else
            $fatal(1, "FAILED: %0d ERRORS", errors);

        $finish;
    end

endmodule
