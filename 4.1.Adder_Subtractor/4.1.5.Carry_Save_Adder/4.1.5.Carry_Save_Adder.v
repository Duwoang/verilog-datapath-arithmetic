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

    // +X → X, -X → ~X + 1      Chuyển về dạng bù 1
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
    // Mỗi operand bị trừ cần +1:
    // A-B+C = A+~B+C+1
    // A+B-C = A+B+~C+1
    // A-B-C = A+~B+~C+2
    //================================================
    wire [WIDTH+2:0] correction;
    assign correction ={{(WIDTH+2){1'b0}}, sub_a} + {{(WIDTH+2){1'b0}}, sub_b} + {{(WIDTH+2){1'b0}}, sub_c}; // mở rộng sub

    //================================================
    // 4. FINAL ADDITION
    //================================================
    assign result = {save_sum[WIDTH+1], save_sum} + save_carry + correction;

    //================================================
    // 5. FLAGS
    //================================================

    // Carry của WIDTH-bit, chỉ có ý nghĩa khi A+B+C (UNSIGNED)
    assign cout = (!a_signed && !b_signed && !c_signed && !sub_a && !sub_b && !sub_c) ? result[WIDTH] : 1'b0;

    // Borrow: chỉ xét UNSIGNED subtraction (kết quả âm ở bit dấu WIDTH+2)
    assign borrow = (!a_signed && !b_signed && !c_signed) && (sub_a || sub_b || sub_c) && result[WIDTH+2];

    // Overflow: chỉ xét khi cả 3 operand đều SIGNED, Full result không còn là sign-extension của WIDTH-bit result
    assign overflow = a_signed && b_signed && c_signed && (result[WIDTH+2:WIDTH] != {3{result[WIDTH-1]}});

endmodule
