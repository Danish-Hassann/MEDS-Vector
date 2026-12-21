module vectorLogical #(
    parameter int ELEN = 32
) (
    input  logic [ELEN-1:0] vs1,
    input  logic [ELEN-1:0] vs2,
    input  logic [2:0]      logic_op,
    output logic [ELEN-1:0] result
);

    // Bitwise operations work across all packed elements regardless of SEW.
    // logic_op matches mask_op[2:0] for decoded mask logical instructions.
    // VAND, VXOR and VOR use the same codes as their mask equivalents.
    always_comb begin
        case (logic_op)
            3'd0: result =   vs2 &  vs1;  // AND
            3'd1: result = ~(vs2 &  vs1); // NAND
            3'd2: result =   vs2 & ~vs1;  // ANDN
            3'd3: result =   vs2 ^  vs1;  // XOR
            3'd4: result =   vs2 |  vs1;  // OR
            3'd5: result = ~(vs2 |  vs1); // NOR
            3'd6: result =   vs2 | ~vs1;  // ORN
            3'd7: result = ~(vs2 ^  vs1); // XNOR
            default: result = '0;
        endcase
    end

endmodule
