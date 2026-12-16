`timescale 1ns/1ps

module tb_leading_count;

    localparam int WIDTH   = 8;
    localparam int COUNT_W = $clog2(WIDTH + 1);

    logic [WIDTH-1:0] data;
    logic             mode;
    logic [COUNT_W-1:0] count;

    leading_count #(
        .WIDTH(WIDTH)
    ) dut (
        .data  (data),
        .mode  (mode),
        .count (count)
    );

    function automatic int ref_count(       //reference model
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


    initial begin
        for (int m = 0; m < 2; m++) begin
            mode = 1'(m);

            for (int x = 0; x < (1 << WIDTH); x++) begin    //1<<width=2^(width)
                data = WIDTH'(x);
                #1;

                if (int'(count) !== ref_count(data, mode))
                    $fatal(1,
                        "FAIL: data=%b mode=%0b count=%0d expected=%0d",
                        data, mode, count, ref_count(data, mode)
                    );
            end
        end

        $display("EXH_W8: 512 vectors, 0 mismatches");
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
