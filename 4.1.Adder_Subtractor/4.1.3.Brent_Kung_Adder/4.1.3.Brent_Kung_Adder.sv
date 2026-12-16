//====================================================
// Brent-Kung Adder / Subtractor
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
module bka_addsub #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0] a, b,
    input  wire             ctrl, a_signed, b_signed,

    output wire [WIDTH+1:0] result,
    output wire             cout, borrow, overflow
);

    localparam LEVELS = $clog2(WIDTH);  // level up là log2(Width)
    localparam FINAL  = 2*LEVELS - 1;   // level down là level up -1

    wire [WIDTH-1:0] b_eff;
    wire [WIDTH-1:0] P [0:FINAL];      // tầng Width bit, Final +  1 tầng
    wire [WIDTH-1:0] G [0:FINAL];
    wire [WIDTH:0]   carry;

    //========================================
    // 1. PRE-PROCESSING
    //========================================
    assign b_eff = b ^ {WIDTH{ctrl}};

    assign P[0] = a ^ b_eff;
    assign G[0] = a & b_eff;

    //========================================
    // 2. UP-SWEEP
    //========================================
    genvar s, i;
    generate
        for (s = 0; s < LEVELS; s = s + 1) begin : UP_STAGE
            for (i = 0; i < WIDTH; i = i + 1) begin : UP_BIT
                if (((i+1) % (1 << (s+1))) == 0) begin : BLACK_CELL     // Điều kiện đặt Black Cell: i+1 chia hết cho 2^(s+1)
            // → ghép prefix hiện tại với prefix cách s bit
                    assign G[s+1][i] = G[s][i] | (P[s][i] & G[s][i-(1<<s)]);
                    assign P[s+1][i] = P[s][i] & P[s][i-(1<<s)];
                end
                else begin : PASS
                    assign G[s+1][i] = G[s][i];
                    assign P[s+1][i] = P[s][i];
                end
            end
        end
    endgenerate

    //========================================
    // 3. DOWN-SWEEP
    //========================================
    genvar d, j;
    generate
        for (d = 0; d < LEVELS-1; d = d + 1) begin : DOWN_STAGE
            // Khoảng cách giảm dần: 8, 4, 2, 1, ...
            localparam DIST = 1 << (LEVELS-2-d);

            for (j = 0; j < WIDTH; j = j + 1) begin : DOWN_BIT
                // Chọn node còn thiếu để hoàn thiện prefix
                if ((j >= 3*DIST-1) && (((j+1) % (2*DIST)) == DIST)) begin : BLACK_CELL     // Black Cell khi j >= 3*DIST-1 và (j+1) nằm tại vị trí DIST
            // → ghép prefix hiện tại với prefix cách DIST bit
                    assign G[LEVELS+d+1][j] = G[LEVELS+d][j] | (P[LEVELS+d][j] & G[LEVELS+d][j-DIST]);
                    assign P[LEVELS+d+1][j] = P[LEVELS+d][j] & P[LEVELS+d][j-DIST];
                end
                else begin : PASS
                    assign G[LEVELS+d+1][j] = G[LEVELS+d][j];
                    assign P[LEVELS+d+1][j] = P[LEVELS+d][j];
                end
            end
        end
    endgenerate

    //========================================
    // 4. CARRY
    // Cin = ctrl
    //========================================
    assign carry[0] = ctrl;

    generate
        for (i = 0; i < WIDTH; i = i + 1) begin : CARRY_GEN
            assign carry[i+1] = G[FINAL][i] | (P[FINAL][i] & ctrl);
        end
    endgenerate

    //========================================
    // 5. RESULT (from Prefix Tree)
    //========================================
    wire a_ext_bit = a_signed ? a[WIDTH-1] : 1'b0;
    wire b_eff_ext = (b_signed ? b[WIDTH-1] : 1'b0) ^ ctrl;
    wire carry_ext = (a_ext_bit & b_eff_ext) | ((a_ext_bit ^ b_eff_ext) & carry[WIDTH]);

    assign result[WIDTH-1:0] = P[0] ^ carry[WIDTH-1:0];
    assign result[WIDTH]     = a_ext_bit ^ b_eff_ext ^ carry[WIDTH];
    assign result[WIDTH+1]   = a_ext_bit ^ b_eff_ext ^ carry_ext;

    //========================================
    // 6. FLAGS
    //========================================
    // Carry out của WIDTH-bit operation
    assign cout = carry[WIDTH];

    // Borrow: chỉ U - U
    assign borrow = ctrl & (~a_signed) & (~b_signed) & (~cout);

    // Overflow: chỉ S + S / S - S
    assign overflow = a_signed & b_signed & (carry[WIDTH-1] ^ carry[WIDTH]);

endmodule
