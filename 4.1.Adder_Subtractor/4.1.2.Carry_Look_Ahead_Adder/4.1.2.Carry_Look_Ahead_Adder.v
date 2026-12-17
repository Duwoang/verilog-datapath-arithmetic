//====================================================
// Parameterized CLA Add/Sub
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
module cla_addsub #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0] a, b,
    input  wire ctrl, a_signed, b_signed,

    output wire [WIDTH+1:0] result,
    output wire cout, borrow, overflow
);

    // Extension
    wire [WIDTH+1:0] a_ext, b_ext;
    assign a_ext = {{2{a_signed ? a[WIDTH-1] : 1'b0}}, a};
    assign b_ext = {{2{b_signed ? b[WIDTH-1] : 1'b0}}, b};

    // ADD: B, SUB: ~B
    wire [WIDTH+1:0] b_eff;
    assign b_eff = b_ext ^ {(WIDTH+2){ctrl}};

    // Propagate / Generate
    wire [WIDTH+1:0] P, G;
    assign P = a_ext ^ b_eff;
    assign G = a_ext & b_eff;

    // Carry Lookahead
    wire [WIDTH+2:0] C;
    assign C[0] = ctrl;

    genvar i, j;    // i: carry being computed C[i]; j: bit whose G[j] may produce C[i]
    generate
        for (i = 1; i <= WIDTH+2; i = i + 1) begin : CG
        wire [WIDTH+2:0] T;
        assign T[0] = (&P[i-1:0]) & ctrl;
        for (j = 0; j < WIDTH+2; j = j + 1) begin : TG
            if (j == i-1) begin : GEN_EDGE
                assign T[j+1] = G[j];   // bit i-1 generates directly
            end
            else if (j < i-1) begin : GEN_PROP
                assign T[j+1] = G[j] & (&P[i-1:j+1]);    // G[j] generates and P[j+1..i-1] all propagate
            end
            else begin : GEN_ZERO
                assign T[j+1] = 1'b0;   // bit j is at or above i: cannot affect C[i]
            end
        end
        assign C[i] = |T;      // C[i] = OR of all generate/propagate terms (flat lookahead)
        end
    endgenerate

    // Result
    assign result = P ^ C[WIDTH+1:0];

    // Flags
    assign cout = C[WIDTH];
    assign borrow = ctrl & (~a_signed) & (~b_signed) & (~cout);
    assign overflow = a_signed & b_signed & (C[WIDTH-1] ^ C[WIDTH]);

endmodule
