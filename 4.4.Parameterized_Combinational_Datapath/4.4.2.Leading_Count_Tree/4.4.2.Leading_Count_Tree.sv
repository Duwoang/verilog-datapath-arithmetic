module msb_priority_encoder_tree #(
    parameter int WIDTH = 8,    //>=1
    parameter int FANIN = 2,    //>=2
    parameter int POS_W = (WIDTH <= 1) ? 1 : $clog2(WIDTH)
)(
    input  logic [WIDTH-1:0] in,
    output logic             valid,
    output logic [POS_W-1:0] position
);

    generate
        if (WIDTH <= FANIN) begin : LEAF            // WIDTH <= FANIN: leaf, linear priority encoder
            always_comb begin
                valid    = 1'b0;
                position = '0;
                for (int i = WIDTH-1; i >= 0; i--) begin
                    if (!valid && in[i]) begin
                        valid    = 1'b1;
                        position = POS_W'(i);
                    end
                end
            end
        end

        else begin : TREE                         // Recursive case
            localparam int GROUP_W = (WIDTH + FANIN - 1) / FANIN;             // group width (ceil)
            localparam int NUM_GROUPS = (WIDTH + GROUP_W - 1) / GROUP_W;      // number of groups (ceil)

            logic [NUM_GROUPS-1:0] child_valid;         // per-group valid
            logic [POS_W-1:0] child_pos [NUM_GROUPS];   // per-group local position

            // genvar declared outside the loop: Quartus 18.1 rejects `for (genvar ...)` (Error 10170)
            genvar gi;
            for (gi = 0; gi < NUM_GROUPS; gi++) begin : GROUP
                localparam int START = (WIDTH - (gi + 1) * GROUP_W > 0) ? WIDTH - (gi + 1) * GROUP_W : 0;         // LSB index of this group (clamped at 0)
                localparam int THIS_W = ((WIDTH - gi * GROUP_W) < GROUP_W) ? (WIDTH - gi * GROUP_W) : GROUP_W;    // width of this group (last group may be narrower)

                msb_priority_encoder_tree #(
                    .WIDTH (THIS_W),
                    .FANIN (FANIN),
                    .POS_W (POS_W)
                ) child (
                    .in       (in[START +: THIS_W]),        // THIS_W bits starting at bit START
                    .valid    (child_valid[gi]),
                    .position (child_pos[gi])
                );
            end
            // Select the first valid group (MSB side) and form the global position
            always_comb begin
                logic [POS_W-1:0] g_start;
                g_start  = '0;
                valid    = 1'b0;
                position = '0;
                for (int g = 0; g < NUM_GROUPS; g++) begin
                    if (!valid && child_valid[g]) begin
                        g_start  = (WIDTH > (g + 1) * GROUP_W) ? POS_W'(WIDTH - (g + 1) * GROUP_W) : '0;
                        valid    = 1'b1;
                        position = g_start + child_pos[g];
                    end
                end
            end
        end
    endgenerate
endmodule


module leading_count_tree #(
    parameter int WIDTH   = 8,
    parameter int FANIN   = 2,
    parameter int COUNT_W = (WIDTH <= 1) ? 1 : $clog2(WIDTH + 1),
    parameter int POS_W = (WIDTH <= 1) ? 1 : $clog2(WIDTH)
)(
    input  logic [WIDTH-1:0] data,
    input  logic             mode,
    output logic [COUNT_W-1:0] count
);

    logic [WIDTH-1:0] target;

    logic             valid;
    logic [POS_W-1:0] position;

    always_comb begin

        if (mode == 1'b0)
            target = data;     // LZC
        else
            target = ~data;      // LOC

    end

    msb_priority_encoder_tree #(
        .WIDTH (WIDTH),
        .FANIN (FANIN),
        .POS_W (POS_W)
    ) encoder (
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

/*
Example: WIDTH = 16, FANIN = 4

data = 0010_0101_0000_0000
mode = 0  → LZC

1. leading_count_tree
   target = data = 0010_0101_0000_0000

2. Root splits data into 4 groups of 4 bits

   G0 = data[15:12] = 0010
   G1 = data[11:8]  = 0101
   G2 = data[7:4]   = 0000
   G3 = data[3:0]   = 0000

3. Each group is a LEAF because:
   WIDTH = 4 <= FANIN = 4

   G0 = 0010
        ↑
        local position = 1
        valid = 1

   G1 = 0101
         ↑
         local position = 2
         valid = 1

   G2 = 0000
        valid = 0

   G3 = 0000
        valid = 0

4. Root priority:

   G0 → valid = 1  → select G0
   G1 → ignored
   G2 → ignored
   G3 → ignored

5. Global position:

   G0 starts at bit 12

   position = 12 + local_position
            = 12 + 1
            = 13

6. Leading count:

   count = WIDTH - 1 - position
         = 16 - 1 - 13
         = 2

7. Result:

   data = 0010_0101_0000_0000
   LZC  = 2
*/
