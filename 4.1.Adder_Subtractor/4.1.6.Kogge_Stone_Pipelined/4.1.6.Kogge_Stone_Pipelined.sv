//====================================================
// 2-Stage Pipelined Kogge-Stone Adder / Subtractor
//
// Latency: 2 clock edges (stage-1 capture edge through
//          downstream sample edge when valid_out == 1)
// Throughput: 1 operation per clock cycle (always ready,
//             no backpressure)
//
// CUT = number of prefix stages in stage 1 (default:
//       STAGES / 2, i.e. 2 for WIDTH=32 — balanced
//       against stage-2 carry/sum/flag logic).
//       Data registers omit reset to save area; only
//       valid_out resets asynchronously on high rst.
//====================================================
module ksa_addsub_pipe #(
    parameter WIDTH = 32,
    parameter CUT   = $clog2(WIDTH) / 2
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             valid_in,
    input  wire [WIDTH-1:0] a, b,
    input  wire             ctrl, a_signed, b_signed,
    output wire [WIDTH+1:0] result,
    output wire             cout, borrow, overflow,
    output reg              valid_out
);

    localparam STAGES = $clog2(WIDTH);

    //========================================
    // STAGE 1: PRE-PROCESSING & PREFIX [0..CUT-1]
    //========================================
    wire [WIDTH-1:0] b_eff;
    wire [WIDTH-1:0] P1 [0:CUT];
    wire [WIDTH-1:0] G1 [0:CUT];

    assign b_eff = b ^ {WIDTH{ctrl}};
    assign P1[0] = a ^ b_eff;
    assign G1[0] = a & b_eff;

    wire a_ext_bit = a_signed ? a[WIDTH-1] : 1'b0;
    wire b_eff_ext = (b_signed ? b[WIDTH-1] : 1'b0) ^ ctrl;

    genvar s, i;
    generate
        for (s = 0; s < CUT; s = s + 1) begin : STAGE1
            for (i = 0; i < WIDTH; i = i + 1) begin : BIT
                if (i >= (1 << s)) begin : BLACK_CELL
                    assign G1[s+1][i] = G1[s][i] | (P1[s][i] & G1[s][i-(1 << s)]);
                    assign P1[s+1][i] = P1[s][i] & P1[s][i-(1 << s)];
                end
                else begin : PASS
                    assign G1[s+1][i] = G1[s][i];
                    assign P1[s+1][i] = P1[s][i];
                end
            end
        end
    endgenerate

    //========================================
    // PIPELINE REGISTERS (STAGE 1 -> STAGE 2)
    //========================================
    reg [WIDTH-1:0] g_q, p_q, p0_q;
    reg             ctrl_q, as_q, bs_q, aext_q, bext_q;

    always @(posedge clk) begin
        g_q    <= G1[CUT];
        p_q    <= P1[CUT];
        p0_q   <= P1[0];
        ctrl_q <= ctrl;
        as_q   <= a_signed;
        bs_q   <= b_signed;
        aext_q <= a_ext_bit;
        bext_q <= b_eff_ext;
    end

    always @(posedge clk or posedge rst) if (rst) valid_out <= 1'b0; else valid_out <= valid_in;

    //========================================
    // STAGE 2: PREFIX [CUT..STAGES-1], CARRY, SUM, FLAGS
    //========================================
    wire [WIDTH-1:0] P2 [CUT:STAGES];
    wire [WIDTH-1:0] G2 [CUT:STAGES];
    wire [WIDTH:0]   carry;

    assign P2[CUT] = p_q;
    assign G2[CUT] = g_q;

    generate
        for (s = CUT; s < STAGES; s = s + 1) begin : STAGE2
            for (i = 0; i < WIDTH; i = i + 1) begin : BIT
                if (i >= (1 << s)) begin : BLACK_CELL
                    assign G2[s+1][i] = G2[s][i] | (P2[s][i] & G2[s][i-(1 << s)]);
                    assign P2[s+1][i] = P2[s][i] & P2[s][i-(1 << s)];
                end
                else begin : PASS
                    assign G2[s+1][i] = G2[s][i];
                    assign P2[s+1][i] = P2[s][i];
                end
            end
        end
    endgenerate

    assign carry[0] = ctrl_q;

    generate
        for (i = 0; i < WIDTH; i = i + 1) begin : CARRY_GEN
            assign carry[i+1] = G2[STAGES][i] | (P2[STAGES][i] & ctrl_q);
        end
    endgenerate

    wire carry_ext = (aext_q & bext_q) | ((aext_q ^ bext_q) & carry[WIDTH]);

    assign result[WIDTH-1:0] = p0_q ^ carry[WIDTH-1:0];
    assign result[WIDTH]     = aext_q ^ bext_q ^ carry[WIDTH];
    assign result[WIDTH+1]   = aext_q ^ bext_q ^ carry_ext;

    assign cout     = carry[WIDTH];
    assign borrow   = ctrl_q & (~as_q) & (~bs_q) & (~cout);
    assign overflow = as_q & bs_q & (carry[WIDTH-1] ^ carry[WIDTH]);

endmodule
