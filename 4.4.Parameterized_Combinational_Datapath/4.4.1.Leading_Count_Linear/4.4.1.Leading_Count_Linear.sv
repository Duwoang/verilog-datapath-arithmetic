module msb_priority_encoder #(
    parameter int WIDTH = 8,
    parameter int POS_W = (WIDTH <= 1) ? 1 : $clog2(WIDTH)  //nếu 1 bit thì width=1 do log2(1)=0
)(
    input  logic [WIDTH-1:0] in,
    output logic             valid,     //có hay k có bit đối
    output logic [POS_W-1:0] position   //tính theo độ lớn bit
);
    always_comb begin   //logic tổ hợp
        valid    = 1'b0;
        position = '0;  //điền tất cả biến là 0

        for (int i = WIDTH-1; i >= 0; i--) begin
            if (!valid && in[i]) begin     // !valid đảm bảo chỉ lấy bit đối đầu tiên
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

    // LZC: tìm first 1 trong data
    // LOC: tìm first 0 => tìm first 1 trong ~data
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
