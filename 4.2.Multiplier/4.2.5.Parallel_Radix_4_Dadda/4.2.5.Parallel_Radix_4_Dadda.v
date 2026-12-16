//====================================================
// PARALLEL RADIX-4 BOOTH + DADDA TREE MULTIPLIER
//
// a_signed = 0 : A unsigned
// a_signed = 1 : A signed
//
// b_signed = 0 : B unsigned
// b_signed = 1 : B signed
//====================================================
module radix4_dadda_multiplier #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0]   a, b,
    input  wire               a_signed, b_signed,
    output wire [2*WIDTH-1:0] result
);

    //========================================
    // SIGN / ZERO EXTENSION
    //========================================
    localparam EXT_W    = WIDTH + 2;              // Extra bits for unsigned safety
    localparam NUM_ROWS = (WIDTH / 2) + 1;

    wire signed [EXT_W-1:0] a_ext;
    wire        [EXT_W-1:0] b_ext;

    assign a_ext = a_signed ? {{2{a[WIDTH-1]}}, a} : {2'b00, a};
    assign b_ext = b_signed ? {{2{b[WIDTH-1]}}, b} : {2'b00, b};

    //========================================
    // RADIX-4 BOOTH PARTIAL PRODUCT GENERATION
    //========================================
    reg signed [2*WIDTH-1:0] pp [0:NUM_ROWS-1];
    integer r;
    reg [2:0] booth_sel;
    reg signed [2*WIDTH-1:0] a_shifted;

    always @(*) begin
        a_shifted = {{(2*WIDTH-EXT_W){a_ext[EXT_W-1]}}, a_ext};
        for (r = 0; r < NUM_ROWS; r = r + 1) begin
            if (r == 0)
                booth_sel = {b_ext[1:0], 1'b0};
            else
                booth_sel = b_ext[2*r + 1 -: 3];

            case (booth_sel)
                3'b001,
                3'b010:  pp[r] =  a_shifted <<< (2 * r);
                3'b011:  pp[r] =  a_shifted <<< (2 * r + 1);
                3'b100:  pp[r] = -(a_shifted <<< (2 * r + 1));
                3'b101,
                3'b110:  pp[r] = -(a_shifted <<< (2 * r));
                default: pp[r] = {2*WIDTH{1'b0}};
            endcase
        end
    end

    //========================================
    // CSA / DADDA REDUCTION TREE
    //========================================
    reg [2*WIDTH-1:0] sum_vec, carry_vec;
    integer k;

    always @(*) begin
        sum_vec   = pp[0];
        carry_vec = {2*WIDTH{1'b0}};
        for (k = 1; k < NUM_ROWS; k = k + 1) begin : csa_stage
            reg [2*WIDTH-1:0] next_sum, next_carry;
            next_sum   = sum_vec ^ carry_vec ^ pp[k];
            next_carry = ((sum_vec & carry_vec) | (sum_vec & pp[k]) | (carry_vec & pp[k])) << 1;
            sum_vec    = next_sum;
            carry_vec  = next_carry;
        end
    end

    //========================================
    // FINAL CPA
    //========================================
    assign result = sum_vec + carry_vec;

endmodule
