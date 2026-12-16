`timescale 1ns/1ps
module trace_seq;
    logic clk = 0;
    always #5 clk = ~clk;
    logic rst = 1, start = 0;
    logic [7:0] a = 8'd171, b = 8'd3;
    logic [15:0] p_sa, p_r2, p_r4;
    logic [7:0] q_rs, r_rs, q_nr, r_nr, q_s2, r_s2, q_s4, r_s4;
    logic d_sa, d_r2, d_r4, d_rs, d_nr, d_s2, d_s4;
    logic z_rs, z_nr, z_s2, z_s4;

    shift_add_multiplier   #(.WIDTH(8)) u_sa (.a(a),.b(b),.a_signed(1'b0),.b_signed(1'b0),.clk(clk),.rst(rst),.start(start),.result(p_sa),.done(d_sa));
    booth_radix2           #(.WIDTH(8)) u_r2 (.a(a),.b(b),.a_signed(1'b0),.b_signed(1'b0),.clk(clk),.rst(rst),.start(start),.result(p_r2),.done(d_r2));
    booth_radix4           #(.WIDTH(8)) u_r4 (.a(a),.b(b),.a_signed(1'b0),.b_signed(1'b0),.clk(clk),.rst(rst),.start(start),.result(p_r4),.done(d_r4));
    restoring_divider      #(.WIDTH(8)) u_rs (.a(a),.b(b),.a_signed(1'b0),.b_signed(1'b0),.clk(clk),.rst(rst),.start(start),.quotient(q_rs),.remainder(r_rs),.div_by_zero(z_rs),.done(d_rs));
    non_restoring_divider  #(.WIDTH(8)) u_nr (.a(a),.b(b),.a_signed(1'b0),.b_signed(1'b0),.clk(clk),.rst(rst),.start(start),.quotient(q_nr),.remainder(r_nr),.div_by_zero(z_nr),.done(d_nr));
    srt_radix2_divider     #(.WIDTH(8)) u_s2 (.a(a),.b(b),.a_signed(1'b0),.b_signed(1'b0),.clk(clk),.rst(rst),.start(start),.quotient(q_s2),.remainder(r_s2),.div_by_zero(z_s2),.done(d_s2));
    srt_radix4_divider     #(.WIDTH(8)) u_s4 (.a(a),.b(b),.a_signed(1'b0),.b_signed(1'b0),.clk(clk),.rst(rst),.start(start),.quotient(q_s4),.remainder(r_s4),.div_by_zero(z_s4),.done(d_s4));

    initial begin
        #12 rst = 0;
        @(negedge clk) start = 1;
        for (int cyc = 0; cyc < 12; cyc++) begin
            @(posedge clk);
            #1;
            $display("CYC=%0d start=%0b | sa=%0b r2=%0b r4=%0b | rs=%0b nr=%0b s2=%0b s4=%0b",
                cyc, start, d_sa, d_r2, d_r4, d_rs, d_nr, d_s2, d_s4);
            if (cyc == 0) @(negedge clk) start = 0;
        end
        $finish;
    end
endmodule
