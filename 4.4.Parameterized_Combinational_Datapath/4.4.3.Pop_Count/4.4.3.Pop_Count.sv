module popcount_lut #(
    parameter int LUT_BITS = 8, //>=1
    parameter int OUT_W    = (LUT_BITS <= 1) ? 1 : $clog2(LUT_BITS + 1)
)(
    input  logic [LUT_BITS-1:0] data,
    output logic [OUT_W-1:0]    count
);
    // Generic LUT-style combinational lookup.
    always_comb begin
        count = '0;
        for (int i = 0; i < LUT_BITS; i++) begin
            count = count + OUT_W'(data[i]);
        end
    end
endmodule

module csa_3to2 #(
    parameter int WIDTH = 8
)(
    input  logic [WIDTH-1:0] a, b, c,
    output logic [WIDTH-1:0] sum, carry
);

    always_comb begin
        sum   = a ^ b ^ c;
        carry = ((a & b) | (a & c) | (b & c)) << 1;
    end
endmodule

module csa_reduce_tree #(
    parameter int N     = 1,    // >= 1, number of operands to reduce
    parameter int WIDTH = 8
)(
    input  logic [WIDTH-1:0] in_data [0:N-1],
    output logic [WIDTH-1:0] out_sum, out_carry
);
    generate
        if (N == 1) begin : BASE_1            //case1: 1 operand
            always_comb begin
                out_sum   = in_data[0];
                out_carry = '0;
            end
        end
        else if (N == 2) begin : BASE_2       //case2: 2 operands

            always_comb begin
                out_sum   = in_data[0];
                out_carry = in_data[1];
            end
        end
        else begin : REDUCE                 // Recursive case: N >= 3
            localparam int NEXT_N = 2 * (N / 3) + (N % 3);  // operands after one level: 2*floor(N/3) + N%3
            logic [WIDTH-1:0] next_data [0:NEXT_N-1];

            genvar g;
            for (g = 0; g < N / 3; g++) begin : CSA_GROUP
                logic [WIDTH-1:0] local_sum, local_carry;

                csa_3to2 #(
                    .WIDTH(WIDTH)
                ) csa (
                    .a    (in_data[3*g]),
                    .b    (in_data[3*g + 1]),
                    .c    (in_data[3*g + 2]),
                    .sum  (local_sum),
                    .carry(local_carry)
                );

                assign next_data[2*g]     = local_sum;
                assign next_data[2*g + 1] = local_carry;
            end

            if ((N % 3) == 1) begin : REM_1             // leftover operand(s) when N % 3 != 0
                assign next_data[NEXT_N-1] = in_data[N-1];
            end
            else if ((N % 3) == 2) begin : REM_2        // leftover operand(s) when N % 3 != 0
                assign next_data[NEXT_N-2] = in_data[N-2];
                assign next_data[NEXT_N-1] = in_data[N-1];
            end

            csa_reduce_tree #(
                .N    (NEXT_N),
                .WIDTH(WIDTH)
            ) next_stage (
                .in_data  (next_data),
                .out_sum  (out_sum),
                .out_carry(out_carry)
            );
        end
    endgenerate
endmodule

