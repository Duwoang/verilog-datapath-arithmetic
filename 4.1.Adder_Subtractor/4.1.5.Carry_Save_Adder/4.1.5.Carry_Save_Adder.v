//====================================================
// CSA ADD/SUB
//
// sub_a = 0 : +A       sub_a = 1 : -A
// sub_b = 0 : +B       sub_b = 1 : -B
// sub_c = 0 : +C       sub_c = 1 : -C
//
// signed = 0 : UNSIGNED
// signed = 1 : SIGNED
//
// Supports: A+B+C, A-B+C, A+B-C, A-B-C
//====================================================
module csa_addsub #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0] a, b, c,
    input  wire             a_signed, b_signed, c_signed,
    input  wire             sub_a, sub_b, sub_c,

    output wire [WIDTH+2:0] result,
    output wire             cout, borrow, overflow
);

    //================================================
    // 1. EXTENSION
    //================================================
    wire [WIDTH+1:0] a_ext, b_ext, c_ext;
    wire [WIDTH+1:0] a_eff, b_eff, c_eff;

    assign a_ext = {{2{a_signed ? a[WIDTH-1] : 1'b0}}, a};
    assign b_ext = {{2{b_signed ? b[WIDTH-1] : 1'b0}}, b};
    assign c_ext = {{2{c_signed ? c[WIDTH-1] : 1'b0}}, c};

    // +X -> X, -X -> ~X (+1 added later as correction)
    assign a_eff = a_ext ^ {(WIDTH+2){sub_a}};
    assign b_eff = b_ext ^ {(WIDTH+2){sub_b}};
    assign c_eff = c_ext ^ {(WIDTH+2){sub_c}};


    //================================================
    // 2. CARRY-SAVE STAGE
    //================================================
    wire [WIDTH+1:0] save_sum;
    wire [WIDTH+2:0] save_carry;

    assign save_sum = a_eff ^ b_eff ^ c_eff;
    assign save_carry = {((a_eff & b_eff) | (b_eff & c_eff) | (a_eff & c_eff)), 1'b0};

    //================================================
    // 3. CORRECTION
    //
    // Each subtracted operand needs a +1:
    // A-B+C = A+~B+C+1
    // A+B-C = A+B+~C+1
    // A-B-C = A+~B+~C+2
    //================================================
    wire [WIDTH+2:0] correction;
    assign correction ={{(WIDTH+2){1'b0}}, sub_a} + {{(WIDTH+2){1'b0}}, sub_b} + {{(WIDTH+2){1'b0}}, sub_c}; // number of subtracted operands (0..3)

    //================================================
    // 4. FINAL ADDITION
    //================================================
    assign result = {save_sum[WIDTH+1], save_sum} + save_carry + correction;

    //================================================
    // 5. FLAGS
    //================================================

    // Unsigned carry-out (A+B+C only): 1 when the sum does not fit in WIDTH bits.
    // A 3-operand sum can reach 3*(2^WIDTH-1), so both result[WIDTH] and
    // result[WIDTH+1] must be checked (e.g. W=8: 255+255+255 = 765 -> result[8] = 0).
    assign cout = (!a_signed && !b_signed && !c_signed && !sub_a && !sub_b && !sub_c) ? (|result[WIDTH+1:WIDTH]) : 1'b0;

    // Borrow: unsigned subtraction only (true result negative, sign bit WIDTH+2)
    assign borrow = (!a_signed && !b_signed && !c_signed) && (sub_a || sub_b || sub_c) && result[WIDTH+2];

    // Overflow: all three operands signed and the exact result does not fit in WIDTH bits
    assign overflow = a_signed && b_signed && c_signed && (result[WIDTH+2:WIDTH] != {3{result[WIDTH-1]}});

endmodule
