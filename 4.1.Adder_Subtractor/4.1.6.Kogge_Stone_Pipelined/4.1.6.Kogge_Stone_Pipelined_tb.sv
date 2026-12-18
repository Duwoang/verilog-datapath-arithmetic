`timescale 1ns/1ps

module tb_ksa_addsub_pipe;

    // ---------------------------------------------------------
    // Reference model (independent wide signed arithmetic)
    // Returns {result[W+1:0], cout, borrow, overflow}
    // ---------------------------------------------------------
    function automatic [36:0] ref_addsub32(
        input [31:0] ta, tb,
        input        tctrl, tas, tbs
    );
        reg signed [34:0] sa, sb, sexp;
        reg        [32:0] tmp;
        reg               ec, ebor, eovf;
        begin
            sa   = tas ? $signed({{3{ta[31]}}, ta}) : $signed({3'b000, ta});
            sb   = tbs ? $signed({{3{tb[31]}}, tb}) : $signed({3'b000, tb});
            sexp = tctrl ? (sa - sb) : (sa + sb);
            tmp  = {1'b0, ta} + {1'b0, tb};
            ec   = tctrl ? (ta >= tb) : tmp[32];
            ebor = tctrl && !tas && !tbs && (ta < tb);
            eovf = tas && tbs && (sexp[34:31] != {4{sexp[34]}});
            ref_addsub32 = {sexp[33:0], ec, ebor, eovf};
        end
    endfunction

    function automatic [14:0] ref_addsub10(
        input [9:0] ta, tb,
        input       tctrl, tas, tbs
    );
        integer va, vb, vr;
        reg [10:0] tmp;
        reg        ec, ebor, eovf;
        begin
            va   = (tas && ta[9]) ? ($signed({22'd0, ta}) - 1024) : $signed({22'd0, ta});
            vb   = (tbs && tb[9]) ? ($signed({22'd0, tb}) - 1024) : $signed({22'd0, tb});
            vr   = tctrl ? (va - vb) : (va + vb);
            tmp  = {1'b0, ta} + {1'b0, tb};
            ec   = tctrl ? (ta >= tb) : tmp[10];
            ebor = tctrl && !tas && !tbs && (ta < tb);
            eovf = tas && tbs && ((vr < -512) || (vr > 511));
            ref_addsub10 = {vr[11:0], ec, ebor, eovf};
        end
    endfunction

    function automatic [12:0] ref_addsub8(
        input [7:0] ta, tb,
        input       tctrl, tas, tbs
    );
        integer va, vb, vr;
        reg [8:0] tmp;
        reg       ec, ebor, eovf;
        begin
            va   = (tas && ta[7]) ? ($signed({24'd0, ta}) - 256) : $signed({24'd0, ta});
            vb   = (tbs && tb[7]) ? ($signed({24'd0, tb}) - 256) : $signed({24'd0, tb});
            vr   = tctrl ? (va - vb) : (va + vb);
            tmp  = {1'b0, ta} + {1'b0, tb};
            ec   = tctrl ? (ta >= tb) : tmp[8];
            ebor = tctrl && !tas && !tbs && (ta < tb);
            eovf = tas && tbs && ((vr < -128) || (vr > 127));
            ref_addsub8 = {vr[9:0], ec, ebor, eovf};
        end
    endfunction

    // ---------------------------------------------------------
    // Clock & Reset
    // ---------------------------------------------------------
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg rst;
    integer errors;
    integer cyc;

    // ---------------------------------------------------------
    // DUT W=8 (exhaustive streaming with bubbles)
    // ---------------------------------------------------------
    reg        vin8;
    reg  [7:0] a8, b8;
    reg        ctrl8, as8, bs8;
    wire [9:0] res8;
    wire       cout8, bor8, ovf8, vout8;

    ksa_addsub_pipe #(.WIDTH(8)) DUT8 (
        .clk(clk), .rst(rst), .valid_in(vin8),
        .a(a8), .b(b8), .ctrl(ctrl8), .a_signed(as8), .b_signed(bs8),
        .result(res8), .cout(cout8), .borrow(bor8), .overflow(ovf8),
        .valid_out(vout8)
    );

    // ---------------------------------------------------------
    // DUT W=10 (non-power-of-2 prefix tree, CUT=2)
    // ---------------------------------------------------------
    reg         vin10;
    reg  [9:0]  a10, b10;
    reg         ctrl10, as10, bs10;
    wire [11:0] res10;
    wire        cout10, bor10, ovf10, vout10;

    ksa_addsub_pipe #(.WIDTH(10)) DUT10 (
        .clk(clk), .rst(rst), .valid_in(vin10),
        .a(a10), .b(b10), .ctrl(ctrl10), .a_signed(as10), .b_signed(bs10),
        .result(res10), .cout(cout10), .borrow(bor10), .overflow(ovf10),
        .valid_out(vout10)
    );

    // ---------------------------------------------------------
    // DUT W=32 (default CUT=3 and CUT=2)
    // ---------------------------------------------------------
    reg         vin32;
    reg  [31:0] a32, b32;
    reg         ctrl32, as32, bs32;
    wire [33:0] res32, res32_c2;
    wire        cout32, bor32, ovf32, vout32;
    wire        cout32_c2, bor32_c2, ovf32_c2, vout32_c2;

    ksa_addsub_pipe #(.WIDTH(32), .CUT(3)) DUT32 (
        .clk(clk), .rst(rst), .valid_in(vin32),
        .a(a32), .b(b32), .ctrl(ctrl32), .a_signed(as32), .b_signed(bs32),
        .result(res32), .cout(cout32), .borrow(bor32), .overflow(ovf32),
        .valid_out(vout32)
    );

    ksa_addsub_pipe #(.WIDTH(32), .CUT(2)) DUT32_C2 (
        .clk(clk), .rst(rst), .valid_in(vin32),
        .a(a32), .b(b32), .ctrl(ctrl32), .a_signed(as32), .b_signed(bs32),
        .result(res32_c2), .cout(cout32_c2), .borrow(bor32_c2), .overflow(ovf32_c2),
        .valid_out(vout32_c2)
    );

    // ---------------------------------------------------------
    // Streaming scoreboard FIFOs (ring buffer, portable across Verilator/Icarus)
    // ---------------------------------------------------------
    reg         sb_en;
    reg  [12:0] q8_exp  [0:7];
    integer     q8_cyc  [0:7];
    integer     q8_hd, q8_tl, q8_cnt;

    reg  [14:0] q10_exp [0:7];
    integer     q10_cyc [0:7];
    integer     q10_hd, q10_tl, q10_cnt;

    reg  [36:0] q32_exp [0:7];
    integer     q32_cyc [0:7];
    integer     q32_hd, q32_tl, q32_cnt;

    integer lat_checked8, lat_checked10, lat_checked32;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cyc    <= 0;
            q8_hd  <= 0; q8_tl  <= 0; q8_cnt  <= 0;
            q10_hd <= 0; q10_tl <= 0; q10_cnt <= 0;
            q32_hd <= 0; q32_tl <= 0; q32_cnt <= 0;
        end else begin
            cyc <= cyc + 1;
            if (sb_en) begin
                // --- W=8 check ---
                if (vout8) begin
                    if (q8_cnt == 0) begin
                        if (errors < 10) $display("FAIL W=8: unexpected valid_out at cyc=%0d", cyc);
                        errors <= errors + 1;
                    end else begin
                        if ((cyc - q8_cyc[q8_hd] + 1) !== 2) begin
                            if (errors < 10) $display("FAIL W=8 latency: push=%0d pop=%0d", q8_cyc[q8_hd], cyc);
                            errors <= errors + 1;
                        end
                        if ({res8, cout8, bor8, ovf8} !== q8_exp[q8_hd]) begin
                            if (errors < 10) $display("FAIL W=8 data at cyc=%0d: got=%h exp=%h",
                                cyc, {res8, cout8, bor8, ovf8}, q8_exp[q8_hd]);
                            errors <= errors + 1;
                        end
                        lat_checked8 <= lat_checked8 + 1;
                    end
                end
                if (vin8) begin
                    q8_exp[q8_tl] <= ref_addsub8(a8, b8, ctrl8, as8, bs8);
                    q8_cyc[q8_tl] <= cyc;
                    q8_tl <= (q8_tl + 1) & 7;
                end
                if (vout8 && (q8_cnt > 0)) q8_hd <= (q8_hd + 1) & 7;
                q8_cnt <= q8_cnt + (vin8 ? 1 : 0) - ((vout8 && q8_cnt > 0) ? 1 : 0);

                // --- W=10 check ---
                if (vout10) begin
                    if (q10_cnt == 0) begin
                        if (errors < 10) $display("FAIL W=10: unexpected valid_out at cyc=%0d", cyc);
                        errors <= errors + 1;
                    end else begin
                        if ((cyc - q10_cyc[q10_hd] + 1) !== 2) begin
                            if (errors < 10) $display("FAIL W=10 latency: push=%0d pop=%0d", q10_cyc[q10_hd], cyc);
                            errors <= errors + 1;
                        end
                        if ({res10, cout10, bor10, ovf10} !== q10_exp[q10_hd]) begin
                            if (errors < 10) $display("FAIL W=10 data at cyc=%0d: got=%h exp=%h",
                                cyc, {res10, cout10, bor10, ovf10}, q10_exp[q10_hd]);
                            errors <= errors + 1;
                        end
                        lat_checked10 <= lat_checked10 + 1;
                    end
                end
                if (vin10) begin
                    q10_exp[q10_tl] <= ref_addsub10(a10, b10, ctrl10, as10, bs10);
                    q10_cyc[q10_tl] <= cyc;
                    q10_tl <= (q10_tl + 1) & 7;
                end
                if (vout10 && (q10_cnt > 0)) q10_hd <= (q10_hd + 1) & 7;
                q10_cnt <= q10_cnt + (vin10 ? 1 : 0) - ((vout10 && q10_cnt > 0) ? 1 : 0);

                // --- W=32 check (both CUT=3 and CUT=2) ---
                if (vout32 || vout32_c2) begin
                    if (vout32 !== vout32_c2) begin
                        if (errors < 10) $display("FAIL W=32 valid_out mismatch CUT=3 vs CUT=2");
                        errors <= errors + 1;
                    end
                    if (q32_cnt == 0) begin
                        if (errors < 10) $display("FAIL W=32: unexpected valid_out at cyc=%0d", cyc);
                        errors <= errors + 1;
                    end else begin
                        if ((cyc - q32_cyc[q32_hd] + 1) !== 2) begin
                            if (errors < 10) $display("FAIL W=32 latency: push=%0d pop=%0d", q32_cyc[q32_hd], cyc);
                            errors <= errors + 1;
                        end
                        if ({res32, cout32, bor32, ovf32} !== q32_exp[q32_hd]) begin
                            if (errors < 10) $display("FAIL W=32 CUT=3 at cyc=%0d: got=%h exp=%h",
                                cyc, {res32, cout32, bor32, ovf32}, q32_exp[q32_hd]);
                            errors <= errors + 1;
                        end
                        if ({res32_c2, cout32_c2, bor32_c2, ovf32_c2} !== q32_exp[q32_hd]) begin
                            if (errors < 10) $display("FAIL W=32 CUT=2 at cyc=%0d: got=%h exp=%h",
                                cyc, {res32_c2, cout32_c2, bor32_c2, ovf32_c2}, q32_exp[q32_hd]);
                            errors <= errors + 1;
                        end
                        lat_checked32 <= lat_checked32 + 1;
                    end
                end
                if (vin32) begin
                    q32_exp[q32_tl] <= ref_addsub32(a32, b32, ctrl32, as32, bs32);
                    q32_cyc[q32_tl] <= cyc;
                    q32_tl <= (q32_tl + 1) & 7;
                end
                if (vout32 && (q32_cnt > 0)) q32_hd <= (q32_hd + 1) & 7;
                q32_cnt <= q32_cnt + (vin32 ? 1 : 0) - ((vout32 && q32_cnt > 0) ? 1 : 0);
            end
        end
    end

    // ---------------------------------------------------------
    // Main test sequence
    // ---------------------------------------------------------
    integer m, ia, ib, idx, seed;

    initial begin
        errors = 0;
        sb_en  = 1'b0;
        lat_checked8  = 0;
        lat_checked10 = 0;
        lat_checked32 = 0;

        vin8  = 1'b0; a8  = 0; b8  = 0; ctrl8  = 0; as8  = 0; bs8  = 0;
        vin10 = 1'b0; a10 = 0; b10 = 0; ctrl10 = 0; as10 = 0; bs10 = 0;
        vin32 = 1'b0; a32 = 0; b32 = 0; ctrl32 = 0; as32 = 0; bs32 = 0;

        rst = 1'b1;
        repeat (3) @(negedge clk);
        if (vout8 !== 1'b0 || vout10 !== 1'b0 || vout32 !== 1'b0 || vout32_c2 !== 1'b0) begin
            $display("FAIL: valid_out not 0 under reset");
            errors = errors + 1;
        end
        rst   = 1'b0;
        sb_en = 1'b1;

        // -----------------------------------------------------
        // 1. W=8 Exhaustive streaming (524,288 vectors + ~1/8 bubbles)
        // -----------------------------------------------------
        idx = 0;
        for (m = 0; m < 8; m = m + 1) begin
            for (ia = 0; ia < 256; ia = ia + 1) begin
                for (ib = 0; ib < 256; ib = ib + 1) begin
                    while ((idx & 7) == 5) begin
                        @(negedge clk);
                        vin8 = 1'b0;
                        idx  = idx + 1;
                    end
                    @(negedge clk);
                    vin8  = 1'b1;
                    a8    = ia[7:0];
                    b8    = ib[7:0];
                    ctrl8 = m[2];
                    as8   = m[1];
                    bs8   = m[0];
                    idx   = idx + 1;
                end
            end
        end
        @(negedge clk); vin8 = 1'b0;
        repeat (3) @(negedge clk);
        if (q8_cnt !== 0 || lat_checked8 !== 524288) begin
            $display("FAIL W=8 drain: q8_cnt=%0d lat_checked8=%0d", q8_cnt, lat_checked8);
            errors = errors + 1;
        end

        // -----------------------------------------------------
        // 2. W=10 Non-power-of-2 (directed corners + 65,536 pseudo-random with bubbles)
        // -----------------------------------------------------
        seed = 32'h13572468;
        for (idx = 0; idx < 65536; idx = idx + 1) begin
            @(negedge clk);
            if ((idx & 7) == 3) begin
                vin10 = 1'b0;
            end else begin
                reg [31:0] r10a, r10b;
                r10a   = $random(seed);
                r10b   = $random(seed);
                vin10  = 1'b1;
                a10    = r10a[9:0];
                b10    = r10b[9:0];
                ctrl10 = idx[0];
                as10   = idx[1];
                bs10   = idx[2];
            end
        end
        @(negedge clk); vin10 = 1'b0;
        repeat (3) @(negedge clk);
        if (q10_cnt !== 0) begin
            $display("FAIL W=10 drain: q10_cnt=%0d", q10_cnt);
            errors = errors + 1;
        end

        // -----------------------------------------------------
        // 3. W=32 Directed corners + 20,000 streaming random vectors (CUT=3 and CUT=2)
        // -----------------------------------------------------
        begin : W32_TESTS
            reg [31:0] da [0:11];
            reg [31:0] db [0:11];
            reg [2:0]  dm [0:11];
            integer k;
            da[0]  = 32'd5;         db[0]  = 32'd3;         dm[0]  = 3'b000;
            da[1]  = 32'hFFFFFFFF;  db[1]  = 32'd1;         dm[1]  = 3'b000;
            da[2]  = 32'd10;        db[2]  = 32'd3;         dm[2]  = 3'b100;
            da[3]  = 32'd3;         db[3]  = 32'd7;         dm[3]  = 3'b100;
            da[4]  = 32'd5;         db[4]  = 32'd3;         dm[4]  = 3'b011;
            da[5]  = 32'h7FFFFFFF;  db[5]  = 32'd1;         dm[5]  = 3'b011;
            da[6]  = 32'd5;         db[6]  = 32'd3;         dm[6]  = 3'b111;
            da[7]  = 32'h80000000;  db[7]  = 32'd1;         dm[7]  = 3'b111;
            da[8]  = 32'd5;         db[8]  = 32'd3;         dm[8]  = 3'b010;
            da[9]  = 32'd5;         db[9]  = 32'd3;         dm[9]  = 3'b001;
            da[10] = 32'd5;         db[10] = 32'd3;         dm[10] = 3'b110;
            da[11] = 32'd5;         db[11] = 32'd3;         dm[11] = 3'b101;
            for (k = 0; k < 12; k = k + 1) begin
                @(negedge clk);
                vin32  = 1'b1;
                a32    = da[k];
                b32    = db[k];
                ctrl32 = dm[k][2];
                as32   = dm[k][1];
                bs32   = dm[k][0];
            end
            for (k = 0; k < 20000; k = k + 1) begin
                @(negedge clk);
                if ((k & 7) == 6) begin
                    vin32 = 1'b0;
                end else begin
                    vin32  = 1'b1;
                    a32    = $random(seed);
                    b32    = $random(seed);
                    ctrl32 = k[0];
                    as32   = k[1];
                    bs32   = k[2];
                end
            end
        end
        @(negedge clk); vin32 = 1'b0;
        repeat (3) @(negedge clk);
        if (q32_cnt !== 0) begin
            $display("FAIL W=32 drain: q32_cnt=%0d", q32_cnt);
            errors = errors + 1;
        end

        // -----------------------------------------------------
        // 4. Mid-flight async reset clears valid_out, then recovers cleanly
        // -----------------------------------------------------
        @(negedge clk);
        vin32 = 1'b1; a32 = 32'h12345678; b32 = 32'h87654321; ctrl32 = 1'b0; as32 = 1'b0; bs32 = 1'b0;
        @(posedge clk);
        #1;
        if (vout32 !== 1'b1) begin
            $display("FAIL mid-flight: expected valid_out==1 before reset");
            errors = errors + 1;
        end
        sb_en = 1'b0;
        rst   = 1'b1;
        #1;
        if (vout8 !== 1'b0 || vout10 !== 1'b0 || vout32 !== 1'b0 || vout32_c2 !== 1'b0) begin
            $display("FAIL async reset: valid_out did not drop immediately");
            errors = errors + 1;
        end
        @(negedge clk);
        vin32 = 1'b0;
        rst   = 1'b0;
        sb_en = 1'b1;
        @(negedge clk);
        vin32 = 1'b1; a32 = 32'h0000002A; b32 = 32'h00000011; ctrl32 = 1'b1; as32 = 1'b1; bs32 = 1'b1;
        @(negedge clk);
        vin32 = 1'b0;
        repeat (3) @(negedge clk);
        if (q32_cnt !== 0) begin
            $display("FAIL post-reset recovery: q32_cnt=%0d", q32_cnt);
            errors = errors + 1;
        end

        if (errors == 0) begin
            $display("EXH_W8: 524288 vectors (streaming + bubbles), latency=2 edges, 0 mismatches");
            $display("W10_RAND: %0d vectors, 0 mismatches", lat_checked10);
            $display("W32_STREAM: %0d vectors (CUT=3 & CUT=2), 0 mismatches", lat_checked32);
            $display("ALL TESTS PASSED");
        end else begin
            $fatal(1, "FAILED: %0d ERRORS", errors);
        end

        $finish;
    end

endmodule
