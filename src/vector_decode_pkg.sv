// Shared types, codes and the per-operation attribute table for the vector
// decoder. A package (not a header) so nothing lands in $unit, same as the
// perm and mask packages.
//
// Every code here is a plain localparam on a typedef'd logic vector, matching
// vector_perm_pkg / vector_mask_pkg. No enums: no casts needed anywhere, and
// vop_name() / vform_name() give readable names in simulation.
package vector_decode_pkg;

    // ------------------------------------------------------------
    //  Config
    // ------------------------------------------------------------

    localparam int XLEN = 32;

    // ------------------------------------------------------------
    //  Major opcodes, instruction[6:0]
    // ------------------------------------------------------------

    localparam logic [6:0] OPCODE_OP_V     = 7'b1010111;
    localparam logic [6:0] OPCODE_LOAD_FP  = 7'b0000111;   // vector loads share it with flw/fld
    localparam logic [6:0] OPCODE_STORE_FP = 7'b0100111;   // vector stores share it with fsw/fsd
    localparam logic [6:0] OPCODE_SYSTEM   = 7'b1110011;   // csrr* on the vector CSRs

    // OP-V funct3, instruction[14:12]
    localparam logic [2:0] OPIVV = 3'b000;
    localparam logic [2:0] OPFVV = 3'b001;
    localparam logic [2:0] OPMVV = 3'b010;
    localparam logic [2:0] OPIVI = 3'b011;
    localparam logic [2:0] OPIVX = 3'b100;
    localparam logic [2:0] OPFVF = 3'b101;
    localparam logic [2:0] OPMVX = 3'b110;
    localparam logic [2:0] OPCFG = 3'b111;

    // ------------------------------------------------------------
    //  Vector CSR addresses
    // ------------------------------------------------------------

    // csr[11:10] == 2'b11 means read-only, so vl / vtype / vlenb can't be written.
    localparam logic [11:0] CSR_VSTART = 12'h008;
    localparam logic [11:0] CSR_VXSAT  = 12'h009;
    localparam logic [11:0] CSR_VXRM   = 12'h00A;
    localparam logic [11:0] CSR_VCSR   = 12'h00F;
    localparam logic [11:0] CSR_VL     = 12'hC20;
    localparam logic [11:0] CSR_VTYPE  = 12'hC21;
    localparam logic [11:0] CSR_VLENB  = 12'hC22;

    // ------------------------------------------------------------
    //  Functional unit the instruction is issued to
    // ------------------------------------------------------------

    typedef logic [3:0] vunit_t;

    localparam vunit_t UNIT_NONE = 4'd0;
    localparam vunit_t UNIT_CFG  = 4'd1;    // vsetvl / vsetvli / vsetivli
    localparam vunit_t UNIT_CSR  = 4'd2;    // csrr* on a vector CSR
    localparam vunit_t UNIT_INT  = 4'd3;    // add/sub, logic, shifts, compare, min/max, merge/move, extend, fixed-point (not vsmul)
    localparam vunit_t UNIT_MUL  = 4'd4;    // multiply, multiply-add, vsmul
    localparam vunit_t UNIT_DIV  = 4'd5;    // divide / remainder
    localparam vunit_t UNIT_FP   = 4'd6;    // all FP arithmetic, compares, converts, FP reductions
    localparam vunit_t UNIT_RED  = 4'd7;    // integer reductions
    localparam vunit_t UNIT_MASK = 4'd8;    // mask logical, vcpop, vfirst, vmsbf/if/of, viota, vid
    localparam vunit_t UNIT_PERM = 4'd9;    // scalar moves, slides, gathers, compress, whole-register moves
    localparam vunit_t UNIT_LSU  = 4'd10;   // vector loads / stores

    // ------------------------------------------------------------
    //  Operand form (the assembler suffix)
    // ------------------------------------------------------------

    // W* forms: vs2 is 2*SEW wide (vwadd.wv, vnsrl.wv, vfncvt.*.w ...).
    // *M forms: v0 is an operand (carry-in / merge select), vm bit is 0.
    typedef logic [4:0] vform_t;

    localparam vform_t FORM_NONE    = 5'd0;    // vset*, not decoded
    localparam vform_t FORM_VV      = 5'd1;
    localparam vform_t FORM_VX      = 5'd2;
    localparam vform_t FORM_VI      = 5'd3;
    localparam vform_t FORM_VF      = 5'd4;
    localparam vform_t FORM_WV      = 5'd5;
    localparam vform_t FORM_WX      = 5'd6;
    localparam vform_t FORM_WI      = 5'd7;
    localparam vform_t FORM_WF      = 5'd8;
    localparam vform_t FORM_VVM     = 5'd9;
    localparam vform_t FORM_VXM     = 5'd10;
    localparam vform_t FORM_VIM     = 5'd11;
    localparam vform_t FORM_VFM     = 5'd12;
    localparam vform_t FORM_VS      = 5'd13;   // reductions
    localparam vform_t FORM_MM      = 5'd14;   // mask logical
    localparam vform_t FORM_M       = 5'd15;   // vcpop.m, vfirst.m, vmsbf.m, viota.m ...
    localparam vform_t FORM_V       = 5'd16;   // unary: vid.v, vfsqrt.v, vfcvt.*.v ...
    localparam vform_t FORM_W       = 5'd17;   // unary, wide source: vfncvt.*.w
    localparam vform_t FORM_VF2     = 5'd18;   // vzext / vsext
    localparam vform_t FORM_VF4     = 5'd19;
    localparam vform_t FORM_VF8     = 5'd20;
    localparam vform_t FORM_XS      = 5'd21;   // vmv.x.s
    localparam vform_t FORM_SX      = 5'd22;   // vmv.s.x
    localparam vform_t FORM_FS      = 5'd23;   // vfmv.f.s
    localparam vform_t FORM_SF      = 5'd24;   // vfmv.s.f
    localparam vform_t FORM_VM      = 5'd25;   // vcompress.vm
    localparam vform_t FORM_NR      = 5'd26;   // vmv<nr>r.v
    localparam vform_t FORM_MEM     = 5'd27;   // loads / stores, details in mem_* fields
    localparam vform_t FORM_CSR_REG = 5'd28;   // csrrw / csrrs / csrrc
    localparam vform_t FORM_CSR_IMM = 5'd29;   // csrrwi / csrrsi / csrrci

    // ------------------------------------------------------------
    //  Element width of an operand, relative to vtype.SEW
    // ------------------------------------------------------------

    // EW_SEW is 0 on purpose, so the attribute table only spells out the
    // operands that are *not* SEW wide.
    typedef logic [3:0] vwidth_t;

    localparam vwidth_t EW_SEW      = 4'd0;
    localparam vwidth_t EW_2SEW     = 4'd1;   // widening dest, W-form vs2, narrowing source
    localparam vwidth_t EW_SEW_DIV2 = 4'd2;   // vzext/vsext.vf2 source
    localparam vwidth_t EW_SEW_DIV4 = 4'd3;
    localparam vwidth_t EW_SEW_DIV8 = 4'd4;
    localparam vwidth_t EW_MASK     = 4'd5;   // one bit per element
    localparam vwidth_t EW_16       = 4'd6;   // vrgatherei16 index
    localparam vwidth_t EW_MEM      = 4'd7;   // static EEW from the load/store width field (mem_eew)
    localparam vwidth_t EW_NONE     = 4'd8;   // operand not used

    // ------------------------------------------------------------
    //  Scalar operand source
    // ------------------------------------------------------------

    typedef logic [1:0] vscalar_t;

    localparam vscalar_t SCALAR_NONE = 2'd0;
    localparam vscalar_t SCALAR_X    = 2'd1;   // x[rs1]
    localparam vscalar_t SCALAR_F    = 2'd2;   // f[rs1]
    localparam vscalar_t SCALAR_IMM  = 2'd3;   // imm (already sign/zero extended)

    // ------------------------------------------------------------
    //  Loads / stores
    // ------------------------------------------------------------

    // mop, instruction[27:26]
    localparam logic [1:0] MEM_UNIT              = 2'b00;
    localparam logic [1:0] MEM_INDEXED_UNORDERED = 2'b01;
    localparam logic [1:0] MEM_STRIDED           = 2'b10;
    localparam logic [1:0] MEM_INDEXED_ORDERED   = 2'b11;

    // unit-stride flavour (from lumop / sumop)
    localparam logic [1:0] UMOP_NORMAL = 2'd0;
    localparam logic [1:0] UMOP_WHOLE  = 2'd1;    // vl<nr>re<eew>.v / vs<nr>r.v
    localparam logic [1:0] UMOP_MASK   = 2'd2;    // vlm.v / vsm.v
    localparam logic [1:0] UMOP_FF     = 2'd3;    // fault-only-first

    // ------------------------------------------------------------
    //  Operations
    // ------------------------------------------------------------

    // One code per operation. Together with the form it names exactly one
    // assembler mnemonic: (VOP_VADD, FORM_VX) = vadd.vx. Loads / stores add
    // mem_eew and nf: (VOP_VLE, eew=1, nf=3) = vlseg4e16.v.
    typedef logic [7:0] vop_t;

    // none
    localparam vop_t VOP_NONE            = 8'd0;

    // configuration
    localparam vop_t VOP_VSETVLI         = 8'd1;
    localparam vop_t VOP_VSETIVLI        = 8'd2;
    localparam vop_t VOP_VSETVL          = 8'd3;

    // vector CSR access (Zicsr on vstart/vxsat/vxrm/vcsr/vl/vtype/vlenb)
    localparam vop_t VOP_CSRRW           = 8'd4;
    localparam vop_t VOP_CSRRS           = 8'd5;
    localparam vop_t VOP_CSRRC           = 8'd6;

    // loads
    localparam vop_t VOP_VLE             = 8'd7;
    localparam vop_t VOP_VLEFF           = 8'd8;
    localparam vop_t VOP_VLM             = 8'd9;
    localparam vop_t VOP_VLR             = 8'd10;
    localparam vop_t VOP_VLSE            = 8'd11;
    localparam vop_t VOP_VLUXEI          = 8'd12;
    localparam vop_t VOP_VLOXEI          = 8'd13;

    // stores
    localparam vop_t VOP_VSE             = 8'd14;
    localparam vop_t VOP_VSM             = 8'd15;
    localparam vop_t VOP_VSR             = 8'd16;
    localparam vop_t VOP_VSSE            = 8'd17;
    localparam vop_t VOP_VSUXEI          = 8'd18;
    localparam vop_t VOP_VSOXEI          = 8'd19;

    // integer add / sub (11.1 - 11.4)
    localparam vop_t VOP_VADD            = 8'd20;
    localparam vop_t VOP_VSUB            = 8'd21;
    localparam vop_t VOP_VRSUB           = 8'd22;
    localparam vop_t VOP_VWADDU          = 8'd23;
    localparam vop_t VOP_VWADD           = 8'd24;
    localparam vop_t VOP_VWSUBU          = 8'd25;
    localparam vop_t VOP_VWSUB           = 8'd26;
    localparam vop_t VOP_VZEXT           = 8'd27;
    localparam vop_t VOP_VSEXT           = 8'd28;
    localparam vop_t VOP_VADC            = 8'd29;
    localparam vop_t VOP_VMADC           = 8'd30;
    localparam vop_t VOP_VSBC            = 8'd31;
    localparam vop_t VOP_VMSBC           = 8'd32;

    // integer logical / shift (11.5 - 11.7)
    localparam vop_t VOP_VAND            = 8'd33;
    localparam vop_t VOP_VOR             = 8'd34;
    localparam vop_t VOP_VXOR            = 8'd35;
    localparam vop_t VOP_VSLL            = 8'd36;
    localparam vop_t VOP_VSRL            = 8'd37;
    localparam vop_t VOP_VSRA            = 8'd38;
    localparam vop_t VOP_VNSRL           = 8'd39;
    localparam vop_t VOP_VNSRA           = 8'd40;

    // integer compare / min / max (11.8 - 11.9)
    localparam vop_t VOP_VMSEQ           = 8'd41;
    localparam vop_t VOP_VMSNE           = 8'd42;
    localparam vop_t VOP_VMSLTU          = 8'd43;
    localparam vop_t VOP_VMSLT           = 8'd44;
    localparam vop_t VOP_VMSLEU          = 8'd45;
    localparam vop_t VOP_VMSLE           = 8'd46;
    localparam vop_t VOP_VMSGTU          = 8'd47;
    localparam vop_t VOP_VMSGT           = 8'd48;
    localparam vop_t VOP_VMINU           = 8'd49;
    localparam vop_t VOP_VMIN            = 8'd50;
    localparam vop_t VOP_VMAXU           = 8'd51;
    localparam vop_t VOP_VMAX            = 8'd52;

    // integer multiply / divide / multiply-add (11.10 - 11.14)
    localparam vop_t VOP_VMUL            = 8'd53;
    localparam vop_t VOP_VMULH           = 8'd54;
    localparam vop_t VOP_VMULHU          = 8'd55;
    localparam vop_t VOP_VMULHSU         = 8'd56;
    localparam vop_t VOP_VDIVU           = 8'd57;
    localparam vop_t VOP_VDIV            = 8'd58;
    localparam vop_t VOP_VREMU           = 8'd59;
    localparam vop_t VOP_VREM            = 8'd60;
    localparam vop_t VOP_VWMULU          = 8'd61;
    localparam vop_t VOP_VWMULSU         = 8'd62;
    localparam vop_t VOP_VWMUL           = 8'd63;
    localparam vop_t VOP_VMACC           = 8'd64;
    localparam vop_t VOP_VNMSAC          = 8'd65;
    localparam vop_t VOP_VMADD           = 8'd66;
    localparam vop_t VOP_VNMSUB          = 8'd67;
    localparam vop_t VOP_VWMACCU         = 8'd68;
    localparam vop_t VOP_VWMACC          = 8'd69;
    localparam vop_t VOP_VWMACCSU        = 8'd70;
    localparam vop_t VOP_VWMACCUS        = 8'd71;

    // integer merge / move (11.15 - 11.16)
    localparam vop_t VOP_VMERGE          = 8'd72;
    localparam vop_t VOP_VMV_V           = 8'd73;

    // fixed-point (12)
    localparam vop_t VOP_VSADDU          = 8'd74;
    localparam vop_t VOP_VSADD           = 8'd75;
    localparam vop_t VOP_VSSUBU          = 8'd76;
    localparam vop_t VOP_VSSUB           = 8'd77;
    localparam vop_t VOP_VAADDU          = 8'd78;
    localparam vop_t VOP_VAADD           = 8'd79;
    localparam vop_t VOP_VASUBU          = 8'd80;
    localparam vop_t VOP_VASUB           = 8'd81;
    localparam vop_t VOP_VSMUL           = 8'd82;
    localparam vop_t VOP_VSSRL           = 8'd83;
    localparam vop_t VOP_VSSRA           = 8'd84;
    localparam vop_t VOP_VNCLIPU         = 8'd85;
    localparam vop_t VOP_VNCLIP          = 8'd86;

    // floating-point arithmetic (13.2 - 13.12)
    localparam vop_t VOP_VFADD           = 8'd87;
    localparam vop_t VOP_VFSUB           = 8'd88;
    localparam vop_t VOP_VFRSUB          = 8'd89;
    localparam vop_t VOP_VFWADD          = 8'd90;
    localparam vop_t VOP_VFWSUB          = 8'd91;
    localparam vop_t VOP_VFMUL           = 8'd92;
    localparam vop_t VOP_VFDIV           = 8'd93;
    localparam vop_t VOP_VFRDIV          = 8'd94;
    localparam vop_t VOP_VFWMUL          = 8'd95;
    localparam vop_t VOP_VFMACC          = 8'd96;
    localparam vop_t VOP_VFNMACC         = 8'd97;
    localparam vop_t VOP_VFMSAC          = 8'd98;
    localparam vop_t VOP_VFNMSAC         = 8'd99;
    localparam vop_t VOP_VFMADD          = 8'd100;
    localparam vop_t VOP_VFNMADD         = 8'd101;
    localparam vop_t VOP_VFMSUB          = 8'd102;
    localparam vop_t VOP_VFNMSUB         = 8'd103;
    localparam vop_t VOP_VFWMACC         = 8'd104;
    localparam vop_t VOP_VFWNMACC        = 8'd105;
    localparam vop_t VOP_VFWMSAC         = 8'd106;
    localparam vop_t VOP_VFWNMSAC        = 8'd107;
    localparam vop_t VOP_VFSQRT          = 8'd108;
    localparam vop_t VOP_VFRSQRT7        = 8'd109;
    localparam vop_t VOP_VFREC7          = 8'd110;
    localparam vop_t VOP_VFMIN           = 8'd111;
    localparam vop_t VOP_VFMAX           = 8'd112;
    localparam vop_t VOP_VFSGNJ          = 8'd113;
    localparam vop_t VOP_VFSGNJN         = 8'd114;
    localparam vop_t VOP_VFSGNJX         = 8'd115;

    // floating-point compare / classify / merge / move (13.13 - 13.16)
    localparam vop_t VOP_VMFEQ           = 8'd116;
    localparam vop_t VOP_VMFNE           = 8'd117;
    localparam vop_t VOP_VMFLT           = 8'd118;
    localparam vop_t VOP_VMFLE           = 8'd119;
    localparam vop_t VOP_VMFGT           = 8'd120;
    localparam vop_t VOP_VMFGE           = 8'd121;
    localparam vop_t VOP_VFCLASS         = 8'd122;
    localparam vop_t VOP_VFMERGE         = 8'd123;
    localparam vop_t VOP_VFMV_V          = 8'd124;

    // floating-point convert (13.17 - 13.19)
    localparam vop_t VOP_VFCVT_XU_F      = 8'd125;
    localparam vop_t VOP_VFCVT_X_F       = 8'd126;
    localparam vop_t VOP_VFCVT_RTZ_XU_F  = 8'd127;
    localparam vop_t VOP_VFCVT_RTZ_X_F   = 8'd128;
    localparam vop_t VOP_VFCVT_F_XU      = 8'd129;
    localparam vop_t VOP_VFCVT_F_X       = 8'd130;
    localparam vop_t VOP_VFWCVT_XU_F     = 8'd131;
    localparam vop_t VOP_VFWCVT_X_F      = 8'd132;
    localparam vop_t VOP_VFWCVT_RTZ_XU_F = 8'd133;
    localparam vop_t VOP_VFWCVT_RTZ_X_F  = 8'd134;
    localparam vop_t VOP_VFWCVT_F_XU     = 8'd135;
    localparam vop_t VOP_VFWCVT_F_X      = 8'd136;
    localparam vop_t VOP_VFWCVT_F_F      = 8'd137;
    localparam vop_t VOP_VFNCVT_XU_F     = 8'd138;
    localparam vop_t VOP_VFNCVT_X_F      = 8'd139;
    localparam vop_t VOP_VFNCVT_RTZ_XU_F = 8'd140;
    localparam vop_t VOP_VFNCVT_RTZ_X_F  = 8'd141;
    localparam vop_t VOP_VFNCVT_F_XU     = 8'd142;
    localparam vop_t VOP_VFNCVT_F_X      = 8'd143;
    localparam vop_t VOP_VFNCVT_F_F      = 8'd144;
    localparam vop_t VOP_VFNCVT_ROD_F_F  = 8'd145;

    // reductions (14)
    localparam vop_t VOP_VREDSUM         = 8'd146;
    localparam vop_t VOP_VREDMAXU        = 8'd147;
    localparam vop_t VOP_VREDMAX         = 8'd148;
    localparam vop_t VOP_VREDMINU        = 8'd149;
    localparam vop_t VOP_VREDMIN         = 8'd150;
    localparam vop_t VOP_VREDAND         = 8'd151;
    localparam vop_t VOP_VREDOR          = 8'd152;
    localparam vop_t VOP_VREDXOR         = 8'd153;
    localparam vop_t VOP_VWREDSUMU       = 8'd154;
    localparam vop_t VOP_VWREDSUM        = 8'd155;
    localparam vop_t VOP_VFREDOSUM       = 8'd156;
    localparam vop_t VOP_VFREDUSUM       = 8'd157;
    localparam vop_t VOP_VFREDMAX        = 8'd158;
    localparam vop_t VOP_VFREDMIN        = 8'd159;
    localparam vop_t VOP_VFWREDOSUM      = 8'd160;
    localparam vop_t VOP_VFWREDUSUM      = 8'd161;

    // mask (15)
    localparam vop_t VOP_VMAND           = 8'd162;
    localparam vop_t VOP_VMNAND          = 8'd163;
    localparam vop_t VOP_VMANDN          = 8'd164;
    localparam vop_t VOP_VMXOR           = 8'd165;
    localparam vop_t VOP_VMOR            = 8'd166;
    localparam vop_t VOP_VMNOR           = 8'd167;
    localparam vop_t VOP_VMORN           = 8'd168;
    localparam vop_t VOP_VMXNOR          = 8'd169;
    localparam vop_t VOP_VCPOP           = 8'd170;
    localparam vop_t VOP_VFIRST          = 8'd171;
    localparam vop_t VOP_VMSBF           = 8'd172;
    localparam vop_t VOP_VMSIF           = 8'd173;
    localparam vop_t VOP_VMSOF           = 8'd174;
    localparam vop_t VOP_VIOTA           = 8'd175;
    localparam vop_t VOP_VID             = 8'd176;

    // permutation (16)
    localparam vop_t VOP_VMV_X_S         = 8'd177;
    localparam vop_t VOP_VMV_S_X         = 8'd178;
    localparam vop_t VOP_VFMV_F_S        = 8'd179;
    localparam vop_t VOP_VFMV_S_F        = 8'd180;
    localparam vop_t VOP_VSLIDEUP        = 8'd181;
    localparam vop_t VOP_VSLIDEDOWN      = 8'd182;
    localparam vop_t VOP_VSLIDE1UP       = 8'd183;
    localparam vop_t VOP_VSLIDE1DOWN     = 8'd184;
    localparam vop_t VOP_VFSLIDE1UP      = 8'd185;
    localparam vop_t VOP_VFSLIDE1DOWN    = 8'd186;
    localparam vop_t VOP_VRGATHER        = 8'd187;
    localparam vop_t VOP_VRGATHEREI16    = 8'd188;
    localparam vop_t VOP_VCOMPRESS       = 8'd189;
    localparam vop_t VOP_VMVNR           = 8'd190;

    localparam int   NUM_VOPS            = 191;

    // ------------------------------------------------------------
    //  Per-operation attributes
    // ------------------------------------------------------------

    typedef struct packed {
        vunit_t  unit;

        // instruction class (Naming.md section 3, plus the vector-only ones)
        logic    is_arithmetic;
        logic    is_logic;
        logic    is_shift;
        logic    is_compare;
        logic    is_minmax;
        logic    is_mul;
        logic    is_div;
        logic    is_fp;
        logic    is_reduction;
        logic    is_permutation;
        logic    is_mask;
        logic    is_move;
        logic    is_fixed_point;
        logic    is_widening;          // vd is 2*SEW
        logic    is_narrowing;         // vs2 is 2*SEW, vd is SEW
        logic    is_load;
        logic    is_store;
        logic    is_config;
        logic    is_csr;

        // element widths for the op's main form (the decoder adjusts per form)
        vwidth_t vd_width;
        vwidth_t vs2_width;
        vwidth_t vs1_width;

        logic    vs2_signed;           // vs2 elements are signed
        logic    vs1_signed;           // vs1 elements / the scalar operand are signed
        logic    imm_unsigned;         // .vi immediate is uimm5 (shifts, slides, gather), else simm5
        logic    vd_is_source;         // old vd is an operand: multiply-add family
        logic    vd_no_overlap;        // vd may never overlap vs2 (or vs1 when read)
        logic    uses_vxrm;            // fixed-point rounding mode
        logic    writes_vxsat;         // can saturate
        logic    needs_vstart_zero;    // illegal if vstart != 0
    } vop_info_t;

    function automatic vop_info_t vop_info (input vop_t op);
        vop_info_t info;
        info = '0;
        unique case (op)
            VOP_NONE            : info = '{unit: UNIT_NONE, default: '0};
            VOP_VSETVLI         : info = '{unit: UNIT_CFG, is_config: 1'b1, default: '0};
            VOP_VSETIVLI        : info = '{unit: UNIT_CFG, is_config: 1'b1, default: '0};
            VOP_VSETVL          : info = '{unit: UNIT_CFG, is_config: 1'b1, default: '0};
            VOP_CSRRW           : info = '{unit: UNIT_CSR, is_csr: 1'b1, default: '0};
            VOP_CSRRS           : info = '{unit: UNIT_CSR, is_csr: 1'b1, default: '0};
            VOP_CSRRC           : info = '{unit: UNIT_CSR, is_csr: 1'b1, default: '0};
            VOP_VLE             : info = '{unit: UNIT_LSU, is_load: 1'b1, default: '0};
            VOP_VLEFF           : info = '{unit: UNIT_LSU, is_load: 1'b1, default: '0};
            VOP_VLM             : info = '{unit: UNIT_LSU, is_load: 1'b1, default: '0};
            VOP_VLR             : info = '{unit: UNIT_LSU, is_load: 1'b1, default: '0};
            VOP_VLSE            : info = '{unit: UNIT_LSU, is_load: 1'b1, default: '0};
            VOP_VLUXEI          : info = '{unit: UNIT_LSU, is_load: 1'b1, default: '0};
            VOP_VLOXEI          : info = '{unit: UNIT_LSU, is_load: 1'b1, default: '0};
            VOP_VSE             : info = '{unit: UNIT_LSU, is_store: 1'b1, default: '0};
            VOP_VSM             : info = '{unit: UNIT_LSU, is_store: 1'b1, default: '0};
            VOP_VSR             : info = '{unit: UNIT_LSU, is_store: 1'b1, default: '0};
            VOP_VSSE            : info = '{unit: UNIT_LSU, is_store: 1'b1, default: '0};
            VOP_VSUXEI          : info = '{unit: UNIT_LSU, is_store: 1'b1, default: '0};
            VOP_VSOXEI          : info = '{unit: UNIT_LSU, is_store: 1'b1, default: '0};
            VOP_VADD            : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, default: '0};
            VOP_VSUB            : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, default: '0};
            VOP_VRSUB           : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, default: '0};
            VOP_VWADDU          : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VWADD           : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VWSUBU          : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VWSUB           : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VZEXT           : info = '{unit: UNIT_INT, is_move: 1'b1, default: '0};
            VOP_VSEXT           : info = '{unit: UNIT_INT, is_move: 1'b1, vs2_signed: 1'b1, default: '0};
            VOP_VADC            : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, default: '0};
            VOP_VMADC           : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VSBC            : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, default: '0};
            VOP_VMSBC           : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VAND            : info = '{unit: UNIT_INT, is_logic: 1'b1, default: '0};
            VOP_VOR             : info = '{unit: UNIT_INT, is_logic: 1'b1, default: '0};
            VOP_VXOR            : info = '{unit: UNIT_INT, is_logic: 1'b1, default: '0};
            VOP_VSLL            : info = '{unit: UNIT_INT, is_shift: 1'b1, imm_unsigned: 1'b1, default: '0};
            VOP_VSRL            : info = '{unit: UNIT_INT, is_shift: 1'b1, imm_unsigned: 1'b1, default: '0};
            VOP_VSRA            : info = '{unit: UNIT_INT, is_shift: 1'b1, imm_unsigned: 1'b1, vs2_signed: 1'b1, default: '0};
            VOP_VNSRL           : info = '{unit: UNIT_INT, is_shift: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, imm_unsigned: 1'b1, default: '0};
            VOP_VNSRA           : info = '{unit: UNIT_INT, is_shift: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, imm_unsigned: 1'b1, vs2_signed: 1'b1, default: '0};
            VOP_VMSEQ           : info = '{unit: UNIT_INT, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMSNE           : info = '{unit: UNIT_INT, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMSLTU          : info = '{unit: UNIT_INT, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMSLT           : info = '{unit: UNIT_INT, is_compare: 1'b1, vd_width: EW_MASK, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VMSLEU          : info = '{unit: UNIT_INT, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMSLE           : info = '{unit: UNIT_INT, is_compare: 1'b1, vd_width: EW_MASK, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VMSGTU          : info = '{unit: UNIT_INT, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMSGT           : info = '{unit: UNIT_INT, is_compare: 1'b1, vd_width: EW_MASK, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VMINU           : info = '{unit: UNIT_INT, is_minmax: 1'b1, default: '0};
            VOP_VMIN            : info = '{unit: UNIT_INT, is_minmax: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VMAXU           : info = '{unit: UNIT_INT, is_minmax: 1'b1, default: '0};
            VOP_VMAX            : info = '{unit: UNIT_INT, is_minmax: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VMUL            : info = '{unit: UNIT_MUL, is_mul: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VMULH           : info = '{unit: UNIT_MUL, is_mul: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VMULHU          : info = '{unit: UNIT_MUL, is_mul: 1'b1, default: '0};
            VOP_VMULHSU         : info = '{unit: UNIT_MUL, is_mul: 1'b1, vs2_signed: 1'b1, default: '0};
            VOP_VDIVU           : info = '{unit: UNIT_DIV, is_div: 1'b1, default: '0};
            VOP_VDIV            : info = '{unit: UNIT_DIV, is_div: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VREMU           : info = '{unit: UNIT_DIV, is_div: 1'b1, default: '0};
            VOP_VREM            : info = '{unit: UNIT_DIV, is_div: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VWMULU          : info = '{unit: UNIT_MUL, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VWMULSU         : info = '{unit: UNIT_MUL, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs2_signed: 1'b1, default: '0};
            VOP_VWMUL           : info = '{unit: UNIT_MUL, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs2_signed: 1'b1, vs1_signed: 1'b1, default: '0};
            VOP_VMACC           : info = '{unit: UNIT_MUL, is_mul: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VNMSAC          : info = '{unit: UNIT_MUL, is_mul: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VMADD           : info = '{unit: UNIT_MUL, is_mul: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VNMSUB          : info = '{unit: UNIT_MUL, is_mul: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VWMACCU         : info = '{unit: UNIT_MUL, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vd_is_source: 1'b1, default: '0};
            VOP_VWMACC          : info = '{unit: UNIT_MUL, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs2_signed: 1'b1, vs1_signed: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VWMACCSU        : info = '{unit: UNIT_MUL, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs1_signed: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VWMACCUS        : info = '{unit: UNIT_MUL, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs2_signed: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VMERGE          : info = '{unit: UNIT_INT, is_move: 1'b1, default: '0};
            VOP_VMV_V           : info = '{unit: UNIT_INT, is_move: 1'b1, default: '0};
            VOP_VSADDU          : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_fixed_point: 1'b1, writes_vxsat: 1'b1, default: '0};
            VOP_VSADD           : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_fixed_point: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, writes_vxsat: 1'b1, default: '0};
            VOP_VSSUBU          : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_fixed_point: 1'b1, writes_vxsat: 1'b1, default: '0};
            VOP_VSSUB           : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_fixed_point: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, writes_vxsat: 1'b1, default: '0};
            VOP_VAADDU          : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_fixed_point: 1'b1, uses_vxrm: 1'b1, default: '0};
            VOP_VAADD           : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_fixed_point: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, uses_vxrm: 1'b1, default: '0};
            VOP_VASUBU          : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_fixed_point: 1'b1, uses_vxrm: 1'b1, default: '0};
            VOP_VASUB           : info = '{unit: UNIT_INT, is_arithmetic: 1'b1, is_fixed_point: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, uses_vxrm: 1'b1, default: '0};
            VOP_VSMUL           : info = '{unit: UNIT_MUL, is_mul: 1'b1, is_fixed_point: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, uses_vxrm: 1'b1, writes_vxsat: 1'b1, default: '0};
            VOP_VSSRL           : info = '{unit: UNIT_INT, is_shift: 1'b1, is_fixed_point: 1'b1, imm_unsigned: 1'b1, uses_vxrm: 1'b1, default: '0};
            VOP_VSSRA           : info = '{unit: UNIT_INT, is_shift: 1'b1, is_fixed_point: 1'b1, imm_unsigned: 1'b1, vs2_signed: 1'b1, uses_vxrm: 1'b1, default: '0};
            VOP_VNCLIPU         : info = '{unit: UNIT_INT, is_shift: 1'b1, is_fixed_point: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, imm_unsigned: 1'b1, uses_vxrm: 1'b1, writes_vxsat: 1'b1, default: '0};
            VOP_VNCLIP          : info = '{unit: UNIT_INT, is_shift: 1'b1, is_fixed_point: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, imm_unsigned: 1'b1, vs2_signed: 1'b1, uses_vxrm: 1'b1, writes_vxsat: 1'b1, default: '0};
            VOP_VFADD           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_arithmetic: 1'b1, default: '0};
            VOP_VFSUB           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_arithmetic: 1'b1, default: '0};
            VOP_VFRSUB          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_arithmetic: 1'b1, default: '0};
            VOP_VFWADD          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_arithmetic: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFWSUB          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_arithmetic: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFMUL           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, default: '0};
            VOP_VFDIV           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_div: 1'b1, default: '0};
            VOP_VFRDIV          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_div: 1'b1, default: '0};
            VOP_VFWMUL          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFMACC          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VFNMACC         : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VFMSAC          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VFNMSAC         : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VFMADD          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VFNMADD         : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VFMSUB          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VFNMSUB         : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, vd_is_source: 1'b1, default: '0};
            VOP_VFWMACC         : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vd_is_source: 1'b1, default: '0};
            VOP_VFWNMACC        : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vd_is_source: 1'b1, default: '0};
            VOP_VFWMSAC         : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vd_is_source: 1'b1, default: '0};
            VOP_VFWNMSAC        : info = '{unit: UNIT_FP, is_fp: 1'b1, is_mul: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vd_is_source: 1'b1, default: '0};
            VOP_VFSQRT          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_div: 1'b1, default: '0};
            VOP_VFRSQRT7        : info = '{unit: UNIT_FP, is_fp: 1'b1, default: '0};
            VOP_VFREC7          : info = '{unit: UNIT_FP, is_fp: 1'b1, default: '0};
            VOP_VFMIN           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_minmax: 1'b1, default: '0};
            VOP_VFMAX           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_minmax: 1'b1, default: '0};
            VOP_VFSGNJ          : info = '{unit: UNIT_FP, is_fp: 1'b1, is_logic: 1'b1, default: '0};
            VOP_VFSGNJN         : info = '{unit: UNIT_FP, is_fp: 1'b1, is_logic: 1'b1, default: '0};
            VOP_VFSGNJX         : info = '{unit: UNIT_FP, is_fp: 1'b1, is_logic: 1'b1, default: '0};
            VOP_VMFEQ           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMFNE           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMFLT           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMFLE           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMFGT           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VMFGE           : info = '{unit: UNIT_FP, is_fp: 1'b1, is_compare: 1'b1, vd_width: EW_MASK, default: '0};
            VOP_VFCLASS         : info = '{unit: UNIT_FP, is_fp: 1'b1, default: '0};
            VOP_VFMERGE         : info = '{unit: UNIT_INT, is_fp: 1'b1, is_move: 1'b1, default: '0};
            VOP_VFMV_V          : info = '{unit: UNIT_INT, is_fp: 1'b1, is_move: 1'b1, default: '0};
            VOP_VFCVT_XU_F      : info = '{unit: UNIT_FP, is_fp: 1'b1, default: '0};
            VOP_VFCVT_X_F       : info = '{unit: UNIT_FP, is_fp: 1'b1, default: '0};
            VOP_VFCVT_RTZ_XU_F  : info = '{unit: UNIT_FP, is_fp: 1'b1, default: '0};
            VOP_VFCVT_RTZ_X_F   : info = '{unit: UNIT_FP, is_fp: 1'b1, default: '0};
            VOP_VFCVT_F_XU      : info = '{unit: UNIT_FP, is_fp: 1'b1, default: '0};
            VOP_VFCVT_F_X       : info = '{unit: UNIT_FP, is_fp: 1'b1, default: '0};
            VOP_VFWCVT_XU_F     : info = '{unit: UNIT_FP, is_fp: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFWCVT_X_F      : info = '{unit: UNIT_FP, is_fp: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFWCVT_RTZ_XU_F : info = '{unit: UNIT_FP, is_fp: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFWCVT_RTZ_X_F  : info = '{unit: UNIT_FP, is_fp: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFWCVT_F_XU     : info = '{unit: UNIT_FP, is_fp: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFWCVT_F_X      : info = '{unit: UNIT_FP, is_fp: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFWCVT_F_F      : info = '{unit: UNIT_FP, is_fp: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, default: '0};
            VOP_VFNCVT_XU_F     : info = '{unit: UNIT_FP, is_fp: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, default: '0};
            VOP_VFNCVT_X_F      : info = '{unit: UNIT_FP, is_fp: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, default: '0};
            VOP_VFNCVT_RTZ_XU_F : info = '{unit: UNIT_FP, is_fp: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, default: '0};
            VOP_VFNCVT_RTZ_X_F  : info = '{unit: UNIT_FP, is_fp: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, default: '0};
            VOP_VFNCVT_F_XU     : info = '{unit: UNIT_FP, is_fp: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, default: '0};
            VOP_VFNCVT_F_X      : info = '{unit: UNIT_FP, is_fp: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, default: '0};
            VOP_VFNCVT_F_F      : info = '{unit: UNIT_FP, is_fp: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, default: '0};
            VOP_VFNCVT_ROD_F_F  : info = '{unit: UNIT_FP, is_fp: 1'b1, is_narrowing: 1'b1, vs2_width: EW_2SEW, default: '0};
            VOP_VREDSUM         : info = '{unit: UNIT_RED, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VREDMAXU        : info = '{unit: UNIT_RED, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VREDMAX         : info = '{unit: UNIT_RED, is_reduction: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VREDMINU        : info = '{unit: UNIT_RED, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VREDMIN         : info = '{unit: UNIT_RED, is_reduction: 1'b1, vs2_signed: 1'b1, vs1_signed: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VREDAND         : info = '{unit: UNIT_RED, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VREDOR          : info = '{unit: UNIT_RED, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VREDXOR         : info = '{unit: UNIT_RED, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VWREDSUMU       : info = '{unit: UNIT_RED, is_reduction: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs1_width: EW_2SEW, needs_vstart_zero: 1'b1, default: '0};
            VOP_VWREDSUM        : info = '{unit: UNIT_RED, is_reduction: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs1_width: EW_2SEW, vs2_signed: 1'b1, vs1_signed: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VFREDOSUM       : info = '{unit: UNIT_FP, is_fp: 1'b1, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VFREDUSUM       : info = '{unit: UNIT_FP, is_fp: 1'b1, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VFREDMAX        : info = '{unit: UNIT_FP, is_fp: 1'b1, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VFREDMIN        : info = '{unit: UNIT_FP, is_fp: 1'b1, is_reduction: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VFWREDOSUM      : info = '{unit: UNIT_FP, is_fp: 1'b1, is_reduction: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs1_width: EW_2SEW, needs_vstart_zero: 1'b1, default: '0};
            VOP_VFWREDUSUM      : info = '{unit: UNIT_FP, is_fp: 1'b1, is_reduction: 1'b1, is_widening: 1'b1, vd_width: EW_2SEW, vs1_width: EW_2SEW, needs_vstart_zero: 1'b1, default: '0};
            VOP_VMAND           : info = '{unit: UNIT_MASK, is_mask: 1'b1, is_logic: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vs1_width: EW_MASK, default: '0};
            VOP_VMNAND          : info = '{unit: UNIT_MASK, is_mask: 1'b1, is_logic: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vs1_width: EW_MASK, default: '0};
            VOP_VMANDN          : info = '{unit: UNIT_MASK, is_mask: 1'b1, is_logic: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vs1_width: EW_MASK, default: '0};
            VOP_VMXOR           : info = '{unit: UNIT_MASK, is_mask: 1'b1, is_logic: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vs1_width: EW_MASK, default: '0};
            VOP_VMOR            : info = '{unit: UNIT_MASK, is_mask: 1'b1, is_logic: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vs1_width: EW_MASK, default: '0};
            VOP_VMNOR           : info = '{unit: UNIT_MASK, is_mask: 1'b1, is_logic: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vs1_width: EW_MASK, default: '0};
            VOP_VMORN           : info = '{unit: UNIT_MASK, is_mask: 1'b1, is_logic: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vs1_width: EW_MASK, default: '0};
            VOP_VMXNOR          : info = '{unit: UNIT_MASK, is_mask: 1'b1, is_logic: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vs1_width: EW_MASK, default: '0};
            VOP_VCPOP           : info = '{unit: UNIT_MASK, is_mask: 1'b1, vs2_width: EW_MASK, needs_vstart_zero: 1'b1, default: '0};
            VOP_VFIRST          : info = '{unit: UNIT_MASK, is_mask: 1'b1, vs2_width: EW_MASK, needs_vstart_zero: 1'b1, default: '0};
            VOP_VMSBF           : info = '{unit: UNIT_MASK, is_mask: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vd_no_overlap: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VMSIF           : info = '{unit: UNIT_MASK, is_mask: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vd_no_overlap: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VMSOF           : info = '{unit: UNIT_MASK, is_mask: 1'b1, vd_width: EW_MASK, vs2_width: EW_MASK, vd_no_overlap: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VIOTA           : info = '{unit: UNIT_MASK, is_mask: 1'b1, vs2_width: EW_MASK, vd_no_overlap: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VID             : info = '{unit: UNIT_MASK, is_mask: 1'b1, default: '0};
            VOP_VMV_X_S         : info = '{unit: UNIT_PERM, is_permutation: 1'b1, default: '0};
            VOP_VMV_S_X         : info = '{unit: UNIT_PERM, is_permutation: 1'b1, default: '0};
            VOP_VFMV_F_S        : info = '{unit: UNIT_PERM, is_fp: 1'b1, is_permutation: 1'b1, default: '0};
            VOP_VFMV_S_F        : info = '{unit: UNIT_PERM, is_fp: 1'b1, is_permutation: 1'b1, default: '0};
            VOP_VSLIDEUP        : info = '{unit: UNIT_PERM, is_permutation: 1'b1, imm_unsigned: 1'b1, vd_no_overlap: 1'b1, default: '0};
            VOP_VSLIDEDOWN      : info = '{unit: UNIT_PERM, is_permutation: 1'b1, imm_unsigned: 1'b1, default: '0};
            VOP_VSLIDE1UP       : info = '{unit: UNIT_PERM, is_permutation: 1'b1, vd_no_overlap: 1'b1, default: '0};
            VOP_VSLIDE1DOWN     : info = '{unit: UNIT_PERM, is_permutation: 1'b1, default: '0};
            VOP_VFSLIDE1UP      : info = '{unit: UNIT_PERM, is_fp: 1'b1, is_permutation: 1'b1, vd_no_overlap: 1'b1, default: '0};
            VOP_VFSLIDE1DOWN    : info = '{unit: UNIT_PERM, is_fp: 1'b1, is_permutation: 1'b1, default: '0};
            VOP_VRGATHER        : info = '{unit: UNIT_PERM, is_permutation: 1'b1, imm_unsigned: 1'b1, vd_no_overlap: 1'b1, default: '0};
            VOP_VRGATHEREI16    : info = '{unit: UNIT_PERM, is_permutation: 1'b1, vs1_width: EW_16, vd_no_overlap: 1'b1, default: '0};
            VOP_VCOMPRESS       : info = '{unit: UNIT_PERM, is_permutation: 1'b1, vs1_width: EW_MASK, vd_no_overlap: 1'b1, needs_vstart_zero: 1'b1, default: '0};
            VOP_VMVNR           : info = '{unit: UNIT_PERM, is_permutation: 1'b1, default: '0};
            default             : info = '0;
        endcase
        return info;
    endfunction

    // ------------------------------------------------------------
    //  Decoder output
    // ------------------------------------------------------------

    typedef struct packed {
        // legality
        logic            is_vector;          // belongs to the vector extension (OP-V, vector load/store, vector CSR)
        logic            illegal;            // is_vector && (reserved_encoding || reserved_operands || unsupported)
        logic            reserved_encoding;  // bit pattern the spec reserves
        logic            reserved_operands;  // register numbers the spec reserves (vtype-independent rules only)
        logic            unsupported;        // valid RVV, but outside this configuration (ELEN / XLEN / FP)

        // what it is
        vop_t            op;
        vform_t          form;
        vunit_t          unit;

        // class
        logic            is_arithmetic;
        logic            is_logic;
        logic            is_shift;
        logic            is_compare;
        logic            is_minmax;
        logic            is_mul;
        logic            is_div;
        logic            is_fp;
        logic            is_reduction;
        logic            is_permutation;
        logic            is_mask;
        logic            is_move;
        logic            is_fixed_point;
        logic            is_widening;
        logic            is_narrowing;
        logic            is_load;
        logic            is_store;
        logic            is_config;
        logic            is_csr;

        // register specifiers (raw fields; see the *_read / *_write flags)
        logic [4:0]      vd;
        logic [4:0]      vs1;
        logic [4:0]      vs2;
        logic [4:0]      vs3;                // = vd field: store data or multiply-add accumulator
        logic [4:0]      rd;
        logic [4:0]      rs1;
        logic [4:0]      rs2;
        logic            vm;                 // 1 = unmasked

        // operand usage
        vscalar_t        scalar_src;
        logic [XLEN-1:0] imm;
        logic            vs1_read;
        logic            vs2_read;
        logic            vs3_read;
        logic            v0_read;
        logic            rs1_read;
        logic            rs2_read;
        logic            vd_write;
        logic            rd_write;
        logic            fd_write;

        // element widths (EW_NONE when the operand isn't used)
        vwidth_t         vd_width;
        vwidth_t         vs1_width;
        vwidth_t         vs2_width;
        vwidth_t         vs3_width;

        logic            vs2_signed;
        logic            vs1_signed;
        logic            uses_vxrm;
        logic            writes_vxsat;
        logic            needs_vstart_zero;

        // whole-register ops: number of registers (1, 2, 4, 8), else 0
        logic [3:0]      nr;

        // loads / stores
        logic [1:0]      mem_mode;           // MEM_*
        logic [1:0]      mem_umop;           // UMOP_*, unit-stride only
        logic [1:0]      mem_eew;            // log2(EEW / 8) from the width field
        logic [2:0]      nf;                 // fields - 1 (segments), or registers - 1 (whole register)

        // configuration
        logic [10:0]     vtypei;             // zimm of vsetvli / vsetivli (vsetivli only uses [9:0])

        // vector CSR access
        logic [11:0]     csr_addr;
        logic            csr_read;           // reads the CSR (side effects)
        logic            csr_write;          // writes the CSR
    } vdecode_t;

