// Registered timing wrapper for 32-bit Adder/Subtractor Fmax measurement
// Registers all inputs and outputs so the critical path lies strictly between FFs.

module wrap_adder #(
    parameter int WIDTH = 32,
    parameter int ARCH  = 0,  // 0: rca, 1: cla, 2: bka, 3: ksa, 4: behavioral `+`, 5: ksa_pipe
    parameter int CUT   = $clog2(WIDTH) / 2
)(
    input  logic             clk,
    input  logic [WIDTH-1:0] a, b,
    input  logic             ctrl, a_signed, b_signed,
    output logic [WIDTH+1:0] result,
    output logic             cout, borrow, overflow
);
    logic [WIDTH-1:0] a_r, b_r;
    logic             ctrl_r, a_signed_r, b_signed_r;

    logic [WIDTH+1:0] result_w;
    logic             cout_w, borrow_w, overflow_w;

    always_ff @(posedge clk) begin
        a_r        <= a;
        b_r        <= b;
        ctrl_r     <= ctrl;
        a_signed_r <= a_signed;
        b_signed_r <= b_signed;
    end

    generate
        if (ARCH == 0) begin : GEN_RCA
            rca_addsub #(.WIDTH(WIDTH)) dut (
                .a        (a_r),
                .b        (b_r),
                .ctrl     (ctrl_r),
                .a_signed (a_signed_r),
                .b_signed (b_signed_r),
                .result   (result_w),
                .cout     (cout_w),
                .borrow   (borrow_w),
                .overflow (overflow_w)
            );
        end else if (ARCH == 1) begin : GEN_CLA
            cla_addsub #(.WIDTH(WIDTH)) dut (
                .a        (a_r),
                .b        (b_r),
                .ctrl     (ctrl_r),
                .a_signed (a_signed_r),
                .b_signed (b_signed_r),
                .result   (result_w),
                .cout     (cout_w),
                .borrow   (borrow_w),
                .overflow (overflow_w)
            );
        end else if (ARCH == 2) begin : GEN_BKA
            bka_addsub #(.WIDTH(WIDTH)) dut (
                .a        (a_r),
                .b        (b_r),
                .ctrl     (ctrl_r),
                .a_signed (a_signed_r),
                .b_signed (b_signed_r),
                .result   (result_w),
                .cout     (cout_w),
                .borrow   (borrow_w),
                .overflow (overflow_w)
            );
        end else if (ARCH == 3) begin : GEN_KSA
            ksa_addsub #(.WIDTH(WIDTH)) dut (
                .a        (a_r),
                .b        (b_r),
                .ctrl     (ctrl_r),
                .a_signed (a_signed_r),
                .b_signed (b_signed_r),
                .result   (result_w),
                .cout     (cout_w),
                .borrow   (borrow_w),
                .overflow (overflow_w)
            );
        end else if (ARCH == 4) begin : GEN_BEH
            // Reference: WIDTH-bit add written with `+` so Quartus can map it to the
            // dedicated carry chain; extension bits and flags use the same equations
            // as bka_addsub / ksa_addsub, so all outputs match the four DUTs.
            logic [WIDTH-1:0] b_eff;
            logic [WIDTH:0]   s;
            logic             a_x, b_x, c_w, c_w1, c_x;
            always_comb begin
                b_eff      = b_r ^ {WIDTH{ctrl_r}};
                s          = {1'b0, a_r} + {1'b0, b_eff} + {{WIDTH{1'b0}}, ctrl_r};
                c_w        = s[WIDTH];
                c_w1       = s[WIDTH-1] ^ a_r[WIDTH-1] ^ b_eff[WIDTH-1];
                a_x        = a_signed_r & a_r[WIDTH-1];
                b_x        = (b_signed_r & b_r[WIDTH-1]) ^ ctrl_r;
                c_x        = (a_x & b_x) | ((a_x ^ b_x) & c_w);
                result_w   = {a_x ^ b_x ^ c_x, a_x ^ b_x ^ c_w, s[WIDTH-1:0]};
                cout_w     = c_w;
                borrow_w   = ctrl_r & ~a_signed_r & ~b_signed_r & ~c_w;
                overflow_w = a_signed_r & b_signed_r & (c_w1 ^ c_w);
            end
        end else begin : GEN_KSA_PIPE
            logic unused_valid_out;
            ksa_addsub_pipe #(.WIDTH(WIDTH), .CUT(CUT)) dut (
                .clk       (clk),
                .rst       (1'b0),
                .valid_in  (1'b1),
                .a         (a_r),
                .b         (b_r),
                .ctrl      (ctrl_r),
                .a_signed  (a_signed_r),
                .b_signed  (b_signed_r),
                .result    (result_w),
                .cout      (cout_w),
                .borrow    (borrow_w),
                .overflow  (overflow_w),
                .valid_out (unused_valid_out)
            );
        end
    endgenerate

    always_ff @(posedge clk) begin
        result   <= result_w;
        cout     <= cout_w;
        borrow   <= borrow_w;
        overflow <= overflow_w;
    end
endmodule
