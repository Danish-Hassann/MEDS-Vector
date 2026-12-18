module tb_vector_decoder;

    import vector_decode_pkg::*;

    localparam int W = $bits(vdecode_t);

    logic [31:0] instruction;
    vdecode_t    got_zve32x;
    vdecode_t    got_zve32f;
    vdecode_t    got_v;

    vector_decoder #(.ELEN(32), .FP_ENABLE(1'b0)) u_zve32x (.instruction(instruction), .decoded(got_zve32x));
    vector_decoder #(.ELEN(32), .FP_ENABLE(1'b1)) u_zve32f (.instruction(instruction), .decoded(got_zve32f));
    vector_decoder #(.ELEN(64), .FP_ENABLE(1'b1)) u_v      (.instruction(instruction), .decoded(got_v));

    int checks = 0;
    int errors = 0;
    int vectors = 0;
    int legal_zve32x = 0;
    bit seen_op [256];


    // ============================================================
    // Field-by-field diff
    // ============================================================

    task automatic show_diff(input vdecode_t got, input vdecode_t exp);
        if (got.is_vector         !== exp.is_vector        ) $display("      %-18s got %0h, expected %0h", "is_vector", got.is_vector, exp.is_vector);
        if (got.illegal           !== exp.illegal          ) $display("      %-18s got %0h, expected %0h", "illegal", got.illegal, exp.illegal);
        if (got.reserved_encoding !== exp.reserved_encoding) $display("      %-18s got %0h, expected %0h", "reserved_encoding", got.reserved_encoding, exp.reserved_encoding);
        if (got.reserved_operands !== exp.reserved_operands) $display("      %-18s got %0h, expected %0h", "reserved_operands", got.reserved_operands, exp.reserved_operands);
        if (got.unsupported       !== exp.unsupported      ) $display("      %-18s got %0h, expected %0h", "unsupported", got.unsupported, exp.unsupported);
        if (got.op                !== exp.op               ) $display("      %-18s got %0h, expected %0h", "op", got.op, exp.op);
        if (got.form              !== exp.form             ) $display("      %-18s got %0h, expected %0h", "form", got.form, exp.form);
        if (got.unit              !== exp.unit             ) $display("      %-18s got %0h, expected %0h", "unit", got.unit, exp.unit);
        if (got.is_arithmetic     !== exp.is_arithmetic    ) $display("      %-18s got %0h, expected %0h", "is_arithmetic", got.is_arithmetic, exp.is_arithmetic);
        if (got.is_logic          !== exp.is_logic         ) $display("      %-18s got %0h, expected %0h", "is_logic", got.is_logic, exp.is_logic);
        if (got.is_shift          !== exp.is_shift         ) $display("      %-18s got %0h, expected %0h", "is_shift", got.is_shift, exp.is_shift);
        if (got.is_compare        !== exp.is_compare       ) $display("      %-18s got %0h, expected %0h", "is_compare", got.is_compare, exp.is_compare);
        if (got.is_minmax         !== exp.is_minmax        ) $display("      %-18s got %0h, expected %0h", "is_minmax", got.is_minmax, exp.is_minmax);
        if (got.is_mul            !== exp.is_mul           ) $display("      %-18s got %0h, expected %0h", "is_mul", got.is_mul, exp.is_mul);
        if (got.is_div            !== exp.is_div           ) $display("      %-18s got %0h, expected %0h", "is_div", got.is_div, exp.is_div);
        if (got.is_fp             !== exp.is_fp            ) $display("      %-18s got %0h, expected %0h", "is_fp", got.is_fp, exp.is_fp);
        if (got.is_reduction      !== exp.is_reduction     ) $display("      %-18s got %0h, expected %0h", "is_reduction", got.is_reduction, exp.is_reduction);
        if (got.is_permutation    !== exp.is_permutation   ) $display("      %-18s got %0h, expected %0h", "is_permutation", got.is_permutation, exp.is_permutation);
        if (got.is_mask           !== exp.is_mask          ) $display("      %-18s got %0h, expected %0h", "is_mask", got.is_mask, exp.is_mask);
        if (got.is_move           !== exp.is_move          ) $display("      %-18s got %0h, expected %0h", "is_move", got.is_move, exp.is_move);
        if (got.is_fixed_point    !== exp.is_fixed_point   ) $display("      %-18s got %0h, expected %0h", "is_fixed_point", got.is_fixed_point, exp.is_fixed_point);
        if (got.is_widening       !== exp.is_widening      ) $display("      %-18s got %0h, expected %0h", "is_widening", got.is_widening, exp.is_widening);
        if (got.is_narrowing      !== exp.is_narrowing     ) $display("      %-18s got %0h, expected %0h", "is_narrowing", got.is_narrowing, exp.is_narrowing);
        if (got.is_load           !== exp.is_load          ) $display("      %-18s got %0h, expected %0h", "is_load", got.is_load, exp.is_load);
        if (got.is_store          !== exp.is_store         ) $display("      %-18s got %0h, expected %0h", "is_store", got.is_store, exp.is_store);
        if (got.is_config         !== exp.is_config        ) $display("      %-18s got %0h, expected %0h", "is_config", got.is_config, exp.is_config);
        if (got.is_csr            !== exp.is_csr           ) $display("      %-18s got %0h, expected %0h", "is_csr", got.is_csr, exp.is_csr);
        if (got.vd                !== exp.vd               ) $display("      %-18s got %0h, expected %0h", "vd", got.vd, exp.vd);
        if (got.vs1               !== exp.vs1              ) $display("      %-18s got %0h, expected %0h", "vs1", got.vs1, exp.vs1);
        if (got.vs2               !== exp.vs2              ) $display("      %-18s got %0h, expected %0h", "vs2", got.vs2, exp.vs2);
        if (got.vs3               !== exp.vs3              ) $display("      %-18s got %0h, expected %0h", "vs3", got.vs3, exp.vs3);
        if (got.rd                !== exp.rd               ) $display("      %-18s got %0h, expected %0h", "rd", got.rd, exp.rd);
        if (got.rs1               !== exp.rs1              ) $display("      %-18s got %0h, expected %0h", "rs1", got.rs1, exp.rs1);
        if (got.rs2               !== exp.rs2              ) $display("      %-18s got %0h, expected %0h", "rs2", got.rs2, exp.rs2);
        if (got.vm                !== exp.vm               ) $display("      %-18s got %0h, expected %0h", "vm", got.vm, exp.vm);
        if (got.scalar_src        !== exp.scalar_src       ) $display("      %-18s got %0h, expected %0h", "scalar_src", got.scalar_src, exp.scalar_src);
        if (got.imm               !== exp.imm              ) $display("      %-18s got %0h, expected %0h", "imm", got.imm, exp.imm);
        if (got.vs1_read          !== exp.vs1_read         ) $display("      %-18s got %0h, expected %0h", "vs1_read", got.vs1_read, exp.vs1_read);
        if (got.vs2_read          !== exp.vs2_read         ) $display("      %-18s got %0h, expected %0h", "vs2_read", got.vs2_read, exp.vs2_read);
        if (got.vs3_read          !== exp.vs3_read         ) $display("      %-18s got %0h, expected %0h", "vs3_read", got.vs3_read, exp.vs3_read);
        if (got.v0_read           !== exp.v0_read          ) $display("      %-18s got %0h, expected %0h", "v0_read", got.v0_read, exp.v0_read);
        if (got.rs1_read          !== exp.rs1_read         ) $display("      %-18s got %0h, expected %0h", "rs1_read", got.rs1_read, exp.rs1_read);
        if (got.rs2_read          !== exp.rs2_read         ) $display("      %-18s got %0h, expected %0h", "rs2_read", got.rs2_read, exp.rs2_read);
        if (got.vd_write          !== exp.vd_write         ) $display("      %-18s got %0h, expected %0h", "vd_write", got.vd_write, exp.vd_write);
        if (got.rd_write          !== exp.rd_write         ) $display("      %-18s got %0h, expected %0h", "rd_write", got.rd_write, exp.rd_write);
        if (got.fd_write          !== exp.fd_write         ) $display("      %-18s got %0h, expected %0h", "fd_write", got.fd_write, exp.fd_write);
        if (got.vd_width          !== exp.vd_width         ) $display("      %-18s got %0h, expected %0h", "vd_width", got.vd_width, exp.vd_width);
        if (got.vs1_width         !== exp.vs1_width        ) $display("      %-18s got %0h, expected %0h", "vs1_width", got.vs1_width, exp.vs1_width);
        if (got.vs2_width         !== exp.vs2_width        ) $display("      %-18s got %0h, expected %0h", "vs2_width", got.vs2_width, exp.vs2_width);
        if (got.vs3_width         !== exp.vs3_width        ) $display("      %-18s got %0h, expected %0h", "vs3_width", got.vs3_width, exp.vs3_width);
        if (got.vs2_signed        !== exp.vs2_signed       ) $display("      %-18s got %0h, expected %0h", "vs2_signed", got.vs2_signed, exp.vs2_signed);
        if (got.vs1_signed        !== exp.vs1_signed       ) $display("      %-18s got %0h, expected %0h", "vs1_signed", got.vs1_signed, exp.vs1_signed);
        if (got.uses_vxrm         !== exp.uses_vxrm        ) $display("      %-18s got %0h, expected %0h", "uses_vxrm", got.uses_vxrm, exp.uses_vxrm);
        if (got.writes_vxsat      !== exp.writes_vxsat     ) $display("      %-18s got %0h, expected %0h", "writes_vxsat", got.writes_vxsat, exp.writes_vxsat);
        if (got.needs_vstart_zero !== exp.needs_vstart_zero) $display("      %-18s got %0h, expected %0h", "needs_vstart_zero", got.needs_vstart_zero, exp.needs_vstart_zero);
        if (got.nr                !== exp.nr               ) $display("      %-18s got %0h, expected %0h", "nr", got.nr, exp.nr);
        if (got.mem_mode          !== exp.mem_mode         ) $display("      %-18s got %0h, expected %0h", "mem_mode", got.mem_mode, exp.mem_mode);
        if (got.mem_umop          !== exp.mem_umop         ) $display("      %-18s got %0h, expected %0h", "mem_umop", got.mem_umop, exp.mem_umop);
        if (got.mem_eew           !== exp.mem_eew          ) $display("      %-18s got %0h, expected %0h", "mem_eew", got.mem_eew, exp.mem_eew);
        if (got.nf                !== exp.nf               ) $display("      %-18s got %0h, expected %0h", "nf", got.nf, exp.nf);
        if (got.vtypei            !== exp.vtypei           ) $display("      %-18s got %0h, expected %0h", "vtypei", got.vtypei, exp.vtypei);
        if (got.csr_addr          !== exp.csr_addr         ) $display("      %-18s got %0h, expected %0h", "csr_addr", got.csr_addr, exp.csr_addr);
        if (got.csr_read          !== exp.csr_read         ) $display("      %-18s got %0h, expected %0h", "csr_read", got.csr_read, exp.csr_read);
        if (got.csr_write         !== exp.csr_write        ) $display("      %-18s got %0h, expected %0h", "csr_write", got.csr_write, exp.csr_write);
    endtask

    task automatic check(input string config_name, input vdecode_t got, input logic [W-1:0] exp_bits);
        vdecode_t exp;
        exp = vdecode_t'(exp_bits);
        checks++;
        if (got !== exp) begin
            errors++;
            if (errors <= 20) begin
                $display("FAIL [%s] instruction %08h: got %s%s, expected %s%s",
                         config_name, instruction,
                         vop_name(got.op), vform_name(got.form),
                         vop_name(exp.op), vform_name(exp.form));
                show_diff(got, exp);
            end
        end
    endtask


    // ============================================================
    // Main
    // ============================================================

    initial begin
        string          path;
        string          line;
        int             fd;
        int             width_in_file;
        int             n;
        logic [31:0]    instr_in;
        logic [W-1:0]   exp_zve32x;
        logic [W-1:0]   exp_zve32f;
        logic [W-1:0]   exp_v;

        if (!$value$plusargs("VECTORS=%s", path))
            path = "decoder_vectors.txt";

        fd = $fopen(path, "r");
        if (fd == 0) begin
            $display("ERROR: can't open %s (run gen_vectors.py, or pass +VECTORS=...)", path);
            $finish;
        end

        // first line: "# vdecode_t <bits>", so a stale vector file is caught
        void'($fgets(line, fd));
        n = $sscanf(line, "# vdecode_t %d", width_in_file);
        if (n != 1 || width_in_file != W) begin
            $display("ERROR: %s was made for a %0d-bit vdecode_t, this one is %0d bits. Re-run gen_vectors.py.",
                     path, width_in_file, W);
            $finish;
        end

        while (!$feof(fd)) begin
            line = "";
            void'($fgets(line, fd));
            if (line.len() == 0 || line.substr(0, 0) == "#")
                continue;
            n = $sscanf(line, "%h %h %h %h", instr_in, exp_zve32x, exp_zve32f, exp_v);
            if (n != 4)
                continue;

            instruction = instr_in;
            #1;
            vectors++;
            check("Zve32x", got_zve32x, exp_zve32x);
            check("Zve32f", got_zve32f, exp_zve32f);
            check("V",      got_v,      exp_v);

            if (got_v.is_vector && !got_v.illegal)
                seen_op[got_v.op] = 1'b1;
            if (got_zve32x.is_vector && !got_zve32x.illegal)
                legal_zve32x++;
        end
        $fclose(fd);

        begin
            int ops_seen;
            ops_seen = 0;
            foreach (seen_op[i]) if (seen_op[i]) ops_seen++;
            $display("");
            $display("tb_vector_decoder: %0d vectors, %0d checks, %0d errors", vectors, checks, errors);
            $display("  distinct ops decoded legally (V config): %0d of %0d", ops_seen, NUM_VOPS - 1);
            $display("  legal for Zve32x: %0d vectors", legal_zve32x);
            if (errors == 0) $display("PASS");
            else             $display("FAIL");
        end
        $finish;
    end

endmodule
