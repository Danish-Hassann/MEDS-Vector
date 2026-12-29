// `include "parameters.sv"
import parameters::*;

module vproc_div#(
    parameter int unsigned OP_W = 32
)(
    input  logic               clk_i,
    input  logic               rst_ni,

    // Vector-side input handshake (one OP_W-bit instruction's worth of data)
    input  logic               valid_i,
    output logic               ready_o,

    input logic [OP_W-1:0]     op_a_i,     // vs2 (dividend)
    input logic [OP_W-1:0]     op_b_i,     // vs1 (divisor)

    input  vdiv_sew_e           sew_i,
    input  vdiv_op_e            op_i,

    // Vector-side output handshake

    output logic               valid_o,
    input  logic                ready_i,

    output logic [OP_W-1:0]     result_o

);
    localparam int unsigned MAX_ELEMS  = OP_W / 8;
    localparam int unsigned ELEM_CNT_W = (MAX_ELEMS > 1) ? $clog2(MAX_ELEMS) : 1;

    logic [OP_W-1:0]        op_a_q, op_b_q;
    vdiv_sew_e               sew_q;
    vdiv_op_e                op_q;

    logic                    busy_q;
    logic                    out_valid_q;

    logic [ELEM_CNT_W-1:0]   elem_idx_q;
    logic                    elem_sent_q;

    logic [OP_W-1:0]         result_q;

    assign ready_o = !busy_q;
    assign valid_o = out_valid_q;
    assign result_o = result_q;

    logic [ELEM_CNT_W:0] num_elems;
    logic [ELEM_CNT_W-1:0] last_elem_idx;

    assign num_elems      = sew_num_elems(sew_q, OP_W);
    assign last_elem_idx = num_elems - 1'b1;

    // ----------------------------
    // Slice of the operands
    // ----------------------------

    logic [OP_W-1:0] raw_a, raw_b;
    always_comb begin
        raw_a = '0;
        raw_b = '0;
        unique case (sew_q)
            VDIV_SEW32: begin
                raw_a = op_a_q;
                raw_b = op_b_q;
            end
            VDIV_SEW16: begin
                raw_a = elem_idx_q[0] ? {16'b0, op_a_q[31:16]} : {16'b0, op_a_q[15:0]};
                raw_b = elem_idx_q[0] ? {16'b0, op_b_q[31:16]} : {16'b0, op_b_q[15:0]};
            end
            VDIV_SEW8: begin
                unique case (elem_idx_q)
                    2'd0: begin raw_a = {24'b0, op_a_q[7:0]};   raw_b = {24'b0, op_b_q[7:0]};   end
                    2'd1: begin raw_a = {24'b0, op_a_q[15:8]};  raw_b = {24'b0, op_b_q[15:8]};  end
                    2'd2: begin raw_a = {24'b0, op_a_q[23:16]}; raw_b = {24'b0, op_b_q[23:16]}; end
                    2'd3: begin raw_a = {24'b0, op_a_q[31:24]}; raw_b = {24'b0, op_b_q[31:24]}; end
                    default: begin raw_a = '0; raw_b = '0; end
                endcase
            end
            default: begin
                raw_a = op_a_q;
                raw_b = op_b_q;
            end
        endcase
    end

    logic is_signed, is_rem;
    assign is_signed = ((op_q == VDIV_DIV) || (op_q == VDIV_REM)) ? 1 : 0;
    assign is_rem = ((op_q == VDIV_REMU) || (op_q == VDIV_REM)) ? 1 : 0;

    logic [31:0] raw_a_q, raw_b_q;
    logic        raw_valid_q, divisor_neg_q;
    logic        is_a_signed, is_b_signed;
    logic [31:0] elem_a, elem_b;
    logic [31:0] elem_a_q, elem_b_q;
    logic        prep_valid_q, div_by_zero_q;
    logic        quotient_neg_q, remainder_neg_q;

    always_comb begin
        unique case (sew_q)
            VDIV_SEW8:  {is_a_signed, is_b_signed} = {raw_a[7],  raw_b[7]};
            VDIV_SEW16: {is_a_signed, is_b_signed} = {raw_a[15], raw_b[15]};
            default:    {is_a_signed, is_b_signed} = {raw_a[31], raw_b[31]};
        endcase
        if (!is_signed) {is_a_signed, is_b_signed} = 2'b00;
    end

    // Two's complement flips a bit only if a lower bit is set.
    // Build the lower-bit ORs in five parallel-prefix levels.
    function automatic logic [31:0] conditional_negate(input logic [31:0] value,
                                                      input logic negative);
        logic [31:0] prefix_or;
        begin
            prefix_or = value;
            for (int step = 1; step < 32; step = step * 2)
                prefix_or = prefix_or | (prefix_or << step);
            conditional_negate = value ^ ({32{negative}} & (prefix_or << 1));
        end
    endfunction

    // Negate modulo the selected width, then zero-extend the magnitude.
    // sew_q stays fixed until the entire lane completes.
    function automatic logic [31:0] magnitude(input logic [31:0] raw,
                                               input logic negative,
                                               input logic [1:0] sew);
        logic [31:0] value;
        begin
            value = conditional_negate(raw, negative);
            case (sew)
                VDIV_SEW8:  magnitude = {24'b0, value[7:0]};
                VDIV_SEW16: magnitude = {16'b0, value[15:0]};
                default:    magnitude = value;
            endcase
        end
    endfunction

    assign elem_a = magnitude(raw_a_q, remainder_neg_q, sew_q);
    assign elem_b = magnitude(raw_b_q, divisor_neg_q, sew_q);

    logic div_by_zero;
    assign div_by_zero = ~|raw_b;

    logic        scalar_valid_i, scalar_ready_o;
    logic        scalar_valid_o, scalar_ready_i;
    logic [31:0] scalar_quot, scalar_rem;


    assign scalar_valid_i = busy_q && !out_valid_q && prep_valid_q && !elem_sent_q && !div_by_zero_q;
    assign scalar_ready_i = 1'b1;

    div_unit #(
        .WIDTH (32)
    ) u_div_unit (
        .clk       (clk_i),
        .rst_n      (rst_ni),

        .valid_i    (scalar_valid_i),
        .ready_o    (scalar_ready_o),

        .dividend   (elem_a_q),
        .divisor    (elem_b_q),

        .valid_o    (scalar_valid_o),
        .ready_i    (scalar_ready_i),

        .quotient   (scalar_quot),
        .remainder  (scalar_rem)
    );

    logic [31:0] elem_result, scalar_result, corrected_result;
    logic        negate_result;

    // op_q holds the operation through writeback, so is_rem stays stable.
    assign scalar_result = is_rem ? scalar_rem : scalar_quot;
    assign negate_result = is_rem ? remainder_neg_q : quotient_neg_q;
    assign corrected_result = conditional_negate(scalar_result, negate_result);
    assign elem_result = div_by_zero_q ? (is_rem ? raw_a_q : 32'hFFFFFFFF) : corrected_result;

    always_ff @(posedge clk_i) begin
        if (!rst_ni) begin
            busy_q      <= 1'b0;
            out_valid_q <= 1'b0;
            elem_idx_q  <= '0;
            elem_sent_q <= 1'b0;
            raw_valid_q     <= 1'b0;
            raw_a_q         <= '0;
            raw_b_q         <= '0;
            divisor_neg_q   <= 1'b0;
            prep_valid_q    <= 1'b0;
            elem_a_q        <= '0;
            elem_b_q        <= '0;
            div_by_zero_q   <= 1'b0;
            quotient_neg_q  <= 1'b0;
            remainder_neg_q <= 1'b0;
            op_a_q      <= '0;
            op_b_q      <= '0;
            sew_q       <= VDIV_SEW32;
            op_q        <= VDIV_DIVU;
            result_q    <= '0;
        end else if (!busy_q) begin
            // Accept a new vector op
            if (valid_i) begin
                op_a_q      <= op_a_i;
                op_b_q      <= op_b_i;
                sew_q       <= sew_i;
                op_q        <= op_i;
                busy_q      <= 1'b1;
                elem_idx_q  <= '0;
                elem_sent_q <= 1'b0;
                out_valid_q <= 1'b0;
            end
        end else if (!out_valid_q) begin

            // Hold the selected element and its metadata until writeback.
            if (!raw_valid_q) begin
                raw_a_q         <= raw_a;
                raw_b_q         <= raw_b;
                raw_valid_q     <= 1'b1;
                div_by_zero_q   <= div_by_zero;
                divisor_neg_q   <= is_b_signed;
                quotient_neg_q  <= is_a_signed ^ is_b_signed;
                remainder_neg_q <= is_a_signed;
            end else if (!prep_valid_q && !div_by_zero_q) begin
                elem_a_q        <= elem_a;
                elem_b_q        <= elem_b;
                prep_valid_q    <= 1'b1;
            end

            // Note when the scalar divider has accepted the current sub-element.
            // Divide-by-zero is completed locally instead.

            if (scalar_valid_i && scalar_ready_o) begin
                elem_sent_q <= 1'b1;
            end

            // Capture either a finished scalar-divider result or a
            // locally generated divide-by-zero result.

            if ((raw_valid_q && div_by_zero_q) ||
                (prep_valid_q && elem_sent_q && scalar_valid_o && scalar_ready_i)) begin
                raw_valid_q  <= 1'b0;
                prep_valid_q <= 1'b0;
                unique case (sew_q)
                    VDIV_SEW32:
                        result_q <= elem_result;
                    VDIV_SEW16: begin
                        if (elem_idx_q[0]) result_q[31:16] <= elem_result[15:0];
                        else result_q[15:0]  <= elem_result[15:0];
                    end
                    VDIV_SEW8: begin
                        unique case (elem_idx_q)
                            2'd0: result_q[7:0]    <= elem_result[7:0];
                            2'd1: result_q[15:8]   <= elem_result[7:0];
                            2'd2: result_q[23:16]  <= elem_result[7:0];
                            2'd3: result_q[31:24]  <= elem_result[7:0];
                            default: ;
                        endcase
                    end
                    default:
                        result_q <= elem_result;
                endcase
                if (elem_idx_q == last_elem_idx) begin
                    // That was the last sub-element -- present the full result
                    out_valid_q <= 1'b1;
                end else begin
                    elem_idx_q  <= elem_idx_q + 1'b1;
                    elem_sent_q <= 1'b0;
                end
            end
        end else begin
            // Full result formed, waiting for the vector-side consumer
            if (ready_i) begin
                busy_q      <= 1'b0;
                out_valid_q <= 1'b0;
            end
        end
    end
endmodule
