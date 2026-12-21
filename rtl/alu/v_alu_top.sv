// valid comes from the queue, ready from the ROB. For reductions, hold
// the final chunk until queue_ready and write vd[0] at offset zero.
module v_alu_top
    import v_alu_pkg::*;
#(
    parameter int ELEN = v_cfg_pkg::ELEN
) (
    input  logic                clk, rst_n,
    input  logic                valid, ready, last,
    input  logic                vl_zero, // VL == 0, distinct from all lanes masked
    input  logic [ELEN-1:0]     wmask, // local ctrl.wmask before ROB alignment
    input  logic [ELEN-1:0]     vs1, vs2,
    input  logic [ELEN/8-1:0]   vmask,
    input  logic [1:0]          sew,
    input  logic [OPTYPE_W-1:0] optype,
    output logic                queue_ready, result_valid,
    output logic [ELEN-1:0]     result_wmask,
    output logic [ELEN-1:0]     vd  // result data, not a register address
);
    // The arithmetic packing and operand queue both use 32-bit chunks.
    initial if (ELEN != 32) $fatal(1, "v_alu_top requires ELEN=32");

    logic [ELEN-1:0] arithmetic, comparison, bitwise_result, shifted, narrowed;

    logic scan, found_previous;
    logic [7:0] index_base, next_base;
    logic [31:0] index_result;
    logic [ELEN-1:0] active_src;
    assign active_src = vs2 & wmask;

    alu_controller u_controller (
        .clk, .rst_n, .valid, .ready, .last, .sew, .optype,
        .chunk_found(|active_src), .scan, .found_previous, .index_base, .next_base
    );

    vectorIndex u_index (
        .src_bits(vs2[3:0]), .wmask, .sew, .is_vid(optype == OP_VID),
        .base(index_base), .next_base, .result(index_result)
    );

    // One shared arithmetic, compare and logical datapath.
    logic reduce, red_ready, red_valid;
    logic [31:0] red_vs1, red_vs2, red_result, red_wmask;
    logic [31:0] operand1, operand2, alu_result;
    logic [1:0] red_sew, alu_sew;
    logic [OPTYPE_W-1:0] red_op, alu_op;

    assign reduce = is_reduction(optype);
    vectorReduction u_reduction (
        .clk, .rst_n, .valid(valid && reduce), .ready, .last, .vl_zero,
        .optype, .sew, .vs1, .vs2, .wmask, .alu_result,
        .alu_op(red_op), .alu_sew(red_sew), .alu_vs1(red_vs1), .alu_vs2(red_vs2),
        .queue_ready(red_ready), .result_valid(red_valid),
        .result(red_result), .result_wmask(red_wmask)
    );

    assign operand1 = reduce ? red_vs1 : vs1;
    assign operand2 = reduce ? red_vs2 : vs2;
    assign alu_op   = reduce ? red_op  : optype;
    assign alu_sew  = reduce ? red_sew : sew;

    // Scan subtraction spans all 32 bits, regardless of the original SEW.
    v_alu #(.WIDTH(ELEN)) u_arithmetic (
        .vs1(scan ? 32'd1 : operand1), .vs2(scan ? active_src : operand2),
        .vmask, .Sew(scan ? SEW_32 : alu_sew),
        .optype(scan ? OP_VSUB_VV : alu_op), .vd(arithmetic)
    );

    vectorCompareMinMax #(.ELEN(ELEN)) u_compare (
        .a(operand2), .b(operand1), .sew(alu_sew),
        .is_minmax(alu_op >= OP_VMINU && alu_op <= OP_VMAX),
        .cmp_op(alu_op[2:0]), .minmax_op(alu_op[1:0]), .result(comparison)
    );

    vectorLogical #(.ELEN(ELEN)) u_logical (
        .vs1(operand1), .vs2(operand2), .logic_op(alu_op[2:0]), .result(bitwise_result)
    );

    vectorShift #(.ELEN(ELEN)) u_shift (
        .vs1, .vs2, .sew, .shift_op(optype[1:0]), .result(shifted)
    );

    vectorNarrowShift #(.ELEN(ELEN)) u_narrow (
        .vs1_element_integer(vs1), .vs2_element_integer(vs2), .sew,
        .is_arithmetic(optype == OP_VNSRA), .result_element_integer(narrowed)
    );

    // Dispatch checks instruction legality. Reserved codes produce zero.
    always_comb begin
        alu_result = '0;
        if (alu_sew != 2'd3) begin
            case (alu_op)
                OP_VMSEQ, OP_VMSNE, OP_VMSLTU, OP_VMSLT,
                OP_VMSLEU, OP_VMSLE, OP_VMSGTU, OP_VMSGT,
                OP_VMINU, OP_VMIN, OP_VMAXU, OP_VMAX: alu_result = comparison;
                OP_VAND, OP_VXOR, OP_VOR: alu_result = bitwise_result;
                OP_VSLL, OP_VSRL, OP_VSRA: alu_result = shifted;
                OP_VNSRL, OP_VNSRA: alu_result = narrowed;
                OP_VIOTA, OP_VID: alu_result = index_result;
                // arithmetic is active_src - 1. Later chunks stay zero.
                OP_VMSBF: if (!found_previous) alu_result = wmask & arithmetic & ~active_src;
                OP_VMSIF: if (!found_previous) alu_result = wmask & (arithmetic ^ active_src);
                OP_VMSOF: if (!found_previous) alu_result = active_src & ~arithmetic;
                default: begin
                    if (is_mask_logical(alu_op)) alu_result = bitwise_result;
                    else if (alu_op <= OP_VSUB_VX) alu_result = arithmetic;
                end
            endcase
        end
    end

    assign queue_ready  = reduce ? red_ready  : ready;
    assign result_valid = reduce ? red_valid  : valid;
    assign result_wmask = reduce ? red_wmask  : wmask;
    assign vd           = reduce ? red_result : alu_result;
endmodule
