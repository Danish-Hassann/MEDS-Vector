// Control for one in-order ALU stream. A chunk transfers on valid && ready.
module alu_controller
    import v_alu_pkg::*;
(
    input  logic clk, rst_n,
    input  logic valid, ready, last,
    input  logic [1:0] sew,
    input  logic [OPTYPE_W-1:0] optype,
    input  logic chunk_found,
    input  logic [7:0] next_base,
    output logic [7:0] index_base,
    output logic scan, found_previous
);
    assign scan = is_mask_scan(optype) && sew != 2'd3;

    // Only accepted chunks advance the scan. The last chunk still sees
    // the old flag during its transfer, then clears it for the next scan.
    always_ff @(posedge clk) begin
        if (!rst_n)
            found_previous <= 1'b0;
        else if (valid && ready && scan)
            found_previous <= !last && (found_previous || chunk_found);
    end
    // One shared counter for the running population count or element index.
    // The largest mask has 128 elements, including at LMUL=8 and SEW=8.
    always_ff @(posedge clk) begin
        if (!rst_n)
            index_base <= '0;
        else if (valid && ready && sew != 2'd3 &&
                 (optype == OP_VIOTA || optype == OP_VID))
            index_base <= last ? 8'd0 : next_base;
    end
endmodule
