//      // verilator_coverage annotation
        //====================================================
        // SEQUENTIAL BOOTH RADIX-4 MULTIPLIER
        //
        // a_signed = 0 : A unsigned
        // a_signed = 1 : A signed
        //
        // b_signed = 0 : B unsigned
        // b_signed = 1 : B signed
        //
        // Radix-4 Booth encoding on {Q[1:0], Qm1}:
        //   000, 111 :  0
        //   001, 010 : +M
        //   011      : +2M
        //   100      : -2M
        //   101, 110 : -M
        // Note: WIDTH must be even.
        //====================================================
        module booth_radix4 #(
            parameter WIDTH = 32
        )(
 000011     input  wire [WIDTH-1:0]   a, b,
 000003     input  wire               a_signed, b_signed,
 000002     input  wire               clk, rst, start,
 131075     output reg  [2*WIDTH-1:0] result,
 524303     output reg                done
        );
        
            //========================================
            // REGISTERS & SIGNALS
            //========================================
 557558     reg signed [WIDTH+1:0] M_reg, A_reg;
 672786     reg        [WIDTH+1:0] Q_reg;
 590866     reg                    Qm1;
            localparam integer     CNT_W        = $clog2(WIDTH / 2 + 2);
            localparam integer     LAST_CNT_INT = WIDTH / 2;
            localparam [CNT_W-1:0] LAST_CNT     = LAST_CNT_INT[CNT_W-1:0];
 524303     reg        [CNT_W-1:0] count;
 001028     reg                    result_sign;
        
 000005     wire [WIDTH:0] a_ext = a_signed ? {a[WIDTH-1], a} : {1'b0, a};
 001027     wire [WIDTH:0] b_ext = b_signed ? {b[WIDTH-1], b} : {1'b0, b};
        
%000000     wire signed [WIDTH+1:0] a_mag = (a_signed && a[WIDTH-1]) ? -$signed({a_ext[WIDTH], a_ext}) : $signed({1'b0, a_ext});
%000000     wire        [WIDTH+1:0] b_mag = (b_signed && b[WIDTH-1]) ? {1'b0, -$signed(b_ext)} : {1'b0, b_ext};
        
 636268     reg signed [WIDTH+1:0] A_next;
 636268     wire [2*WIDTH-1:0]     mag_product = {A_next[WIDTH-1:0], Q_reg[WIDTH+1:2]};
        
            // Combinational Booth Radix-4 step
 000001     always @(*) begin
 000001         case ({Q_reg[1:0], Qm1})
                    3'b001,
 426506             3'b010:  A_next = A_reg + M_reg;
 114689             3'b011:  A_next = A_reg + (M_reg <<< 1);
 279046             3'b100:  A_next = A_reg - (M_reg <<< 1);
                    3'b101,
 294922             3'b110:  A_next = A_reg - M_reg;
 719905             default: A_next = A_reg;
                endcase
            end
        
            //========================================
            // SEQUENTIAL CONTROL
            //========================================
 1835067     always @(posedge clk or posedge rst) begin
 000003         if (rst) begin
 000003             M_reg       <= 0;
 000003             A_reg       <= 0;
 000003             Q_reg       <= 0;
 000003             Qm1         <= 0;
 000003             count       <= 0;
 000003             result      <= 0;
 000003             result_sign <= 0;
 000003             done        <= 0;
                end
 262152         else if (start) begin
                    // Convert operands to positive magnitudes
 262152             M_reg       <= a_mag;
 262152             Q_reg       <= b_mag;
 262152             A_reg       <= 0;
 262152             Qm1         <= 0;
 262152             count       <= 0;
 262152             result_sign <= (a_signed & a[WIDTH-1]) ^ (b_signed & b[WIDTH-1]);
 262152             result      <= 0;
 262152             done        <= 0;
                end
 262151         else if (!done) begin
                    // Arithmetic right shift by 2 bits
 1310761             Qm1   <= Q_reg[1];
 1310761             Q_reg <= {A_next[1:0], Q_reg[WIDTH+1:2]};
 1310761             A_reg <= {{2{A_next[WIDTH+1]}}, A_next[WIDTH+1:2]};
        
                    // Total (WIDTH/2 + 1) cycles to cover extra sign/zero bit
 262152             if (count == LAST_CNT) begin
 262152                 result <= result_sign ? (~mag_product + 1'b1) : mag_product;
 262152                 done   <= 1'b1;
                    end
 1048609             else begin
 1048609                 count <= count + 1'b1;
                    end
                end
            end
        
        endmodule
        
