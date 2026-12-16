`timescale 1ns/1ps

module tb_popcount_lut_csa;

    localparam int WIDTH    = 1024;
    localparam int LUT_BITS = 8;
    localparam int COUNT_W  = (WIDTH <= 1) ? 1 : $clog2(WIDTH + 1);

    logic [WIDTH-1:0] data;
    logic [COUNT_W-1:0] count;

    popcount_lut_csa #(                 //DUT
        .WIDTH   (WIDTH),
        .LUT_BITS(LUT_BITS)
    ) dut (
        .data (data),
        .count(count)
    );

    localparam int W10   = 10;
    localparam int CW10  = $clog2(W10 + 1);
    logic [W10-1:0]  data10;
    logic [CW10-1:0] count10;

    popcount_lut_csa #(
        .WIDTH   (W10),
        .LUT_BITS(4)
    ) dut_w10 (
        .data (data10),
        .count(count10)
    );

    function automatic int ref_count10(
        input logic [W10-1:0] x
    );
        int res;
        begin
            res = 0;
            for (int i = 0; i < W10; i++) res += int'(x[i]);
            return res;
        end
    endfunction

    function automatic int ref_count(   // Reference model
        input logic [WIDTH-1:0] x
    );
        int result;
        begin
            result = 0;
            for (int i = 0; i < WIDTH; i++) result += int'(x[i]);
            return result;
        end
    endfunction

    // ============================================================
    // Test
    // ============================================================

    initial begin

        // --------------------------------------------------------
        // 1. All zero
        // --------------------------------------------------------
        data = '0;
        #1;
        if (int'(count) !== 0)
            $fatal(1,
                "FAIL ZERO: count=%0d expected=0",
                count
            );
        // --------------------------------------------------------
        // 2. All one
        // --------------------------------------------------------
        data = '1;
        #1;
        if (int'(count) !== WIDTH)
            $fatal(1,
                "FAIL ONES: count=%0d expected=%0d",
                count, WIDTH
            );
        // --------------------------------------------------------
        // 3. Walking one
        // --------------------------------------------------------
        for (int i = 0; i < WIDTH; i++) begin
            data = '0;
            data[i] = 1'b1;
            #1;
            if (int'(count) !== 1)
                $fatal(1,
                    "FAIL WALKING-1: bit=%0d count=%0d expected=1",
                    i,
                    count
                );
        end
        // --------------------------------------------------------
        // 4. Walking zero
        // --------------------------------------------------------
        for (int i = 0; i < WIDTH; i++) begin
            data = '1;
            data[i] = 1'b0;
            #1;
            if (int'(count) !== WIDTH-1)
                $fatal(1,
                    "FAIL WALKING-0: bit=%0d count=%0d expected=%0d",
                    i,
                    count,
                    WIDTH-1
                );
        end
        // --------------------------------------------------------
        // 5. Random test
        // --------------------------------------------------------
        for (int t = 0; t < 1000; t++) begin
            for (int i = 0; i < WIDTH; i += 32) begin
                logic [31:0] r;
                r = $urandom();
                for (int b = 0; b < 32; b++) begin
                    if (i + b < WIDTH)
                        data[i + b] = r[b];
                end
            end
            #1;
            if (int'(count) !== ref_count(data))
                $fatal(1,
                    "FAIL RANDOM: test=%0d count=%0d expected=%0d",
                    t, count, ref_count(data)
                );
        end
        // --------------------------------------------------------
        // 6. Exhaustive W=10 (1024 vectors, odd chunks)
        // --------------------------------------------------------
        for (int x = 0; x < (1 << W10); x++) begin
            data10 = W10'(x);
            #1;
            if (int'(count10) !== ref_count10(data10))
                $fatal(1,
                    "FAIL EXH W10: data=%b count=%0d expected=%0d",
                    data10, count10, ref_count10(data10)
                );
        end
        // --------------------------------------------------------
        // PASS
        // --------------------------------------------------------
        $display("EXH_W10: 1024 vectors, 0 mismatches");
        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("WIDTH    = %0d", WIDTH);
        $display("LUT_BITS = %0d", LUT_BITS);
        $display("TESTS    = 1000 random + directed");
        $display("========================================");
        $finish;
   end
endmodule
