//      // verilator_coverage annotation
        //====================================================
        // SRT RADIX-4 DIVISION (SEQUENTIAL)
        //
        // a_signed = 0 : A (dividend) unsigned
        // a_signed = 1 : A (dividend) signed
        //
        // b_signed = 0 : B (divisor) unsigned
        // b_signed = 1 : B (divisor) signed
        //
        // Quotient digit set: {-2, -1, 0, +1, +2}
        // Note: WIDTH must be even.
        //====================================================
        module srt_radix4_divider #(
            parameter WIDTH = 32
        )(
 000011     input  wire [WIDTH-1:0] a, b,
 000003     input  wire             a_signed, b_signed,
 000002     input  wire             clk, rst, start,
 098568     output reg  [WIDTH-1:0] quotient, remainder,
 000002     output reg              div_by_zero,
 522251     output reg              done
        );
        
            //========================================
            // REGISTERS & NORMALIZATION
            //========================================
 296648     reg signed [WIDTH+3:0] rem_reg;
 002418     reg        [WIDTH-3:0] q_pos, q_neg;
 000001     reg        [WIDTH-1:0] d_norm;
 066048     reg        [WIDTH+1:0] a_reg;
%000000     reg        [5:0]       norm_shift;
            localparam integer     CNT_W        = $clog2(WIDTH / 2 + 2);
            localparam integer     LAST_CNT_INT = WIDTH / 2;
            localparam [CNT_W-1:0] LAST_CNT     = LAST_CNT_INT[CNT_W-1:0];
 522251     reg        [CNT_W-1:0] count;
 000005     reg                    q_sign, r_sign;
 522252     reg                    running;
        
 000012     wire [WIDTH-1:0] a_mag = (a_signed && a[WIDTH-1]) ? (~a + 1'b1) : a;
 002048     wire [WIDTH-1:0] b_mag = (b_signed && b[WIDTH-1]) ? (~b + 1'b1) : b;
        
            integer lz;
%000000     reg [5:0]         lzc;
 000003     reg [WIDTH-1:0]   b_norm_init;
 001792     reg [2*WIDTH-1:0] a_aligned;
        
 000001     always @(*) begin
 000001         lzc = 0;
 000001         for (lz = WIDTH - 1; lz >= 0; lz = lz - 1) begin
 7608073             if (b_mag[lz] == 1'b0 && ({26'd0, lzc} == (WIDTH - 1 - lz)))
 7608073                 lzc = lzc + 1'b1;
                end
 000001         b_norm_init = b_mag << lzc;
 000001         a_aligned   = {{WIDTH{1'b0}}, a_mag} << lzc;
            end
        
            //========================================
            // SRT RADIX-4 STEP (COMBINATIONAL)
            //========================================
 296648     reg signed [WIDTH+3:0] rem_shifted;
 412838     reg signed [WIDTH+3:0] rem_next;
%000000     reg signed [WIDTH+3:0] d_ext, d2_ext, half_d, one_half_d;
 002418     reg        [WIDTH-1:0] q_pos_next, q_neg_next;
        
 000001     always @(*) begin
 000001         d_ext      = $signed({4'b0000, d_norm});
 000001         d2_ext     = d_ext <<< 1;
 000001         half_d     = $signed({5'b00000, d_norm[WIDTH-1:1]});
 000001         one_half_d = d_ext + half_d; // 1.5 * d_norm
        
 000001         rem_shifted = (rem_reg <<< 2) | {{(WIDTH+2){1'b0}}, a_reg[WIDTH+1:WIDTH]};
        
 104368         if (rem_shifted >= one_half_d) begin
 104368             rem_next   = rem_shifted - d2_ext;
 104368             q_pos_next = {q_pos[WIDTH-3:0], 2'd2};
 104368             q_neg_next = {q_neg[WIDTH-3:0], 2'd0};
                end
 319565         else if (rem_shifted >= half_d) begin
 319565             rem_next   = rem_shifted - d_ext;
 319565             q_pos_next = {q_pos[WIDTH-3:0], 2'd1};
 319565             q_neg_next = {q_neg[WIDTH-3:0], 2'd0};
                end
 1174241         else if (rem_shifted > -half_d) begin
 1174241             rem_next   = rem_shifted;
 1174241             q_pos_next = {q_pos[WIDTH-3:0], 2'd0};
 1174241             q_neg_next = {q_neg[WIDTH-3:0], 2'd0};
                end
 090748         else if (rem_shifted > -one_half_d) begin
 138967             rem_next   = rem_shifted + d_ext;
 138967             q_pos_next = {q_pos[WIDTH-3:0], 2'd0};
 138967             q_neg_next = {q_neg[WIDTH-3:0], 2'd1};
                end
 090748         else begin
 090748             rem_next   = rem_shifted + d2_ext;
 090748             q_pos_next = {q_pos[WIDTH-3:0], 2'd0};
 090748             q_neg_next = {q_neg[WIDTH-3:0], 2'd2};
                end
            end
        
            // Final correction
            /* verilator lint_off UNUSEDSIGNAL */
%000000     reg signed [WIDTH+3:0] rem_corr;
            /* verilator lint_on UNUSEDSIGNAL */
 006356     reg        [WIDTH-1:0] q_raw, q_corr, r_corr;
        
 000001     always @(*) begin
 000001         q_raw = q_pos_next - q_neg_next;
 410787         if (rem_next < 0) begin
 410787             q_corr   = q_raw - 1'b1;
 410787             rem_corr = rem_next + d_ext;
                end
 1417102         else begin
 1417102             q_corr   = q_raw;
 1417102             rem_corr = rem_next;
                end
 000001         r_corr = rem_corr[WIDTH-1:0] >> norm_shift;
            end
        
            //========================================
            // SEQUENTIAL CONTROL
            //========================================
 1827888     always @(posedge clk or posedge rst) begin
 000003         if (rst) begin
 000003             rem_reg     <= 0;
 000003             q_pos       <= 0;
 000003             q_neg       <= 0;
 000003             d_norm      <= 0;
 000003             a_reg       <= 0;
 000003             norm_shift  <= 0;
 000003             count       <= 0;
 000003             q_sign      <= 0;
 000003             r_sign      <= 0;
 000003             quotient    <= 0;
 000003             remainder   <= 0;
 000003             div_by_zero <= 0;
 000003             done        <= 0;
 000003             running     <= 0;
                end
 261127         else if (start) begin
 000001             if (b == {WIDTH{1'b0}}) begin
 000001                 quotient    <= 0;
 000001                 remainder   <= 0;
 000001                 div_by_zero <= 1'b1;
 000001                 done        <= 1'b1;
 000001                 running     <= 1'b0;
                    end
 261126             else begin
 261126                 d_norm      <= b_norm_init;
 261126                 norm_shift  <= lzc;
                        // Initialize rem_reg < 0.5 * d_norm so SRT invariant holds on cycle 0
 261126                 rem_reg     <= $signed({6'b000000, a_aligned[2*WIDTH-1:WIDTH+2]});
 261126                 a_reg       <= a_aligned[WIDTH+1:0];
 261126                 q_pos       <= 0;
 261126                 q_neg       <= 0;
 261126                 count       <= 0;
 261126                 q_sign      <= (a_signed & a[WIDTH-1]) ^ (b_signed & b[WIDTH-1]);
 261126                 r_sign      <= (a_signed & a[WIDTH-1]);
 261126                 quotient    <= 0;
 261126                 remainder   <= 0;
 261126                 div_by_zero <= 1'b0;
 261126                 done        <= 1'b0;
 261126                 running     <= 1'b1;
                    end
                end
 261128         else if (running && !done) begin
 1305630             rem_reg <= rem_next;
 1305630             a_reg   <= {a_reg[WIDTH-1:0], 2'b00};
 1305630             q_pos   <= q_pos_next[WIDTH-3:0];
 1305630             q_neg   <= q_neg_next[WIDTH-3:0];
        
                    // (WIDTH/2 + 1) cycles to consume WIDTH+2 bits of a_reg
 261126             if (count == LAST_CNT) begin
 261126                 quotient  <= q_sign ? (~q_corr + 1'b1) : q_corr;
 261126                 remainder <= r_sign ? (~r_corr + 1'b1) : r_corr;
 261126                 done      <= 1'b1;
 261126                 running   <= 1'b0;
                    end
 1044504             else begin
 1044504                 count <= count + 1'b1;
                    end
                end
            end
        
        endmodule
        
