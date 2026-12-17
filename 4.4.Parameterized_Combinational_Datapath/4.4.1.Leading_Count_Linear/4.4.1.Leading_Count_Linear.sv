module msb_priority_encoder #(
    parameter int WIDTH = 8,
    parameter int POS_W = (WIDTH <= 1) ? 1 : $clog2(WIDTH)  // WIDTH = 1 -> POS_W = 1 (since $clog2(1) = 0)
)(
    input  logic [WIDTH-1:0] in,
    output logic             valid,     // 1 if any target bit is present
    output logic [POS_W-1:0] position   // bit index of the most-significant target bit
);
    always_comb begin   // combinational
        valid    = 1'b0;
        position = '0;  // defaults

        for (int i = WIDTH-1; i >= 0; i--) begin
            if (!valid && in[i]) begin     // !valid keeps only the first (MSB-most) target bit
                valid    = 1'b1;
                position = POS_W'(i);
            end
        end
    end
endmodule

module leading_count #(
    parameter int WIDTH   = 8,
    parameter int COUNT_W = (WIDTH <= 1) ? 1 : $clog2(WIDTH + 1),
    parameter int POS_W   = (WIDTH <= 1) ? 1 : $clog2(WIDTH)
)(
    input  logic [WIDTH-1:0] data,

    // mode = 0: Leading Zero Count
    // mode = 1: Leading One Count
    input  logic             mode,

    output logic [COUNT_W-1:0] count
);

    logic [WIDTH-1:0] target;
    logic             valid;
    logic [POS_W-1:0] position;

    // LZC: find the first 1 in data
    // LOC: find the first 0, i.e. the first 1 in ~data
    always_comb begin
        if (mode == 1'b0)
            target = data;
        else
            target = ~data;
    end

    msb_priority_encoder #(
        .WIDTH(WIDTH)
    ) u_priority_encoder (
        .in       (target),
        .valid    (valid),
        .position (position)
    );

    always_comb begin
        if (valid)
            count = COUNT_W'(WIDTH - 1 - int'(position));
        else
            count = COUNT_W'(WIDTH);
    end

endmodule
