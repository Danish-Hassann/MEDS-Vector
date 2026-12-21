module vectorShift #(
    parameter int ELEN = 32  // Multiple of 32
) (
    input  logic [ELEN-1:0] vs1,  
    input  logic [ELEN-1:0] vs2,  // Values to shift
    input  logic [1:0]      sew,  // 0 = 8, 1 = 16, 2 = 32
    input  logic [1:0]      shift_op,
    output logic [ELEN-1:0] result
);

    localparam logic [1:0] SLL = 2'd0, SRL = 2'd1, SRA = 2'd2;

    always_comb begin
        result = '0;
        case (sew)
            2'd0: begin // SEW = 8
                for (int j = 0; j < ELEN/8; j++) begin
                    logic [7:0] value;
                    logic [2:0] amount;
                    value  = vs2[j*8 +: 8];
                    amount = vs1[j*8 +: 3];
                    case (shift_op)
                        SLL: result[j*8 +: 8] = value << amount;
                        SRL: result[j*8 +: 8] = value >> amount;
                        SRA: result[j*8 +: 8] = $signed(value) >>> amount;
                        default: ;
                    endcase
                end
            end
            2'd1: begin // SEW = 16
                for (int j = 0; j < ELEN/16; j++) begin
                    logic [15:0] value;
                    logic [3:0] amount;
                    value  = vs2[j*16 +: 16];
                    amount = vs1[j*16 +: 4];
                    case (shift_op)
                        SLL: result[j*16 +: 16] = value << amount;
                        SRL: result[j*16 +: 16] = value >> amount;
                        SRA: result[j*16 +: 16] = $signed(value) >>> amount;
                        default: ;
                    endcase
                end
            end
            2'd2: begin // SEW = 32
                for (int j = 0; j < ELEN/32; j++) begin
                    logic [31:0] value;
                    logic [4:0] amount;
                    value  = vs2[j*32 +: 32];
                    amount = vs1[j*32 +: 5];
                    case (shift_op)
                        SLL: result[j*32 +: 32] = value << amount;
                        SRL: result[j*32 +: 32] = value >> amount;
                        SRA: result[j*32 +: 32] = $signed(value) >>> amount;
                        default: ;
                    endcase
                end
            end
            default: ;
        endcase
    end
endmodule
