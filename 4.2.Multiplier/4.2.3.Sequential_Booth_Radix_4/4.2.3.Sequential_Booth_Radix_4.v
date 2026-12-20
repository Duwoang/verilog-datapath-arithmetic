//====================================================
// SEQUENTIAL BOOTH RADIX-4 MULTIPLIER
//
// a_signed = 0 : A unsigned
// a_signed = 1 : A signed
//
// b_signed = 0 : B unsigned
// b_signed = 1 : B signed
//
// Radix-4 Booth encoding on {Q[1:0], Qm1}:
//   000, 111 :  0
//   001, 010 : +M
//   011      : +2M
//   100      : -2M
//   101, 110 : -M
// Note: WIDTH must be even.
//====================================================
module booth_radix4 #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0]   a, b,
    input  wire               a_signed, b_signed,
    input  wire               clk, rst, start,
    output reg  [2*WIDTH-1:0] result,
    output reg                done
);

    //========================================
    // REGISTERS & SIGNALS
    //========================================
    reg signed [WIDTH+1:0] M_reg, A_reg;
    reg        [WIDTH+1:0] Q_reg;
    reg                    Qm1;
    localparam integer     CNT_W        = $clog2(WIDTH / 2 + 2);
    localparam integer     LAST_CNT_INT = WIDTH / 2;
    localparam [CNT_W-1:0] LAST_CNT     = LAST_CNT_INT[CNT_W-1:0];
    reg        [CNT_W-1:0] count;
    reg                    result_sign;

    wire [WIDTH:0] a_ext = a_signed ? {a[WIDTH-1], a} : {1'b0, a};
    wire [WIDTH:0] b_ext = b_signed ? {b[WIDTH-1], b} : {1'b0, b};

    wire signed [WIDTH+1:0] a_mag = (a_signed && a[WIDTH-1]) ? -$signed({a_ext[WIDTH], a_ext}) : $signed({1'b0, a_ext});
    wire        [WIDTH+1:0] b_mag = (b_signed && b[WIDTH-1]) ? {1'b0, -$signed(b_ext)} : {1'b0, b_ext};

    reg signed [WIDTH+1:0] A_next;
    wire [2*WIDTH-1:0]     mag_product = {A_next[WIDTH-1:0], Q_reg[WIDTH+1:2]};

    // Combinational Booth Radix-4 step
    always @(*) begin
        case ({Q_reg[1:0], Qm1})
            3'b001,
            3'b010:  A_next = A_reg + M_reg;
            3'b011:  A_next = A_reg + (M_reg <<< 1);
            3'b100:  A_next = A_reg - (M_reg <<< 1);
            3'b101,
            3'b110:  A_next = A_reg - M_reg;
            default: A_next = A_reg;
        endcase
    end

    //========================================
    // SEQUENTIAL CONTROL
    //========================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            M_reg       <= 0;
            A_reg       <= 0;
            Q_reg       <= 0;
            Qm1         <= 0;
            count       <= 0;
            result      <= 0;
            result_sign <= 0;
            done        <= 0;
        end
        else if (start) begin
            // Convert operands to positive magnitudes
            M_reg       <= a_mag;
            Q_reg       <= b_mag;
            A_reg       <= 0;
            Qm1         <= 0;
            count       <= 0;
            result_sign <= (a_signed & a[WIDTH-1]) ^ (b_signed & b[WIDTH-1]);
            result      <= 0;
            done        <= 0;
        end
        else if (!done) begin
            // Arithmetic right shift by 2 bits
            Qm1   <= Q_reg[1];
            Q_reg <= {A_next[1:0], Q_reg[WIDTH+1:2]};
            A_reg <= {{2{A_next[WIDTH+1]}}, A_next[WIDTH+1:2]};

            // Total (WIDTH/2 + 1) cycles to cover extra sign/zero bit
            if (count == LAST_CNT) begin
                result <= result_sign ? (~mag_product + 1'b1) : mag_product;
                done   <= 1'b1;
            end
            else begin
                count <= count + 1'b1;
            end
        end
    end

endmodule
