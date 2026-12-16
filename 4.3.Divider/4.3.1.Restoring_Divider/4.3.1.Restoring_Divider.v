//====================================================
// RESTORING DIVISION (SEQUENTIAL)
//
// a_signed = 0 : A (dividend) unsigned
// a_signed = 1 : A (dividend) signed
//
// b_signed = 0 : B (divisor) unsigned
// b_signed = 1 : B (divisor) signed
//====================================================
module restoring_divider #(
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
    // REGISTERS & SIGNALS
    //========================================
    reg  [WIDTH-1:0] rem_reg;
    reg  [WIDTH-1:0] quot_reg, div_reg;
    reg  [WIDTH-1:0] count;
    reg              q_sign, r_sign;
    localparam [WIDTH-1:0] LAST_CNT = WIDTH - 1;

    wire [WIDTH-1:0] a_mag = (a_signed && a[WIDTH-1]) ? (~a + 1'b1) : a;
    wire [WIDTH-1:0] b_mag = (b_signed && b[WIDTH-1]) ? (~b + 1'b1) : b;

    reg  [WIDTH:0]   rem_shifted;
    reg  [WIDTH:0]   rem_sub;

    //========================================
    // RESTORING STEP (COMBINATIONAL)
    //========================================
    always @(*) begin
        rem_shifted = {rem_reg, quot_reg[WIDTH-1]};
        rem_sub     = rem_shifted - {1'b0, div_reg};
    end

    //========================================
    // SEQUENTIAL CONTROL
    //========================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rem_reg     <= 0;
            quot_reg    <= 0;
            div_reg     <= 0;
            count       <= 0;
            q_sign      <= 0;
            r_sign      <= 0;
            quotient    <= 0;
            remainder   <= 0;
            div_by_zero <= 0;
            done        <= 0;
        end
        else if (start) begin
            if (b == {WIDTH{1'b0}}) begin
                quotient    <= 0;
                remainder   <= 0;
                div_by_zero <= 1'b1;
                done        <= 1'b1;
            end
            else begin
                rem_reg     <= 0;
                quot_reg    <= a_mag;
                div_reg     <= b_mag;
                count       <= 0;
                q_sign      <= (a_signed & a[WIDTH-1]) ^ (b_signed & b[WIDTH-1]);
                r_sign      <= (a_signed & a[WIDTH-1]);
                quotient    <= 0;
                remainder   <= 0;
                div_by_zero <= 1'b0;
                done        <= 1'b0;
            end
        end
        else if (!done) begin
            // If rem_sub >= 0 (MSB == 0), keep subtraction and set Q[0] = 1
            // Else restore rem_shifted and set Q[0] = 0
            if (!rem_sub[WIDTH]) begin
                rem_reg  <= rem_sub[WIDTH-1:0];
                quot_reg <= {quot_reg[WIDTH-2:0], 1'b1};
            end
            else begin
                rem_reg  <= rem_shifted[WIDTH-1:0];
                quot_reg <= {quot_reg[WIDTH-2:0], 1'b0};
            end

            if (count == LAST_CNT) begin
                quotient  <= q_sign ? (~((!rem_sub[WIDTH]) ? {quot_reg[WIDTH-2:0], 1'b1} : {quot_reg[WIDTH-2:0], 1'b0}) + 1'b1)
                                    : ((!rem_sub[WIDTH]) ? {quot_reg[WIDTH-2:0], 1'b1} : {quot_reg[WIDTH-2:0], 1'b0});
                remainder <= r_sign ? (~((!rem_sub[WIDTH]) ? rem_sub[WIDTH-1:0] : rem_shifted[WIDTH-1:0]) + 1'b1)
                                    : ((!rem_sub[WIDTH]) ? rem_sub[WIDTH-1:0] : rem_shifted[WIDTH-1:0]);
                done      <= 1'b1;
            end
            else begin
                count <= count + 1'b1;
            end
        end
    end

endmodule
