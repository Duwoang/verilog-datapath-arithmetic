//====================================================
// SEQUENTIAL BOOTH RADIX-2 MULTIPLIER
//
// a_signed = 0 : A unsigned
// a_signed = 1 : A signed
//
// b_signed = 0 : B unsigned
// b_signed = 1 : B signed
//
// Booth:
// Q0 Q-1 = 01 -> A = A + M
// Q0 Q-1 = 10 -> A = A - M
// Q0 Q-1 = 00/11 -> keep A
//====================================================
module booth_radix2 #(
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
    reg        [WIDTH:0]   Q_reg;       // Extra MSB bit for unsigned MSB=1
    reg                    Qm1;
    reg        [WIDTH-1:0] count;
    reg                    result_sign;
    localparam [WIDTH-1:0] LAST_CNT = WIDTH;

    wire [WIDTH:0] a_ext = a_signed ? {a[WIDTH-1], a} : {1'b0, a};
    wire [WIDTH:0] b_ext = b_signed ? {b[WIDTH-1], b} : {1'b0, b};

    wire signed [WIDTH+1:0] a_mag = (a_signed && a[WIDTH-1]) ? -$signed({a_ext[WIDTH], a_ext}) : $signed({1'b0, a_ext});
    wire        [WIDTH:0]   b_mag = (b_signed && b[WIDTH-1]) ? -$signed(b_ext) : b_ext;

    reg signed [WIDTH+1:0] A_next;
    wire [2*WIDTH-1:0]     mag_product = {A_next[WIDTH-1:0], Q_reg[WIDTH:1]};

    // Combinational Booth decision
    always @(*) begin
        case ({Q_reg[0], Qm1})
            2'b01:   A_next = A_reg + M_reg;
            2'b10:   A_next = A_reg - M_reg;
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
            // Arithmetic right shift by 1 bit
            Qm1   <= Q_reg[0];
            Q_reg <= {A_next[0], Q_reg[WIDTH:1]};
            A_reg <= {A_next[WIDTH+1], A_next[WIDTH+1:1]};

            // Total (WIDTH + 1) cycles to cover extra sign/zero bit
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
