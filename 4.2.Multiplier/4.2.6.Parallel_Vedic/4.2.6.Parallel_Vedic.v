//====================================================
// PARALLEL VEDIC MULTIPLIER (URDHVA TIRYAGBHYAM)
//
// a_signed = 0 : A unsigned
// a_signed = 1 : A signed
//
// b_signed = 0 : B unsigned
// b_signed = 1 : B signed
//
// Note: WIDTH must be a power of 2 (>= 2).
//====================================================
module vedic_multiplier_core #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0]   a, b,
    output wire [2*WIDTH-1:0] p
);

    generate
        if (WIDTH == 2) begin : gen_base_2x2
            wire c0, c1, c2;
            assign p[0] = a[0] & b[0];
            assign c0   = (a[1] & b[0]) ^ (a[0] & b[1]);
            assign c1   = (a[1] & b[0]) & (a[0] & b[1]);
            assign c2   = (a[1] & b[1]) ^ c1;
            assign p[1] = c0;
            assign p[2] = c2;
            assign p[3] = (a[1] & b[1]) & c1;
        end
        else begin : gen_recursive
            localparam HALF = WIDTH / 2;
            wire [HALF-1:0]   aL = a[HALF-1:0];
            wire [HALF-1:0]   aH = a[WIDTH-1:HALF];
            wire [HALF-1:0]   bL = b[HALF-1:0];
            wire [HALF-1:0]   bH = b[WIDTH-1:HALF];

            wire [WIDTH-1:0]  q0, q1, q2, q3;

            vedic_multiplier_core #(.WIDTH(HALF)) u_q0 (.a(aL), .b(bL), .p(q0));
            vedic_multiplier_core #(.WIDTH(HALF)) u_q1 (.a(aH), .b(bL), .p(q1));
            vedic_multiplier_core #(.WIDTH(HALF)) u_q2 (.a(aL), .b(bH), .p(q2));
            vedic_multiplier_core #(.WIDTH(HALF)) u_q3 (.a(aH), .b(bH), .p(q3));

            wire [WIDTH:0]     mid_sum   = {1'b0, q1} + {1'b0, q2};
            wire [2*WIDTH-1:0] term_low  = {{WIDTH{1'b0}}, q0};
            wire [2*WIDTH-1:0] term_mid  = {{(HALF-1){1'b0}}, mid_sum, {HALF{1'b0}}};
            wire [2*WIDTH-1:0] term_high = {q3, {WIDTH{1'b0}}};

            assign p = term_low + term_mid + term_high;
        end
    endgenerate

endmodule


module vedic_multiplier #(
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
    wire [2*WIDTH-1:0] mag_product;

    assign a_mag       = (a_signed && a[WIDTH-1]) ? (~a + 1'b1) : a;
    assign b_mag       = (b_signed && b[WIDTH-1]) ? (~b + 1'b1) : b;
    assign result_sign = (a_signed & a[WIDTH-1]) ^ (b_signed & b[WIDTH-1]);

    //========================================
    // VEDIC CORE
    //========================================
    vedic_multiplier_core #(.WIDTH(WIDTH)) u_core (
        .a(a_mag),
        .b(b_mag),
        .p(mag_product)
    );

    assign result = result_sign ? (~mag_product + 1'b1) : mag_product;

endmodule
