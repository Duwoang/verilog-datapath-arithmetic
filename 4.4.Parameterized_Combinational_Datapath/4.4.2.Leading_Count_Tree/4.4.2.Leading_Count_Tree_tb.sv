`timescale 1ns/1ps

module tb_leading_count_tree;

    localparam int WIDTH   = 8;
    localparam int COUNT_W = $clog2(WIDTH + 1);

    logic [WIDTH-1:0] data;
    logic             mode;
    logic [COUNT_W-1:0] count;

    leading_count_tree #(
        .WIDTH(WIDTH)
    ) dut (
        .data  (data),
        .mode  (mode),
        .count (count)
    );

    // Non-multiple WIDTH=10, FANIN=4 regression instance
    localparam int ODD_W     = 10;
    localparam int ODD_FANIN = 4;
    localparam int ODD_CW    = $clog2(ODD_W + 1);

    logic [ODD_W-1:0]  odd_data;
    logic              odd_mode;
    logic [ODD_CW-1:0] odd_count;

    leading_count_tree #(
        .WIDTH(ODD_W),
        .FANIN(ODD_FANIN)
    ) dut_odd (
        .data  (odd_data),
        .mode  (odd_mode),
        .count (odd_count)
    );


    // Reference model
    function automatic int ref_count(
        input logic [WIDTH-1:0] x,
        input logic             mode
    );
        int result;
        bit found;

        begin
            result = WIDTH;
            found  = 0;

            for (int i = WIDTH-1; i >= 0; i--) begin
                if (!found && x[i] != mode) begin
                    result = WIDTH - 1 - i;
                    found  = 1;
                end
            end

            return result;
        end
    endfunction


    function automatic int ref_count_odd(
        input logic [ODD_W-1:0] x,
        input logic             m
    );
        int result;
        bit found;
        begin
            result = ODD_W;
            found  = 0;
            for (int i = ODD_W-1; i >= 0; i--) begin
                if (!found && x[i] != m) begin
                    result = ODD_W - 1 - i;
                    found  = 1;
                end
            end
            return result;
        end
    endfunction

    initial begin

        // Test both LZC and LOC
        for (int m = 0; m < 2; m++) begin
            mode = 1'(m);

            // Exhaustive over all inputs (W=8, FANIN=2)
            for (int x = 0; x < (1 << WIDTH); x++) begin
                data = WIDTH'(x);
                #1;

                if (int'(count) !== ref_count(data, mode))
                    $fatal(1,
                        "FAIL: data=%b mode=%0b count=%0d expected=%0d",
                        data, mode, count, ref_count(data, mode)
                    );
            end

            // Exhaustive, non-multiple configuration (W=10, FANIN=4)
            odd_mode = 1'(m);
            for (int x = 0; x < (1 << ODD_W); x++) begin
                odd_data = ODD_W'(x);
                #1;

                if (int'(odd_count) !== ref_count_odd(odd_data, odd_mode))
                    $fatal(1,
                        "FAIL ODD: data=%b mode=%0b count=%0d expected=%0d",
                        odd_data, odd_mode, odd_count, ref_count_odd(odd_data, odd_mode)
                    );
            end
        end

        $display("EXH_W8_W10: 2560 vectors, 0 mismatches");
        $display("ALL TESTS PASSED");
        $finish;

    end

endmodule
