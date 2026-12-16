//====================================================
// SRT RADIX-2 DIVISION (SEQUENTIAL)
//
// a_signed = 0 : A (dividend) unsigned
// a_signed = 1 : A (dividend) signed
//
// b_signed = 0 : B (divisor) unsigned
// b_signed = 1 : B (divisor) signed
//
// Quotient digit set: {-1, 0, +1}
//====================================================
module srt_radix2_divider #(
    parameter WIDTH = 32
)(
    input  wire [WIDTH-1:0] a, b,
    input  wire             a_signed, b_signed,
    input  wire             clk, rst, start,
    output reg  [WIDTH-1:0] quotient, remainder,
    output reg              div_by_zero,
    output reg              done
);

    //========================================
    // REGISTERS & NORMALIZATION
    //========================================
    reg signed [WIDTH+2:0] rem_reg;
    reg        [WIDTH-2:0] q_pos, q_neg;
    reg        [WIDTH-1:0] d_norm;
    reg        [WIDTH-1:0] a_reg;
    reg        [5:0]       norm_shift;
    reg        [WIDTH-1:0] count;
    reg                    q_sign, r_sign;
    reg                    running;
    localparam [WIDTH-1:0] LAST_CNT = WIDTH - 1;

    wire [WIDTH-1:0] a_mag = (a_signed && a[WIDTH-1]) ? (~a + 1'b1) : a;
    wire [WIDTH-1:0] b_mag = (b_signed && b[WIDTH-1]) ? (~b + 1'b1) : b;

    // Leading-zero counter for divisor normalization
    integer lz;
    reg [5:0]       lzc;
    reg [WIDTH-1:0] b_norm_init;
    reg [2*WIDTH-1:0] a_aligned;

    always @(*) begin
        lzc = 0;
        for (lz = WIDTH - 1; lz >= 0; lz = lz - 1) begin
            if (b_mag[lz] == 1'b0 && ({26'd0, lzc} == (WIDTH - 1 - lz)))
                lzc = lzc + 1'b1;
        end
        b_norm_init = b_mag << lzc;
        a_aligned   = {{WIDTH{1'b0}}, a_mag} << lzc;
    end

    //========================================
    // SRT RADIX-2 STEP (COMBINATIONAL)
    //========================================
    reg signed [WIDTH+2:0] rem_shifted;
    reg signed [WIDTH+2:0] rem_next;
    reg signed [WIDTH+2:0] half_d, d_ext;
    reg        [WIDTH-1:0] q_pos_next, q_neg_next;

    always @(*) begin
        d_ext       = $signed({3'b000, d_norm});
        half_d      = $signed({4'b0000, d_norm[WIDTH-1:1]}); // 0.5 * d_norm
        rem_shifted = (rem_reg <<< 1) | {{(WIDTH+2){1'b0}}, a_reg[WIDTH-1]};

        if (rem_shifted >= half_d) begin
            rem_next   = rem_shifted - d_ext;
            q_pos_next = {q_pos[WIDTH-2:0], 1'b1};
            q_neg_next = {q_neg[WIDTH-2:0], 1'b0};
        end
        else if (rem_shifted < -half_d) begin
            rem_next   = rem_shifted + d_ext;
            q_pos_next = {q_pos[WIDTH-2:0], 1'b0};
            q_neg_next = {q_neg[WIDTH-2:0], 1'b1};
        end
        else begin
            rem_next   = rem_shifted;
            q_pos_next = {q_pos[WIDTH-2:0], 1'b0};
            q_neg_next = {q_neg[WIDTH-2:0], 1'b0};
        end
    end

    // Final correction
    /* verilator lint_off UNUSEDSIGNAL */
    reg signed [WIDTH+2:0] rem_corr;
    /* verilator lint_on UNUSEDSIGNAL */
    reg        [WIDTH-1:0] q_raw, q_corr, r_corr;

    always @(*) begin
        q_raw = q_pos_next - q_neg_next;
        if (rem_next < 0) begin
            q_corr   = q_raw - 1'b1;
            rem_corr = rem_next + d_ext;
        end
        else begin
            q_corr   = q_raw;
            rem_corr = rem_next;
        end
        r_corr = rem_corr[WIDTH-1:0] >> norm_shift;
    end

    //========================================
    // SEQUENTIAL CONTROL
    //========================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rem_reg     <= 0;
            q_pos       <= 0;
            q_neg       <= 0;
            d_norm      <= 0;
            a_reg       <= 0;
            norm_shift  <= 0;
            count       <= 0;
            q_sign      <= 0;
            r_sign      <= 0;
            quotient    <= 0;
            remainder   <= 0;
            div_by_zero <= 0;
            done        <= 0;
            running     <= 0;
        end
        else if (start) begin
            if (b == {WIDTH{1'b0}}) begin
                quotient    <= 0;
                remainder   <= 0;
                div_by_zero <= 1'b1;
                done        <= 1'b1;
                running     <= 1'b0;
            end
            else begin
                d_norm      <= b_norm_init;
                norm_shift  <= lzc;
                rem_reg     <= $signed({3'b000, a_aligned[2*WIDTH-1:WIDTH]});
                a_reg       <= a_aligned[WIDTH-1:0];
                q_pos       <= 0;
                q_neg       <= 0;
                count       <= 0;
                q_sign      <= (a_signed & a[WIDTH-1]) ^ (b_signed & b[WIDTH-1]);
                r_sign      <= (a_signed & a[WIDTH-1]);
                quotient    <= 0;
                remainder   <= 0;
                div_by_zero <= 1'b0;
                done        <= 1'b0;
                running     <= 1'b1;
            end
        end
        else if (running && !done) begin
            rem_reg <= rem_next;
            a_reg   <= {a_reg[WIDTH-2:0], 1'b0};
            q_pos   <= q_pos_next[WIDTH-2:0];
            q_neg   <= q_neg_next[WIDTH-2:0];

            if (count == LAST_CNT) begin
                quotient  <= q_sign ? (~q_corr + 1'b1) : q_corr;
                remainder <= r_sign ? (~r_corr + 1'b1) : r_corr;
                done      <= 1'b1;
                running   <= 1'b0;
            end
            else begin
                count <= count + 1'b1;
            end
        end
    end

endmodule
