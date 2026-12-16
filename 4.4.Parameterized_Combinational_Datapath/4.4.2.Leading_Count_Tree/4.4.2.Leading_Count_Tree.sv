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
        if (WIDTH <= FANIN) begin : LEAF            // trường hợp width bé hơn group, làm như linear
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
            localparam int GROUP_W = (WIDTH + FANIN - 1) / FANIN;             //kích thước group, cộng thêm nếu lẻ bit
            localparam int NUM_GROUPS = (WIDTH + GROUP_W - 1) / GROUP_W;      // Slg group, cộng thêm nếu lẻ group

            logic [NUM_GROUPS-1:0] child_valid;         //tạo valis cho từng group
            logic [POS_W-1:0] child_pos [NUM_GROUPS];   //tạo positon cho từng group, 2 chiều do position vector bit

            for (genvar g = 0; g < NUM_GROUPS; g++) begin : GROUP
                localparam int START = (WIDTH - (g + 1) * GROUP_W > 0) ? WIDTH - (g + 1) * GROUP_W : 0;         //Xác định vị trí bắt đầu của group trong input.
                localparam int THIS_W = ((WIDTH - g * GROUP_W) < GROUP_W) ? (WIDTH - g * GROUP_W) : GROUP_W;    //Xác định width của nhóm này

                msb_priority_encoder_tree #(
                    .WIDTH (THIS_W),
                    .FANIN (FANIN),
                    .POS_W (POS_W)
                ) child (
                    .in       (in[START +: THIS_W]),        // bắt đầu tại bit START, lấy WIDTH bit theo chiều tăng index
                    .valid    (child_valid[g]),
                    .position (child_pos[g])
                );
            end
            //Sau khi xử lí xong position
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
Ví dụ: WIDTH = 16, FANIN = 4

data = 0010_0101_0000_0000
mode = 0  → LZC

1. leading_count_tree
   target = data = 0010_0101_0000_0000

2. Root chia thành 4 group, mỗi group 4 bit

   G0 = data[15:12] = 0010
   G1 = data[11:8]  = 0101
   G2 = data[7:4]   = 0000
   G3 = data[3:0]   = 0000

3. Mỗi group là LEAF vì:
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
   
   G0 → valid = 1  → chọn G0
   G1 → không xét
   G2 → không xét
   G3 → không xét

5. Global position:

   G0 bắt đầu tại bit 12

   position = 12 + local_position
            = 12 + 1
            = 13

6. Leading count:

   count = WIDTH - 1 - position
         = 16 - 1 - 13
         = 2

7. Kết quả:

   data = 0010_0101_0000_0000
   LZC  = 2
*/
