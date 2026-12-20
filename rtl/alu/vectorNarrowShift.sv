module vectorNarrowShift #(
    parameter int ELEN = 32
)(
    input  logic [ELEN-1:0] vs1_element_integer,    // Holds Shift Value
    input  logic [ELEN-1:0] vs2_element_integer,    // Holds Element value (2*SEW)

    input  logic [1:0]      sew,
    input  logic            is_arithmetic,          // Check if the Shift is Arithmetic or Logical

    output logic [ELEN-1:0] result_element_integer  // Holds SEW sized Elements
);

    always_comb begin
        result_element_integer = '0;
        case (sew)
            2'd0: begin
                for (int lane = 0; lane < ELEN/16; lane++) begin
                    logic [15:0] value;
                    logic [3:0] amount;
                    value = vs2_element_integer[lane*16 +: 16];
                    amount = vs1_element_integer[lane*8 +: 4];
                    if (is_arithmetic)
                        result_element_integer[lane*8 +: 8] = 8'($signed(value) >>> amount);
                    else
                        result_element_integer[lane*8 +: 8] = 8'(value >> amount);
                end
            end
            2'd1: begin
                for (int lane = 0; lane < ELEN/32; lane++) begin
                    logic [31:0] value;
                    logic [4:0] amount;
                    value = vs2_element_integer[lane*32 +: 32];
                    amount = vs1_element_integer[lane*16 +: 5];
                    if (is_arithmetic)
                        result_element_integer[lane*16 +: 16] = 16'($signed(value) >>> amount);
                    else
                        result_element_integer[lane*16 +: 16] = 16'(value >> amount);
                end
            end
            default: ;
        endcase
    end

endmodule
