//====================================================
// Kogge-Stone Adder / Subtractor
//
// ctrl = 0 : A + B
// ctrl = 1 : A - B
//
// a_signed = 0 : A unsigned
// a_signed = 1 : A signed
//
// b_signed = 0 : B unsigned
// b_signed = 1 : B signed
//====================================================
module ksa_addsub #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0] a, b,
    input  wire             ctrl, a_signed, b_signed,
    output wire [WIDTH+1:0] result,
    output wire             cout, borrow, overflow
);

    localparam STAGES = $clog2(WIDTH);  // stages là log2(Width)

    wire [WIDTH-1:0] b_eff;
    wire [WIDTH-1:0] P [0:STAGES];
    wire [WIDTH-1:0] G [0:STAGES];
    wire [WIDTH:0] carry;

    //========================================
    // 1. PRE-PROCESSING
    //========================================
    assign b_eff = b ^ {WIDTH{ctrl}};
    assign P[0] = a ^ b_eff;
    assign G[0] = a & b_eff;

    //========================================
    // 2. KOGGE-STONE PREFIX TREE
    //========================================
    genvar s, i;
    generate
        for (s = 0; s < STAGES; s = s + 1) begin : STAGE
            for (i = 0; i < WIDTH; i = i + 1) begin : BIT // Black Cell: ghép prefix với prefix bên trái
                if (i >= (1 << s)) begin : BLACK_CELL // có thể dịch đc i bit thì sẽ dịch
                    assign G[s+1][i] = G[s][i] | (P[s][i] & G[s][i-(1 << s)]);
                    assign P[s+1][i] = P[s][i] & P[s][i-(1 << s)];
                end
                else begin : PASS
                    assign G[s+1][i] = G[s][i];
                    assign P[s+1][i] = P[s][i];
                end
            end
        end
    endgenerate

    //========================================
    // 3. CARRY GENERATION
    // Ci+1 = Gi:0 | Pi:0.Cin
    // Cin = ctrl
    //========================================
    assign carry[0] = ctrl;

    generate
        for (i = 0; i < WIDTH; i = i + 1) begin : CARRY_GEN
            assign carry[i+1] = G[STAGES][i] | (P[STAGES][i] & ctrl);
        end
    endgenerate

    //========================================
    // 4. SUM & EXTENDED RESULT (from Prefix Tree)
    //========================================
    wire a_ext_bit = a_signed ? a[WIDTH-1] : 1'b0;
    wire b_eff_ext = (b_signed ? b[WIDTH-1] : 1'b0) ^ ctrl;
    wire carry_ext = (a_ext_bit & b_eff_ext) | ((a_ext_bit ^ b_eff_ext) & carry[WIDTH]);

    assign result[WIDTH-1:0] = P[0] ^ carry[WIDTH-1:0];
    assign result[WIDTH]     = a_ext_bit ^ b_eff_ext ^ carry[WIDTH];
    assign result[WIDTH+1]   = a_ext_bit ^ b_eff_ext ^ carry_ext;

    //========================================
    // 5. FLAGS
    //========================================
    assign cout = carry[WIDTH];
    assign borrow = ctrl & (~a_signed) & (~b_signed) & (~cout);
    assign overflow = a_signed & b_signed & (carry[WIDTH-1] ^ carry[WIDTH]);

endmodule
