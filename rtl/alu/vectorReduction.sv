// One packed accumulator. The queue holds the last chunk until its scalar
// result transfers to the ROB, keeping the opcode and destination stable.
module vectorReduction
    import v_alu_pkg::*;
(
    input  logic clk, rst_n, valid, ready, last, vl_zero,
    input  logic [OPTYPE_W-1:0] optype,
    input  logic [1:0] sew,
    input  logic [31:0] vs1, vs2, wmask,
    input  logic [31:0] alu_result,
    output logic [OPTYPE_W-1:0] alu_op,
    output logic [1:0] alu_sew,
    output logic [31:0] alu_vs1, alu_vs2,
    output logic queue_ready, result_valid,
    output logic [31:0] result, result_wmask
);
    typedef enum logic [1:0] {ACCUMULATE, FOLD_16, FOLD_8} phase_t;
    phase_t phase;
    logic started, widening, legal, final_step;
    logic [1:0] width; // SEW encoding of the accumulator
    logic [31:0] seed, acc, partial, updated, scalar_mask;

    assign widening = optype == OP_VWREDSUMU || optype == OP_VWREDSUM;
    assign legal = sew <= SEW_32 && !(widening && sew == SEW_32);
    assign width = widening ? sew + 2'd1 : sew;

    // Seed lane zero exactly once. Repeating the seed is harmless for
    // min/max and AND, and gives inactive lanes a valid initial value.
    always_comb begin
        case (width)
            SEW_8:   scalar_mask = 32'h0000_00ff;
            SEW_16:  scalar_mask = 32'h0000_ffff;
            default: scalar_mask = 32'hffff_ffff;
        endcase
        seed = vs1 & scalar_mask;
        if (optype == OP_VREDAND || (optype >= OP_VREDMINU && optype <= OP_VREDMAX)) begin
            case (width)
                SEW_8:  seed = {4{vs1[7:0]}};
                SEW_16: seed = {2{vs1[15:0]}};
                default: seed = vs1;
            endcase
        end
    end

    // Feed the existing ALU. Its widening WV adder takes the wide
    // accumulator on vs2 and packed narrow source elements on vs1.
    assign partial = started ? acc : seed;
    assign alu_vs2 = partial;
    assign alu_sew = phase == ACCUMULATE ? sew : width;
    always_comb begin
        case (phase)
            FOLD_16: alu_vs1 = partial >> 16;
            FOLD_8:  alu_vs1 = partial >> 8;
            default: alu_vs1 = vs2;
        endcase
        case (optype)
            OP_VREDAND:  alu_op = OP_VAND;
            OP_VREDOR:   alu_op = OP_VOR;
            OP_VREDXOR:  alu_op = OP_VXOR;
            OP_VREDMINU: alu_op = OP_VMINU;
            OP_VREDMIN:  alu_op = OP_VMIN;
            OP_VREDMAXU: alu_op = OP_VMAXU;
            OP_VREDMAX:  alu_op = OP_VMAX;
            OP_VWREDSUMU: alu_op = phase == ACCUMULATE ? OP_VWADDU_WV : OP_VADD_VV;
            OP_VWREDSUM:  alu_op = phase == ACCUMULATE ? OP_VWADD_WV  : OP_VADD_VV;
            default: alu_op = OP_VADD_VV;
        endcase
    end

    // wmask enables whole accumulator lanes, including widened lanes.
    assign updated = phase == ACCUMULATE ?
        ((alu_result & wmask) | (partial & ~wmask)) : alu_result;
    assign final_step = vl_zero || !legal || width == SEW_32 ||
                        phase == FOLD_8 || (phase == FOLD_16 && width == SEW_16);
    assign result_valid = valid && last && final_step;
    assign queue_ready = !last || (final_step && ready);
    assign result_wmask = (result_valid && legal && !vl_zero) ? scalar_mask : '0;
    assign result = updated & result_wmask;

    // Process intermediate chunks locally. On the last chunk, merge upper
    // and lower halves, then the two low bytes for an 8-bit result.
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            started <= 1'b0;
            phase <= ACCUMULATE;
        end else if (valid) begin
            if (last && final_step) begin
                if (ready) begin
                    started <= 1'b0;
                    phase <= ACCUMULATE;
                end
            end else begin
                started <= 1'b1;
                acc <= updated;
                if (last)
                    phase <= (phase == ACCUMULATE) ? FOLD_16 : FOLD_8;
            end
        end
    end
endmodule
