// Registered timing wrapper for 32-bit Multiplier Fmax measurement
// Registers all inputs and outputs so the critical path lies strictly between FFs.

module wrap_mult #(
    parameter int WIDTH = 32
)(
    input  logic               clk,
    input  logic [WIDTH-1:0]   a, b,
    input  logic               a_signed, b_signed,
    output logic [2*WIDTH-1:0] result
);
    logic [WIDTH-1:0]   a_r, b_r;
    logic               a_signed_r, b_signed_r;
    logic [2*WIDTH-1:0] result_w;

    always_ff @(posedge clk) begin
        a_r        <= a;
        b_r        <= b;
        a_signed_r <= a_signed;
        b_signed_r <= b_signed;
    end

    radix4_dadda_multiplier #(.WIDTH(WIDTH)) dut (
        .a        (a_r),
        .b        (b_r),
        .a_signed (a_signed_r),
        .b_signed (b_signed_r),
        .result   (result_w)
    );

    always_ff @(posedge clk) begin
        result <= result_w;
    end
endmodule
