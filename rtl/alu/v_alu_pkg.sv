
// v_alu_pkg : constants that the ALU, its testbenchmust all agree on.
package v_alu_pkg;

    localparam int OPTYPE_W = 8;

    // SEW encoding used on the Sew port: 0 -> 8, 1 -> 16, 2 -> 32
    localparam logic [1:0] SEW_8  = 2'd0;
    localparam logic [1:0] SEW_16 = 2'd1;
    localparam logic [1:0] SEW_32 = 2'd2;

    // add/sub with carry/borrow 
    localparam logic [OPTYPE_W-1:0] OP_VADC_VVM   = 8'd0;
    localparam logic [OPTYPE_W-1:0] OP_VADC_VXM   = 8'd1;
    localparam logic [OPTYPE_W-1:0] OP_VADC_VIM   = 8'd2;
    localparam logic [OPTYPE_W-1:0] OP_VMADC_VVM  = 8'd3;
    localparam logic [OPTYPE_W-1:0] OP_VMADC_VXM  = 8'd4;
    localparam logic [OPTYPE_W-1:0] OP_VMADC_VIM  = 8'd5;
    localparam logic [OPTYPE_W-1:0] OP_VMADC_VV   = 8'd6;
    localparam logic [OPTYPE_W-1:0] OP_VMADC_VX   = 8'd7;
    localparam logic [OPTYPE_W-1:0] OP_VMADC_VI   = 8'd8;
    localparam logic [OPTYPE_W-1:0] OP_VSBC_VVM   = 8'd9;
    localparam logic [OPTYPE_W-1:0] OP_VSBC_VXM   = 8'd10;
    localparam logic [OPTYPE_W-1:0] OP_VMSBC_VVM  = 8'd11;
    localparam logic [OPTYPE_W-1:0] OP_VMSBC_VXM  = 8'd12;
    localparam logic [OPTYPE_W-1:0] OP_VMSBC_VV   = 8'd13;
    localparam logic [OPTYPE_W-1:0] OP_VMSBC_VX   = 8'd14;

    // widening, 2*SEW = SEW +/- 
    localparam logic [OPTYPE_W-1:0] OP_VWADDU_VV  = 8'd15;
    localparam logic [OPTYPE_W-1:0] OP_VWADDU_VX  = 8'd16;
    localparam logic [OPTYPE_W-1:0] OP_VWADD_VV   = 8'd17;
    localparam logic [OPTYPE_W-1:0] OP_VWADD_VX   = 8'd18;
    localparam logic [OPTYPE_W-1:0] OP_VWSUBU_VV  = 8'd19;
    localparam logic [OPTYPE_W-1:0] OP_VWSUBU_VX  = 8'd20;
    localparam logic [OPTYPE_W-1:0] OP_VWSUB_VV   = 8'd21;
    localparam logic [OPTYPE_W-1:0] OP_VWSUB_VX   = 8'd22;

    // widening, 2*SEW = 2*SEW +/- 
    localparam logic [OPTYPE_W-1:0] OP_VWADDU_WV  = 8'd23;
    localparam logic [OPTYPE_W-1:0] OP_VWADDU_WX  = 8'd24;
    localparam logic [OPTYPE_W-1:0] OP_VWADD_WV   = 8'd25;
    localparam logic [OPTYPE_W-1:0] OP_VWADD_WX   = 8'd26;
    localparam logic [OPTYPE_W-1:0] OP_VWSUBU_WV  = 8'd27;
    localparam logic [OPTYPE_W-1:0] OP_VWSUBU_WX  = 8'd28;
    localparam logic [OPTYPE_W-1:0] OP_VWSUB_WV   = 8'd29;
    localparam logic [OPTYPE_W-1:0] OP_VWSUB_WX   = 8'd30;

    // integer extension , vf8 is illegal at ELEN=32 
    localparam logic [OPTYPE_W-1:0] OP_VZEXT_VF2  = 8'd31;
    localparam logic [OPTYPE_W-1:0] OP_VSEXT_VF2  = 8'd32;
    localparam logic [OPTYPE_W-1:0] OP_VZEXT_VF4  = 8'd33;
    localparam logic [OPTYPE_W-1:0] OP_VSEXT_VF4  = 8'd34;

    // plain add/sub 
    localparam logic [OPTYPE_W-1:0] OP_VADD_VV    = 8'd35;
    localparam logic [OPTYPE_W-1:0] OP_VADD_VX    = 8'd36;
    localparam logic [OPTYPE_W-1:0] OP_VADD_VI    = 8'd37;
    localparam logic [OPTYPE_W-1:0] OP_VSUB_VV    = 8'd38;
    localparam logic [OPTYPE_W-1:0] OP_VSUB_VX    = 8'd39;

    // Contiguous arithmetic range, also used by tb_v_alu.
    localparam int NUM_OPS = 40;

    // For new operations, the queue has already prepared vs1 for VV/VX/VI.
    // Low bits agree with the submodule selectors.
    localparam logic [OPTYPE_W-1:0]
        OP_VMSEQ  = 8'h28, OP_VMSNE  = 8'h29,
        OP_VMSLTU = 8'h2a, OP_VMSLT  = 8'h2b,
        OP_VMSLEU = 8'h2c, OP_VMSLE  = 8'h2d,
        OP_VMSGTU = 8'h2e, OP_VMSGT  = 8'h2f,

        OP_VMINU  = 8'h30, OP_VMIN   = 8'h31,
        OP_VMAXU  = 8'h32, OP_VMAX   = 8'h33,

        // Low bits select vectorLogical. The inverted functions are mask-only.
        OP_VAND   = 8'h38, OP_VMNAND = 8'h39,
        OP_VMANDN = 8'h3a, OP_VXOR   = 8'h3b,
        OP_VOR    = 8'h3c, OP_VMNOR  = 8'h3d,
        OP_VMORN  = 8'h3e, OP_VMXNOR = 8'h3f,

        OP_VSLL   = 8'h40, OP_VSRL   = 8'h41,
        OP_VSRA   = 8'h42,
        OP_VNSRL  = 8'h44, OP_VNSRA  = 8'h45;

    // Packed mask sources and destination, one element per bit.
    // The low three bits reuse the VAND, VXOR and VOR selectors.
    localparam logic [OPTYPE_W-1:0]
        OP_VMAND  = 8'h48,
        OP_VMXOR  = 8'h4b,
        OP_VMOR   = 8'h4c;

    // Packed-mask format is independent of SEW. Preserve the existing
    // mask-only encodings as well as the three distinct mask aliases.
    function automatic logic is_mask_logical(input logic [OPTYPE_W-1:0] op);
        case (op)
            OP_VMAND, OP_VMNAND, OP_VMANDN, OP_VMXOR,
            OP_VMOR, OP_VMNOR, OP_VMORN, OP_VMXNOR: return 1'b1;
            default: return 1'b0;
        endcase
    endfunction

    // Stateful mask scans are decoded by alu_controller inside v_alu_top.
    localparam logic [OPTYPE_W-1:0]
        OP_VMSBF = 8'h50,
        OP_VMSIF = 8'h51,
        OP_VMSOF = 8'h52;

    function automatic logic is_mask_scan(input logic [OPTYPE_W-1:0] op);
        case (op)
            OP_VMSBF, OP_VMSIF, OP_VMSOF: return 1'b1;
            default: return 1'b0;
        endcase
    endfunction

    // Packed mask input for VIOTA, no vector source for VID.
    localparam logic [OPTYPE_W-1:0] OP_VIOTA = 8'h53, OP_VID = 8'h54;

    // Integer reductions. The first eight follow the RVV funct6 ordering.
    localparam logic [OPTYPE_W-1:0]
        OP_VREDSUM  = 8'h58, OP_VREDAND = 8'h59,
        OP_VREDOR   = 8'h5a, OP_VREDXOR = 8'h5b,
        OP_VREDMINU = 8'h5c, OP_VREDMIN = 8'h5d,
        OP_VREDMAXU = 8'h5e, OP_VREDMAX = 8'h5f,
        OP_VWREDSUMU = 8'h60, OP_VWREDSUM = 8'h61;

    function automatic logic is_reduction(input logic [OPTYPE_W-1:0] op);
        return op >= OP_VREDSUM && op <= OP_VWREDSUM;
    endfunction

endpackage