module brent_kung_adder #(
    parameter int WIDTH = 8       // >=1, arbitrary
)(
    input  logic [WIDTH-1:0] a, b,
    input  logic             cin,

    output logic [WIDTH-1:0] sum,
    output logic             cout
);

    // Pad to a power of 2 for the standard Brent-Kung adder
    localparam int LEVELS = (WIDTH <= 1) ? 0 : $clog2(WIDTH);
    localparam int PAD_W = (WIDTH <= 1) ? 1 : (1 << LEVELS);

    logic [PAD_W-1:0] p, g;
    logic [PAD_W-1:0] P [0:LEVELS];
    logic [PAD_W-1:0] G [0:LEVELS];

    logic [PAD_W-1:0] PD [0:((LEVELS > 0) ? LEVELS-1 : 0)];
    logic [PAD_W-1:0] GD [0:((LEVELS > 0) ? LEVELS-1 : 0)];

    logic [WIDTH:0] carry;

    generate    // Initial P/G
        genvar i_init;
        for (i_init = 0; i_init < PAD_W; i_init++) begin : INIT
            if (i_init < WIDTH) begin : REAL
                assign p[i_init] = a[i_init] ^ b[i_init];
                assign g[i_init] = a[i_init] & b[i_init];
            end
            else begin : PAD
                // Identity: P=1, G=0
                assign p[i_init] = 1'b1;
                assign g[i_init] = 1'b0;
            end
        end
    endgenerate

    assign P[0] = p;
    assign G[0] = g;

    generate
        genvar l_up;
        for (l_up = 0; l_up < LEVELS; l_up++) begin : UP      // UP-SWEEP
            localparam int DIST = 1 << l_up;
            genvar i_up;
            for (i_up = 0; i_up < PAD_W; i_up++) begin : NODE
                if ((i_up >= DIST) && (((i_up + 1) % (2 * DIST)) == 0)) begin : COMBINE
                    assign G[l_up+1][i_up] = G[l_up][i_up] | (P[l_up][i_up] & G[l_up][i_up-DIST]);
                    assign P[l_up+1][i_up] = P[l_up][i_up] & P[l_up][i_up-DIST];
                end
                else begin : COPY
                    assign G[l_up+1][i_up] = G[l_up][i_up];
                    assign P[l_up+1][i_up] = P[l_up][i_up];
                end
            end
        end
        if (LEVELS > 1) begin : HAS_DOWN    // DOWN-SWEEP
            assign PD[0] = P[LEVELS];
            assign GD[0] = G[LEVELS];
            genvar l_down;
            for (l_down = 0; l_down < LEVELS-1; l_down++) begin : DOWN
                localparam int DIST = 1 << (LEVELS-l_down-2);
                genvar i_down;
                for (i_down = 0; i_down < PAD_W; i_down++) begin : NODE
                    if ((i_down >= (3*DIST-1)) &&(((i_down-(3*DIST-1)) % (2*DIST)) == 0)) begin : COMBINE
                        assign GD[l_down+1][i_down] = GD[l_down][i_down] | (PD[l_down][i_down] & GD[l_down][i_down-DIST]);
                        assign PD[l_down+1][i_down] = PD[l_down][i_down] & PD[l_down][i_down-DIST];
                    end
                    else begin : COPY
                        assign GD[l_down+1][i_down] = GD[l_down][i_down];
                        assign PD[l_down+1][i_down] = PD[l_down][i_down];
                    end
                end
            end
        end
    endgenerate

    generate    // Final carry + sum
        if (WIDTH == 1) begin : W1
            always_comb begin
                carry    = '0;
                carry[0] = cin;

                carry[1] = g[0] | (p[0] & cin);
                sum[0]  = p[0] ^ carry[0];

                cout = carry[1];
            end
        end
        else if (LEVELS == 1) begin : W2
            always_comb begin
                carry    = '0;
                carry[0] = cin;

            for (int i = 0; i < WIDTH; i++) begin
                carry[i+1] = G[LEVELS][i] | (P[LEVELS][i] & cin);
                sum[i] = p[i] ^ carry[i];
                end
            cout = carry[WIDTH];
            end
        end
    else begin : WN
        always_comb begin
            carry    = '0;
            carry[0] = cin;
            for (int i = 0; i < WIDTH; i++) begin
                carry[i+1] = GD[LEVELS-1][i] | (PD[LEVELS-1][i] & cin);
                sum[i] = p[i] ^ carry[i];
            end
            cout = carry[WIDTH];
        end
    end
    endgenerate
endmodule

module popcount_lut_csa #(
    parameter int WIDTH    = 1024,
    parameter int LUT_BITS = 8,
    parameter int COUNT_W  = (WIDTH <= 1) ? 1 : $clog2(WIDTH + 1)
)(
    input  logic [WIDTH-1:0] data,
    output logic [COUNT_W-1:0] count
);
    localparam int NUM_CHUNKS = (WIDTH + LUT_BITS - 1) / LUT_BITS;
    localparam int LUT_COUNT_W = (LUT_BITS <= 1) ? 1 : $clog2(LUT_BITS + 1);

    logic [LUT_BITS-1:0] lut_input [0:NUM_CHUNKS-1];
    logic [LUT_COUNT_W-1:0] partial_count_small [0:NUM_CHUNKS-1];
    logic [COUNT_W-1:0] partial_count [0:NUM_CHUNKS-1];

    generate
    genvar g_lut;
    for (g_lut = 0; g_lut < NUM_CHUNKS; g_lut++) begin : LUT_GROUP
        localparam int START = g_lut * LUT_BITS;
        localparam int THIS_W = ((WIDTH - START) < LUT_BITS) ? (WIDTH - START) : LUT_BITS;

        always_comb begin
            lut_input[g_lut] = '0;
            lut_input[g_lut][THIS_W-1:0] = data[START +: THIS_W];
        end

        popcount_lut #(
            .LUT_BITS(LUT_BITS)
        ) lut (
            .data (lut_input[g_lut]),
            .count(partial_count_small[g_lut])
        );

        assign partial_count[g_lut] = COUNT_W'(partial_count_small[g_lut]);
    end
    endgenerate

    logic [COUNT_W-1:0] csa_sum, csa_carry;
    csa_reduce_tree #(
        .N    (NUM_CHUNKS),
        .WIDTH(COUNT_W)
    ) reducer (
        .in_data  (partial_count),
        .out_sum  (csa_sum),
        .out_carry(csa_carry)
    );

    /* verilator lint_off UNUSEDSIGNAL */
    logic unused_cout;
    /* verilator lint_on UNUSEDSIGNAL */

    brent_kung_adder #(
        .WIDTH(COUNT_W)
    ) final_adder (
        .a   (csa_sum),
        .b   (csa_carry),
        .cin (1'b0),
        .sum (count),
        .cout(unused_cout)
    );

endmodule