`ifndef SYNTHESIS
    // ------------------------------------------------------------
    //  Names, for testbenches and waveform labels
    // ------------------------------------------------------------

    function automatic string vop_name (input vop_t op);
        case (op)
            VOP_NONE            : return "none";
            VOP_VSETVLI         : return "vsetvli";
            VOP_VSETIVLI        : return "vsetivli";
            VOP_VSETVL          : return "vsetvl";
            VOP_CSRRW           : return "csrrw";
            VOP_CSRRS           : return "csrrs";
            VOP_CSRRC           : return "csrrc";
            VOP_VLE             : return "vle";
            VOP_VLEFF           : return "vleff";
            VOP_VLM             : return "vlm";
            VOP_VLR             : return "vlr";
            VOP_VLSE            : return "vlse";
            VOP_VLUXEI          : return "vluxei";
            VOP_VLOXEI          : return "vloxei";
            VOP_VSE             : return "vse";
            VOP_VSM             : return "vsm";
            VOP_VSR             : return "vsr";
            VOP_VSSE            : return "vsse";
            VOP_VSUXEI          : return "vsuxei";
            VOP_VSOXEI          : return "vsoxei";
            VOP_VADD            : return "vadd";
            VOP_VSUB            : return "vsub";
            VOP_VRSUB           : return "vrsub";
            VOP_VWADDU          : return "vwaddu";
            VOP_VWADD           : return "vwadd";
            VOP_VWSUBU          : return "vwsubu";
            VOP_VWSUB           : return "vwsub";
            VOP_VZEXT           : return "vzext";
            VOP_VSEXT           : return "vsext";
            VOP_VADC            : return "vadc";
            VOP_VMADC           : return "vmadc";
            VOP_VSBC            : return "vsbc";
            VOP_VMSBC           : return "vmsbc";
            VOP_VAND            : return "vand";
            VOP_VOR             : return "vor";
            VOP_VXOR            : return "vxor";
            VOP_VSLL            : return "vsll";
            VOP_VSRL            : return "vsrl";
            VOP_VSRA            : return "vsra";
            VOP_VNSRL           : return "vnsrl";
            VOP_VNSRA           : return "vnsra";
            VOP_VMSEQ           : return "vmseq";
            VOP_VMSNE           : return "vmsne";
            VOP_VMSLTU          : return "vmsltu";
            VOP_VMSLT           : return "vmslt";
            VOP_VMSLEU          : return "vmsleu";
            VOP_VMSLE           : return "vmsle";
            VOP_VMSGTU          : return "vmsgtu";
            VOP_VMSGT           : return "vmsgt";
            VOP_VMINU           : return "vminu";
            VOP_VMIN            : return "vmin";
            VOP_VMAXU           : return "vmaxu";
            VOP_VMAX            : return "vmax";
            VOP_VMUL            : return "vmul";
            VOP_VMULH           : return "vmulh";
            VOP_VMULHU          : return "vmulhu";
            VOP_VMULHSU         : return "vmulhsu";
            VOP_VDIVU           : return "vdivu";
            VOP_VDIV            : return "vdiv";
            VOP_VREMU           : return "vremu";
            VOP_VREM            : return "vrem";
            VOP_VWMULU          : return "vwmulu";
            VOP_VWMULSU         : return "vwmulsu";
            VOP_VWMUL           : return "vwmul";
            VOP_VMACC           : return "vmacc";
            VOP_VNMSAC          : return "vnmsac";
            VOP_VMADD           : return "vmadd";
            VOP_VNMSUB          : return "vnmsub";
            VOP_VWMACCU         : return "vwmaccu";
            VOP_VWMACC          : return "vwmacc";
            VOP_VWMACCSU        : return "vwmaccsu";
            VOP_VWMACCUS        : return "vwmaccus";
            VOP_VMERGE          : return "vmerge";
            VOP_VMV_V           : return "vmv_v";
            VOP_VSADDU          : return "vsaddu";
            VOP_VSADD           : return "vsadd";
            VOP_VSSUBU          : return "vssubu";
            VOP_VSSUB           : return "vssub";
            VOP_VAADDU          : return "vaaddu";
            VOP_VAADD           : return "vaadd";
            VOP_VASUBU          : return "vasubu";
            VOP_VASUB           : return "vasub";
            VOP_VSMUL           : return "vsmul";
            VOP_VSSRL           : return "vssrl";
            VOP_VSSRA           : return "vssra";
            VOP_VNCLIPU         : return "vnclipu";
            VOP_VNCLIP          : return "vnclip";
            VOP_VFADD           : return "vfadd";
            VOP_VFSUB           : return "vfsub";
            VOP_VFRSUB          : return "vfrsub";
            VOP_VFWADD          : return "vfwadd";
            VOP_VFWSUB          : return "vfwsub";
            VOP_VFMUL           : return "vfmul";
            VOP_VFDIV           : return "vfdiv";
            VOP_VFRDIV          : return "vfrdiv";
            VOP_VFWMUL          : return "vfwmul";
            VOP_VFMACC          : return "vfmacc";
            VOP_VFNMACC         : return "vfnmacc";
            VOP_VFMSAC          : return "vfmsac";
            VOP_VFNMSAC         : return "vfnmsac";
            VOP_VFMADD          : return "vfmadd";
            VOP_VFNMADD         : return "vfnmadd";
            VOP_VFMSUB          : return "vfmsub";
            VOP_VFNMSUB         : return "vfnmsub";
            VOP_VFWMACC         : return "vfwmacc";
            VOP_VFWNMACC        : return "vfwnmacc";
            VOP_VFWMSAC         : return "vfwmsac";
            VOP_VFWNMSAC        : return "vfwnmsac";
            VOP_VFSQRT          : return "vfsqrt";
            VOP_VFRSQRT7        : return "vfrsqrt7";
            VOP_VFREC7          : return "vfrec7";
            VOP_VFMIN           : return "vfmin";
            VOP_VFMAX           : return "vfmax";
            VOP_VFSGNJ          : return "vfsgnj";
            VOP_VFSGNJN         : return "vfsgnjn";
            VOP_VFSGNJX         : return "vfsgnjx";
            VOP_VMFEQ           : return "vmfeq";
            VOP_VMFNE           : return "vmfne";
            VOP_VMFLT           : return "vmflt";
            VOP_VMFLE           : return "vmfle";
            VOP_VMFGT           : return "vmfgt";
            VOP_VMFGE           : return "vmfge";
            VOP_VFCLASS         : return "vfclass";
            VOP_VFMERGE         : return "vfmerge";
            VOP_VFMV_V          : return "vfmv_v";
            VOP_VFCVT_XU_F      : return "vfcvt_xu_f";
            VOP_VFCVT_X_F       : return "vfcvt_x_f";
            VOP_VFCVT_RTZ_XU_F  : return "vfcvt_rtz_xu_f";
            VOP_VFCVT_RTZ_X_F   : return "vfcvt_rtz_x_f";
            VOP_VFCVT_F_XU      : return "vfcvt_f_xu";
            VOP_VFCVT_F_X       : return "vfcvt_f_x";
            VOP_VFWCVT_XU_F     : return "vfwcvt_xu_f";
            VOP_VFWCVT_X_F      : return "vfwcvt_x_f";
            VOP_VFWCVT_RTZ_XU_F : return "vfwcvt_rtz_xu_f";
            VOP_VFWCVT_RTZ_X_F  : return "vfwcvt_rtz_x_f";
            VOP_VFWCVT_F_XU     : return "vfwcvt_f_xu";
            VOP_VFWCVT_F_X      : return "vfwcvt_f_x";
            VOP_VFWCVT_F_F      : return "vfwcvt_f_f";
            VOP_VFNCVT_XU_F     : return "vfncvt_xu_f";
            VOP_VFNCVT_X_F      : return "vfncvt_x_f";
            VOP_VFNCVT_RTZ_XU_F : return "vfncvt_rtz_xu_f";
            VOP_VFNCVT_RTZ_X_F  : return "vfncvt_rtz_x_f";
            VOP_VFNCVT_F_XU     : return "vfncvt_f_xu";
            VOP_VFNCVT_F_X      : return "vfncvt_f_x";
            VOP_VFNCVT_F_F      : return "vfncvt_f_f";
            VOP_VFNCVT_ROD_F_F  : return "vfncvt_rod_f_f";
            VOP_VREDSUM         : return "vredsum";
            VOP_VREDMAXU        : return "vredmaxu";
            VOP_VREDMAX         : return "vredmax";
            VOP_VREDMINU        : return "vredminu";
            VOP_VREDMIN         : return "vredmin";
            VOP_VREDAND         : return "vredand";
            VOP_VREDOR          : return "vredor";
            VOP_VREDXOR         : return "vredxor";
            VOP_VWREDSUMU       : return "vwredsumu";
            VOP_VWREDSUM        : return "vwredsum";
            VOP_VFREDOSUM       : return "vfredosum";
            VOP_VFREDUSUM       : return "vfredusum";
            VOP_VFREDMAX        : return "vfredmax";
            VOP_VFREDMIN        : return "vfredmin";
            VOP_VFWREDOSUM      : return "vfwredosum";
            VOP_VFWREDUSUM      : return "vfwredusum";
            VOP_VMAND           : return "vmand";
            VOP_VMNAND          : return "vmnand";
            VOP_VMANDN          : return "vmandn";
            VOP_VMXOR           : return "vmxor";
            VOP_VMOR            : return "vmor";
            VOP_VMNOR           : return "vmnor";
            VOP_VMORN           : return "vmorn";
            VOP_VMXNOR          : return "vmxnor";
            VOP_VCPOP           : return "vcpop";
            VOP_VFIRST          : return "vfirst";
            VOP_VMSBF           : return "vmsbf";
            VOP_VMSIF           : return "vmsif";
            VOP_VMSOF           : return "vmsof";
            VOP_VIOTA           : return "viota";
            VOP_VID             : return "vid";
            VOP_VMV_X_S         : return "vmv_x_s";
            VOP_VMV_S_X         : return "vmv_s_x";
            VOP_VFMV_F_S        : return "vfmv_f_s";
            VOP_VFMV_S_F        : return "vfmv_s_f";
            VOP_VSLIDEUP        : return "vslideup";
            VOP_VSLIDEDOWN      : return "vslidedown";
            VOP_VSLIDE1UP       : return "vslide1up";
            VOP_VSLIDE1DOWN     : return "vslide1down";
            VOP_VFSLIDE1UP      : return "vfslide1up";
            VOP_VFSLIDE1DOWN    : return "vfslide1down";
            VOP_VRGATHER        : return "vrgather";
            VOP_VRGATHEREI16    : return "vrgatherei16";
            VOP_VCOMPRESS       : return "vcompress";
            VOP_VMVNR           : return "vmvnr";
            default             : return "?";
        endcase
    endfunction

    function automatic string vform_name (input vform_t form);
        case (form)
            FORM_NONE    : return "";
            FORM_VV      : return ".vv";
            FORM_VX      : return ".vx";
            FORM_VI      : return ".vi";
            FORM_VF      : return ".vf";
            FORM_WV      : return ".wv";
            FORM_WX      : return ".wx";
            FORM_WI      : return ".wi";
            FORM_WF      : return ".wf";
            FORM_VVM     : return ".vvm";
            FORM_VXM     : return ".vxm";
            FORM_VIM     : return ".vim";
            FORM_VFM     : return ".vfm";
            FORM_VS      : return ".vs";
            FORM_MM      : return ".mm";
            FORM_M       : return ".m";
            FORM_V       : return ".v";
            FORM_W       : return ".w";
            FORM_VF2     : return ".vf2";
            FORM_VF4     : return ".vf4";
            FORM_VF8     : return ".vf8";
            FORM_XS      : return ".x.s";
            FORM_SX      : return ".s.x";
            FORM_FS      : return ".f.s";
            FORM_SF      : return ".s.f";
            FORM_VM      : return ".vm";
            FORM_NR      : return ".v";
            FORM_MEM     : return "";
            FORM_CSR_REG : return "";
            FORM_CSR_IMM : return "i";
            default      : return ".?";
        endcase
    endfunction
`endif

endpackage
