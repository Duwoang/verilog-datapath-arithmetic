//====================================================
// SHIFT-AND-ADD MULTIPLIER
//
// a_signed = 0 : A unsigned
// a_signed = 1 : A signed
//
// b_signed = 0 : B unsigned
// b_signed = 1 : B signed
//====================================================
module shift_add_multiplier #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0]   a, b,
    input  wire               a_signed, b_signed,
    input  wire               clk, rst, start,
    output reg  [2*WIDTH-1:0] result,
    output reg                done
);

    //========================================
    // REGISTERS
    //========================================
    reg [2*WIDTH-1:0]   A_reg, ACC; // shifted multiplicand / accumulator
    reg [WIDTH-1:0]     B_reg;      // multiplier: test B[0], then shift right
    reg [WIDTH-1:0]     count;
    reg                 result_sign;

    localparam [WIDTH-1:0] LAST_CNT = WIDTH - 1;

    wire [2*WIDTH-1:0]  a_ext;
    wire [WIDTH-1:0]    b_neg = ~b + 1'b1;

    // Sign / Zero extension
    assign a_ext = a_signed ? {{WIDTH{a[WIDTH-1]}}, a} : {{WIDTH{1'b0}}, a};

    //========================================
    // SHIFT-AND-ADD
    //========================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            A_reg       <= 0;
            B_reg       <= 0;
            ACC         <= 0;
            count       <= 0;
            result      <= 0;
            result_sign <= 0;
            done        <= 0;
        end
        else if (start) begin
            // Convert operands to magnitude (absolute value)
            A_reg       <= (a_signed && a[WIDTH-1]) ? (~a_ext + 1'b1) : a_ext;
            B_reg       <= (b_signed && b[WIDTH-1]) ? b_neg : b;
            ACC         <= 0;
            count       <= 0;
            result      <= 0;
            result_sign <= (a_signed & a[WIDTH-1]) ^ (b_signed & b[WIDTH-1]);
            done        <= 0;
        end
        else if (!done) begin
            // B[0] = 1 -> add A to the accumulator
            if (B_reg[0])
                ACC <= ACC + A_reg;

            // Shift
            A_reg <= A_reg << 1;
            B_reg <= B_reg >> 1;

            // All WIDTH iterations done
            if (count == LAST_CNT) begin
                result <= result_sign ? -(B_reg[0] ? ACC + A_reg : ACC) : (B_reg[0] ? ACC + A_reg : ACC);
                done   <= 1'b1;
            end
            else begin
                count <= count + 1'b1;
            end
        end
    end

endmodule
