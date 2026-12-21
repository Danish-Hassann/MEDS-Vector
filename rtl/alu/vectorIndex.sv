// A 32-bit destination chunk holds 4, 2 or 1 elements. For viota the
// queue supplies their consecutive source mask bits starting at vs2[0].
// For vid issue every chunk from index zero, even if wmask suppresses it.
module vectorIndex (
    input  logic [3:0]  src_bits,
    input  logic [31:0] wmask, // replicated active bit per destination element
    input  logic [1:0]  sew,
    input  logic        is_vid,
    input  logic [7:0]  base,
    output logic [7:0]  next_base,
    output logic [31:0] result
);
    logic [3:0] increment;
    logic [1:0] low_count, high_count;
    logic [2:0] chunk_count;
    logic [7:0] prefix [0:3];

    always_comb begin
        // VID advances through masked positions. VIOTA counts active ones only.
        case (sew)
            2'd0: increment = is_vid ? 4'b1111 :
                src_bits & {wmask[24], wmask[16], wmask[8], wmask[0]};
            2'd1: increment = is_vid ? 4'b0011 :
                src_bits & {2'b00, wmask[16], wmask[0]};
            2'd2: increment = is_vid ? 4'b0001 :
                src_bits & {3'b000, wmask[0]};
            default: increment = '0;
        endcase

        // One 32-bit result per transfer, four transfers per 128-bit register.
        // Count each pair separately so next_base needs only one full-width add.
        low_count  = {1'b0, increment[0]} + {1'b0, increment[1]};
        high_count = {1'b0, increment[2]} + {1'b0, increment[3]};
        chunk_count = {1'b0, low_count} + {1'b0, high_count};
        next_base = base + {5'b0, chunk_count};

        // Each destination uses the count strictly before its own position.
        prefix[0] = base;
        prefix[1] = base + {7'b0, increment[0]};
        prefix[2] = base + {6'b0, low_count};
        prefix[3] = base + {6'b0, low_count} + {7'b0, increment[2]};

        case (sew)
            2'd0: result = {prefix[3], prefix[2], prefix[1], prefix[0]};
            2'd1: result = {8'b0, prefix[1], 8'b0, prefix[0]};
            2'd2: result = {24'b0, prefix[0]};
            default: result = '0;
        endcase
        result = result & wmask;
    end
endmodule
