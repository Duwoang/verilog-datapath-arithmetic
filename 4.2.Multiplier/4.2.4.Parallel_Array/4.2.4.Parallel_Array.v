//====================================================
// PARALLEL ARRAY MULTIPLIER (COMBINATIONAL)
//
// a_signed = 0 : A unsigned
// a_signed = 1 : A signed
//
// b_signed = 0 : B unsigned
// b_signed = 1 : B signed
//====================================================
module array_multiplier #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0]   a, b,
    input  wire               a_signed, b_signed,
    output wire [2*WIDTH-1:0] result
);

    //========================================
    // MAGNITUDE & SIGN PREPARATION
    //========================================
    wire [WIDTH-1:0]   a_mag, b_mag;
    wire               result_sign;

    assign a_mag       = (a_signed && a[WIDTH-1]) ? (~a + 1'b1) : a;
    assign b_mag       = (b_signed && b[WIDTH-1]) ? (~b + 1'b1) : b;
    assign result_sign = (a_signed & a[WIDTH-1]) ^ (b_signed & b[WIDTH-1]);

    //========================================
    // PARTIAL PRODUCTS & RIPPLE ARRAY
    //========================================
    wire [2*WIDTH-1:0] pp  [0:WIDTH-1];
    wire [2*WIDTH-1:0] sum [0:WIDTH-1];

    genvar i;
    generate
        for (i = 0; i < WIDTH; i = i + 1) begin : gen_pp
            assign pp[i] = b_mag[i] ? ({{WIDTH{1'b0}}, a_mag} << i) : {2*WIDTH{1'b0}};
        end

        assign sum[0] = pp[0];
        for (i = 1; i < WIDTH; i = i + 1) begin : gen_acc
            assign sum[i] = sum[i-1] + pp[i];
        end
    endgenerate

    //========================================
    // SIGN RESTORATION
    //========================================
    wire [2*WIDTH-1:0] mag_product;
    assign mag_product = sum[WIDTH-1];
    assign result      = result_sign ? (~mag_product + 1'b1) : mag_product;

endmodule
