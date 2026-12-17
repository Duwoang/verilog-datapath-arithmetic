//====================================================
// 1-bit Full Adder
//====================================================
module full_adder (
    input  wire a, b, cin,
    output wire sum, cout
);

    assign sum  = a ^ b ^ cin;
    assign cout = (a & b) | (b & cin) | (a & cin);

endmodule

//====================================================
// Parameterized RCA Add/Sub
//
// ctrl = 0 : A + B
// ctrl = 1 : A - B
//
// a_signed = 0 : A unsigned
// a_signed = 1 : A signed
//
// b_signed = 0 : B unsigned
// b_signed = 1 : B signed
//
//====================================================
module rca_addsub #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0] a, b,
    input  wire ctrl, a_signed, b_signed,

    // Full mathematical result
    output wire [WIDTH+1:0] result,

    // Flags
    output wire cout, borrow, overflow
);

    //================================================
    // 1. OPERAND EXTENSION
    //================================================

    wire [WIDTH+1:0] a_ext, b_ext;

    assign a_ext = {{(2){a_signed ? a[WIDTH-1] : 1'b0}}, a};        // Signed   -> sign extension
    assign b_ext = {{(2){b_signed ? b[WIDTH-1] : 1'b0}}, b};        // Unsigned -> zero extension

    //================================================
    // 2. ADD/SUB PRE-PROCESSING
    //================================================

    wire [WIDTH+1:0] b_eff;
    assign b_eff = b_ext ^ {(WIDTH+2){ctrl}};   // invert B for subtraction (ctrl replicated WIDTH+2 times)

    //================================================
    // 3. RIPPLE CARRY
    //================================================

    wire [WIDTH+2:0] carry;
    assign carry[0] = ctrl;
    genvar i;
    generate
        for (i = 0; i < WIDTH+2; i = i + 1) begin : GEN_FA
            full_adder FA (
                .a    (a_ext[i]),
                .b    (b_eff[i]),
                .cin  (carry[i]),
                .sum  (result[i]),
                .cout (carry[i+1])
            );
        end
    endgenerate

    //================================================
    // 4. FLAGS (each valid only in the mode noted)
    //================================================

    // Valid for UNSIGNED + UNSIGNED
    assign cout = carry[WIDTH];

    // Valid for UNSIGNED - UNSIGNED
    assign borrow = ctrl & (~a_signed) & (~b_signed) & (~cout);

    // Valid for SIGNED + SIGNED / SIGNED - SIGNED
    assign overflow = a_signed & b_signed & (carry[WIDTH-1] ^ carry[WIDTH]);

endmodule
