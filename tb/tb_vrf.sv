module tb_vrf;

    localparam int VLEN     = 128;
    localparam int NUM_REGS = 32;

    typedef logic [VLEN-1:0] reg_t;

    logic       clk = 1'b0;

    logic [4:0] vs1, vs2, vs3;
    reg_t       vs1_data, vs2_data, vs3_data, v0_data;

    logic       vd_write_enable;
    logic [4:0] vd;
    reg_t       vd_data;

    vrf #(.VLEN(VLEN)) dut (.*);

    always #5 clk = ~clk;


    // ============================================================
    // Reference model: what each register holds, and whether it has
    // ever been written (unwritten registers are X in the DUT, by design)
    // ============================================================

    reg_t model   [NUM_REGS];
    bit   written [NUM_REGS];

    int checks = 0;
    int errors = 0;


    function automatic reg_t random_reg();
        reg_t r;
        for (int i = 0; i < VLEN / 32; i++)
            r[i*32 +: 32] = $urandom;
        return r;
    endfunction

    // Register r holds byte r in every byte, plus its number in the top byte.
    function automatic reg_t pattern(int r);
        reg_t p;
        p = {(VLEN/8){8'(r)}};
        p[VLEN-8 +: 8] = 8'(8'hA0 + r);
        return p;
    endfunction


    task automatic compare(input string name, input reg_t got, input reg_t expected,
                           input string context_str);
        checks++;
        if (got !== expected) begin
            errors++;
            if (errors <= 10) begin
                $display("[FAIL] %s  (%s)", name, context_str);
                $display("       got      %h", got);
                $display("       expected %h", expected);
            end
        end
    endtask


    // ============================================================
    // One clock cycle: drive on the falling edge, let the rising edge
    // happen, check the registered outputs just after it.
    // ============================================================

    task automatic cycle(input bit we, input int wa, input reg_t wd,
                         input int ra1, input int ra2, input int ra3);
        reg_t exp1, exp2, exp3;
        bit   val1, val2, val3;
        string ctx;

        @(negedge clk);
        vd_write_enable = we;
        vd              = 5'(wa);
        vd_data         = wd;
        vs1             = 5'(ra1);
        vs2             = 5'(ra2);
        vs3             = 5'(ra3);

        // Expected read data: write-first.
        exp1 = (we && wa == ra1) ? wd : model[ra1];
        exp2 = (we && wa == ra2) ? wd : model[ra2];
        exp3 = (we && wa == ra3) ? wd : model[ra3];
        val1 = (we && wa == ra1) || written[ra1];
        val2 = (we && wa == ra2) || written[ra2];
        val3 = (we && wa == ra3) || written[ra3];

        @(posedge clk);
        if (we) begin
            model[wa]   = wd;
            written[wa] = 1'b1;
        end
        #1;

        ctx = $sformatf("we=%0d vd=%0d  vs1=%0d vs2=%0d vs3=%0d", we, wa, ra1, ra2, ra3);
        if (val1)       compare("vs1_data", vs1_data, exp1,     ctx);
        if (val2)       compare("vs2_data", vs2_data, exp2,     ctx);
        if (val3)       compare("vs3_data", vs3_data, exp3,     ctx);
        if (written[0]) compare("v0_data",  v0_data,  model[0], ctx);
    endtask

    task automatic idle_read(input int ra1, input int ra2, input int ra3);
        cycle(1'b0, 0, '0, ra1, ra2, ra3);
    endtask


    // ============================================================
    // Stimulus
    // ============================================================

    initial begin
        int   e0;
        reg_t a, b, old_v0;

        vd_write_enable = 1'b0;
        vd              = '0;
        vd_data         = '0;
        vs1             = '0;
        vs2             = '0;
        vs3             = '0;
        for (int r = 0; r < NUM_REGS; r++) written[r] = 1'b0;

        // --------------------------------------------------------
        $display("---- directed ----");

        // Fill every register, then read each one back on every port.
        for (int r = 0; r < NUM_REGS; r++)
            cycle(1'b1, r, pattern(r), 0, 0, 0);
        for (int r = 0; r < NUM_REGS; r++)
            idle_read(r, (r + 1) % NUM_REGS, (r + 2) % NUM_REGS);
        $display("fill + read back all 32 registers on all 3 ports");

        // All three ports on the same register.
        idle_read(13, 13, 13);
        $display("same register on all 3 ports");

        // Bypass: write v7 and read v7 on every port in the same cycle.
        a = random_reg();
        cycle(1'b1, 7, a, 7, 7, 7);
        idle_read(7, 7, 7);
        $display("write-first bypass on all 3 ports");

        // Bypass on one port only, the others read unrelated registers.
        cycle(1'b1, 9,  random_reg(), 9,  3, 4);
        cycle(1'b1, 10, random_reg(), 1, 10, 2);
        cycle(1'b1, 11, random_reg(), 5,  6, 11);
        $display("bypass on each port individually");

        // Enable low with a matching address must not write or bypass.
        cycle(1'b0, 7, random_reg(), 7, 7, 7);
        $display("write disabled, matching address -> old data");

        // Back-to-back writes to the same register.
        a = random_reg();
        b = random_reg();
        cycle(1'b1, 20, a, 20, 0, 0);
        cycle(1'b1, 20, b, 20, 20, 20);
        idle_read(20, 20, 20);
        $display("back-to-back writes, same register");

        // v0: unchanged before the edge, new value right after it.
        old_v0 = model[0];
        a      = random_reg();
        @(negedge clk);
        vd_write_enable = 1'b1;
        vd              = 5'd0;
        vd_data         = a;
        #1;
        compare("v0_data before write edge", v0_data, old_v0, "v0 write pending");
        @(posedge clk);
        model[0] = a;
        #1;
        compare("v0_data after write edge", v0_data, a, "v0 write done");
        @(negedge clk);
        vd_write_enable = 1'b0;
        idle_read(0, 0, 0);
        $display("v0_data timing");

        // v0 and a read port of v0 agree, and writing v31 leaves v0 alone.
        cycle(1'b1, 31, random_reg(), 0, 31, 30);
        $display("edge registers v0 / v31");

        e0 = errors;
        if (e0 != 0) $display("directed: %0d errors", e0);

        // --------------------------------------------------------
        $display("---- random: 20000 cycles ----");

        // Half the cycles write. A quarter of reads hit the register being
        // written, so the bypass is exercised constantly.
        for (int n = 0; n < 20000; n++) begin
            bit we;
            int wa, ra[3];
            we = $urandom_range(0, 1);
            wa = $urandom_range(0, NUM_REGS - 1);
            for (int p = 0; p < 3; p++)
                ra[p] = ($urandom_range(0, 3) == 0) ? wa : $urandom_range(0, NUM_REGS - 1);
            cycle(we, wa, random_reg(), ra[0], ra[1], ra[2]);
        end

        $display("============================================");
        if (errors == 0) $display("vrf PASS: %0d checks", checks);
        else             $display("vrf FAIL: %0d errors in %0d checks", errors, checks);
        $display("============================================");
        $finish;
    end

endmodule
