module vector_decoder
    import vector_decode_pkg::*;
#(
    parameter int ELEN      = 32,
    parameter bit FP_ENABLE = 1'b0
)(
    input  logic [31:0] instruction,
    output vdecode_t    decoded
);

    // ------------------------------------------------------------
    //  Fields
    // ------------------------------------------------------------

    logic [6:0]  opcode;
    logic [2:0]  funct3;
    logic [4:0]  vd_field;
    logic [4:0]  vs1_field;
    logic [4:0]  vs2_field;
    logic        vm_bit;
    logic [2:0]  nf_field;
    logic        mew_field;
    logic [1:0]  mop_field;
    logic [11:0] csr_field;

    assign opcode    = instruction[6:0];
    assign vd_field  = instruction[11:7];
    assign funct3    = instruction[14:12];
    assign vs1_field = instruction[19:15];
    assign vs2_field = instruction[24:20];
    assign vm_bit    = instruction[25];
    assign mop_field = instruction[27:26];
    assign mew_field = instruction[28];
    assign nf_field  = instruction[31:29];
    assign csr_field = instruction[31:20];

    logic is_opv;
    logic is_load_store;
    logic is_csr_access;

    // ------------------------------------------------------------
    //  OP-V: one line per instruction
    // ------------------------------------------------------------

    vop_t   opv_op;
    vform_t opv_form;

    always_comb begin
        opv_op   = VOP_NONE;
        opv_form = FORM_NONE;

        unique casez (instruction[31:12])

                // OPIVV / OPIVX / OPIVI
                20'b000000_?_?????_?????_000 : begin opv_op = VOP_VADD;           opv_form = FORM_VV;  end  // vadd.vv
                20'b000000_?_?????_?????_100 : begin opv_op = VOP_VADD;           opv_form = FORM_VX;  end  // vadd.vx
                20'b000000_?_?????_?????_011 : begin opv_op = VOP_VADD;           opv_form = FORM_VI;  end  // vadd.vi
                20'b000010_?_?????_?????_000 : begin opv_op = VOP_VSUB;           opv_form = FORM_VV;  end  // vsub.vv
                20'b000010_?_?????_?????_100 : begin opv_op = VOP_VSUB;           opv_form = FORM_VX;  end  // vsub.vx
                20'b000011_?_?????_?????_100 : begin opv_op = VOP_VRSUB;          opv_form = FORM_VX;  end  // vrsub.vx
                20'b000011_?_?????_?????_011 : begin opv_op = VOP_VRSUB;          opv_form = FORM_VI;  end  // vrsub.vi
                20'b000100_?_?????_?????_000 : begin opv_op = VOP_VMINU;          opv_form = FORM_VV;  end  // vminu.vv
                20'b000100_?_?????_?????_100 : begin opv_op = VOP_VMINU;          opv_form = FORM_VX;  end  // vminu.vx
                20'b000101_?_?????_?????_000 : begin opv_op = VOP_VMIN;           opv_form = FORM_VV;  end  // vmin.vv
                20'b000101_?_?????_?????_100 : begin opv_op = VOP_VMIN;           opv_form = FORM_VX;  end  // vmin.vx
                20'b000110_?_?????_?????_000 : begin opv_op = VOP_VMAXU;          opv_form = FORM_VV;  end  // vmaxu.vv
                20'b000110_?_?????_?????_100 : begin opv_op = VOP_VMAXU;          opv_form = FORM_VX;  end  // vmaxu.vx
                20'b000111_?_?????_?????_000 : begin opv_op = VOP_VMAX;           opv_form = FORM_VV;  end  // vmax.vv
                20'b000111_?_?????_?????_100 : begin opv_op = VOP_VMAX;           opv_form = FORM_VX;  end  // vmax.vx
                20'b001001_?_?????_?????_000 : begin opv_op = VOP_VAND;           opv_form = FORM_VV;  end  // vand.vv
                20'b001001_?_?????_?????_100 : begin opv_op = VOP_VAND;           opv_form = FORM_VX;  end  // vand.vx
                20'b001001_?_?????_?????_011 : begin opv_op = VOP_VAND;           opv_form = FORM_VI;  end  // vand.vi
                20'b001010_?_?????_?????_000 : begin opv_op = VOP_VOR;            opv_form = FORM_VV;  end  // vor.vv
                20'b001010_?_?????_?????_100 : begin opv_op = VOP_VOR;            opv_form = FORM_VX;  end  // vor.vx
                20'b001010_?_?????_?????_011 : begin opv_op = VOP_VOR;            opv_form = FORM_VI;  end  // vor.vi
                20'b001011_?_?????_?????_000 : begin opv_op = VOP_VXOR;           opv_form = FORM_VV;  end  // vxor.vv
                20'b001011_?_?????_?????_100 : begin opv_op = VOP_VXOR;           opv_form = FORM_VX;  end  // vxor.vx
                20'b001011_?_?????_?????_011 : begin opv_op = VOP_VXOR;           opv_form = FORM_VI;  end  // vxor.vi
                20'b001100_?_?????_?????_000 : begin opv_op = VOP_VRGATHER;       opv_form = FORM_VV;  end  // vrgather.vv
                20'b001100_?_?????_?????_100 : begin opv_op = VOP_VRGATHER;       opv_form = FORM_VX;  end  // vrgather.vx
                20'b001100_?_?????_?????_011 : begin opv_op = VOP_VRGATHER;       opv_form = FORM_VI;  end  // vrgather.vi
                20'b001110_?_?????_?????_100 : begin opv_op = VOP_VSLIDEUP;       opv_form = FORM_VX;  end  // vslideup.vx
                20'b001110_?_?????_?????_011 : begin opv_op = VOP_VSLIDEUP;       opv_form = FORM_VI;  end  // vslideup.vi
                20'b001111_?_?????_?????_100 : begin opv_op = VOP_VSLIDEDOWN;     opv_form = FORM_VX;  end  // vslidedown.vx
                20'b001111_?_?????_?????_011 : begin opv_op = VOP_VSLIDEDOWN;     opv_form = FORM_VI;  end  // vslidedown.vi
                20'b011000_?_?????_?????_000 : begin opv_op = VOP_VMSEQ;          opv_form = FORM_VV;  end  // vmseq.vv
                20'b011000_?_?????_?????_100 : begin opv_op = VOP_VMSEQ;          opv_form = FORM_VX;  end  // vmseq.vx
                20'b011000_?_?????_?????_011 : begin opv_op = VOP_VMSEQ;          opv_form = FORM_VI;  end  // vmseq.vi
                20'b011001_?_?????_?????_000 : begin opv_op = VOP_VMSNE;          opv_form = FORM_VV;  end  // vmsne.vv
                20'b011001_?_?????_?????_100 : begin opv_op = VOP_VMSNE;          opv_form = FORM_VX;  end  // vmsne.vx
                20'b011001_?_?????_?????_011 : begin opv_op = VOP_VMSNE;          opv_form = FORM_VI;  end  // vmsne.vi
                20'b011010_?_?????_?????_000 : begin opv_op = VOP_VMSLTU;         opv_form = FORM_VV;  end  // vmsltu.vv
                20'b011010_?_?????_?????_100 : begin opv_op = VOP_VMSLTU;         opv_form = FORM_VX;  end  // vmsltu.vx
                20'b011011_?_?????_?????_000 : begin opv_op = VOP_VMSLT;          opv_form = FORM_VV;  end  // vmslt.vv
                20'b011011_?_?????_?????_100 : begin opv_op = VOP_VMSLT;          opv_form = FORM_VX;  end  // vmslt.vx
                20'b011100_?_?????_?????_000 : begin opv_op = VOP_VMSLEU;         opv_form = FORM_VV;  end  // vmsleu.vv
                20'b011100_?_?????_?????_100 : begin opv_op = VOP_VMSLEU;         opv_form = FORM_VX;  end  // vmsleu.vx
                20'b011100_?_?????_?????_011 : begin opv_op = VOP_VMSLEU;         opv_form = FORM_VI;  end  // vmsleu.vi
                20'b011101_?_?????_?????_000 : begin opv_op = VOP_VMSLE;          opv_form = FORM_VV;  end  // vmsle.vv
                20'b011101_?_?????_?????_100 : begin opv_op = VOP_VMSLE;          opv_form = FORM_VX;  end  // vmsle.vx
                20'b011101_?_?????_?????_011 : begin opv_op = VOP_VMSLE;          opv_form = FORM_VI;  end  // vmsle.vi
                20'b011110_?_?????_?????_100 : begin opv_op = VOP_VMSGTU;         opv_form = FORM_VX;  end  // vmsgtu.vx
                20'b011110_?_?????_?????_011 : begin opv_op = VOP_VMSGTU;         opv_form = FORM_VI;  end  // vmsgtu.vi
                20'b011111_?_?????_?????_100 : begin opv_op = VOP_VMSGT;          opv_form = FORM_VX;  end  // vmsgt.vx
                20'b011111_?_?????_?????_011 : begin opv_op = VOP_VMSGT;          opv_form = FORM_VI;  end  // vmsgt.vi
                20'b100000_?_?????_?????_000 : begin opv_op = VOP_VSADDU;         opv_form = FORM_VV;  end  // vsaddu.vv
                20'b100000_?_?????_?????_100 : begin opv_op = VOP_VSADDU;         opv_form = FORM_VX;  end  // vsaddu.vx
                20'b100000_?_?????_?????_011 : begin opv_op = VOP_VSADDU;         opv_form = FORM_VI;  end  // vsaddu.vi
                20'b100001_?_?????_?????_000 : begin opv_op = VOP_VSADD;          opv_form = FORM_VV;  end  // vsadd.vv
                20'b100001_?_?????_?????_100 : begin opv_op = VOP_VSADD;          opv_form = FORM_VX;  end  // vsadd.vx
                20'b100001_?_?????_?????_011 : begin opv_op = VOP_VSADD;          opv_form = FORM_VI;  end  // vsadd.vi
                20'b100010_?_?????_?????_000 : begin opv_op = VOP_VSSUBU;         opv_form = FORM_VV;  end  // vssubu.vv
                20'b100010_?_?????_?????_100 : begin opv_op = VOP_VSSUBU;         opv_form = FORM_VX;  end  // vssubu.vx
                20'b100011_?_?????_?????_000 : begin opv_op = VOP_VSSUB;          opv_form = FORM_VV;  end  // vssub.vv
                20'b100011_?_?????_?????_100 : begin opv_op = VOP_VSSUB;          opv_form = FORM_VX;  end  // vssub.vx
                20'b100101_?_?????_?????_000 : begin opv_op = VOP_VSLL;           opv_form = FORM_VV;  end  // vsll.vv
                20'b100101_?_?????_?????_100 : begin opv_op = VOP_VSLL;           opv_form = FORM_VX;  end  // vsll.vx
                20'b100101_?_?????_?????_011 : begin opv_op = VOP_VSLL;           opv_form = FORM_VI;  end  // vsll.vi
                20'b100111_?_?????_?????_000 : begin opv_op = VOP_VSMUL;          opv_form = FORM_VV;  end  // vsmul.vv
                20'b100111_?_?????_?????_100 : begin opv_op = VOP_VSMUL;          opv_form = FORM_VX;  end  // vsmul.vx
                20'b101000_?_?????_?????_000 : begin opv_op = VOP_VSRL;           opv_form = FORM_VV;  end  // vsrl.vv
                20'b101000_?_?????_?????_100 : begin opv_op = VOP_VSRL;           opv_form = FORM_VX;  end  // vsrl.vx
                20'b101000_?_?????_?????_011 : begin opv_op = VOP_VSRL;           opv_form = FORM_VI;  end  // vsrl.vi
                20'b101001_?_?????_?????_000 : begin opv_op = VOP_VSRA;           opv_form = FORM_VV;  end  // vsra.vv
                20'b101001_?_?????_?????_100 : begin opv_op = VOP_VSRA;           opv_form = FORM_VX;  end  // vsra.vx
                20'b101001_?_?????_?????_011 : begin opv_op = VOP_VSRA;           opv_form = FORM_VI;  end  // vsra.vi
                20'b101010_?_?????_?????_000 : begin opv_op = VOP_VSSRL;          opv_form = FORM_VV;  end  // vssrl.vv
                20'b101010_?_?????_?????_100 : begin opv_op = VOP_VSSRL;          opv_form = FORM_VX;  end  // vssrl.vx
                20'b101010_?_?????_?????_011 : begin opv_op = VOP_VSSRL;          opv_form = FORM_VI;  end  // vssrl.vi
                20'b101011_?_?????_?????_000 : begin opv_op = VOP_VSSRA;          opv_form = FORM_VV;  end  // vssra.vv
                20'b101011_?_?????_?????_100 : begin opv_op = VOP_VSSRA;          opv_form = FORM_VX;  end  // vssra.vx
                20'b101011_?_?????_?????_011 : begin opv_op = VOP_VSSRA;          opv_form = FORM_VI;  end  // vssra.vi
                20'b101100_?_?????_?????_000 : begin opv_op = VOP_VNSRL;          opv_form = FORM_WV;  end  // vnsrl.wv
                20'b101100_?_?????_?????_100 : begin opv_op = VOP_VNSRL;          opv_form = FORM_WX;  end  // vnsrl.wx
                20'b101100_?_?????_?????_011 : begin opv_op = VOP_VNSRL;          opv_form = FORM_WI;  end  // vnsrl.wi
                20'b101101_?_?????_?????_000 : begin opv_op = VOP_VNSRA;          opv_form = FORM_WV;  end  // vnsra.wv
                20'b101101_?_?????_?????_100 : begin opv_op = VOP_VNSRA;          opv_form = FORM_WX;  end  // vnsra.wx
                20'b101101_?_?????_?????_011 : begin opv_op = VOP_VNSRA;          opv_form = FORM_WI;  end  // vnsra.wi
                20'b101110_?_?????_?????_000 : begin opv_op = VOP_VNCLIPU;        opv_form = FORM_WV;  end  // vnclipu.wv
                20'b101110_?_?????_?????_100 : begin opv_op = VOP_VNCLIPU;        opv_form = FORM_WX;  end  // vnclipu.wx
                20'b101110_?_?????_?????_011 : begin opv_op = VOP_VNCLIPU;        opv_form = FORM_WI;  end  // vnclipu.wi
                20'b101111_?_?????_?????_000 : begin opv_op = VOP_VNCLIP;         opv_form = FORM_WV;  end  // vnclip.wv
                20'b101111_?_?????_?????_100 : begin opv_op = VOP_VNCLIP;         opv_form = FORM_WX;  end  // vnclip.wx
                20'b101111_?_?????_?????_011 : begin opv_op = VOP_VNCLIP;         opv_form = FORM_WI;  end  // vnclip.wi
                20'b001110_?_?????_?????_000 : begin opv_op = VOP_VRGATHEREI16;   opv_form = FORM_VV;  end  // vrgatherei16.vv

                // carry / borrow: vadc & vsbc need vm=0, vmadc & vmsbc take both
                20'b010000_0_?????_?????_000 : begin opv_op = VOP_VADC;           opv_form = FORM_VVM; end  // vadc.vvm
                20'b010000_0_?????_?????_100 : begin opv_op = VOP_VADC;           opv_form = FORM_VXM; end  // vadc.vxm
                20'b010000_0_?????_?????_011 : begin opv_op = VOP_VADC;           opv_form = FORM_VIM; end  // vadc.vim
                20'b010001_0_?????_?????_000 : begin opv_op = VOP_VMADC;          opv_form = FORM_VVM; end  // vmadc.vvm
                20'b010001_1_?????_?????_000 : begin opv_op = VOP_VMADC;          opv_form = FORM_VV;  end  // vmadc.vv
                20'b010001_0_?????_?????_100 : begin opv_op = VOP_VMADC;          opv_form = FORM_VXM; end  // vmadc.vxm
                20'b010001_1_?????_?????_100 : begin opv_op = VOP_VMADC;          opv_form = FORM_VX;  end  // vmadc.vx
                20'b010001_0_?????_?????_011 : begin opv_op = VOP_VMADC;          opv_form = FORM_VIM; end  // vmadc.vim
                20'b010001_1_?????_?????_011 : begin opv_op = VOP_VMADC;          opv_form = FORM_VI;  end  // vmadc.vi
                20'b010010_0_?????_?????_000 : begin opv_op = VOP_VSBC;           opv_form = FORM_VVM; end  // vsbc.vvm
                20'b010010_0_?????_?????_100 : begin opv_op = VOP_VSBC;           opv_form = FORM_VXM; end  // vsbc.vxm
                20'b010011_0_?????_?????_000 : begin opv_op = VOP_VMSBC;          opv_form = FORM_VVM; end  // vmsbc.vvm
                20'b010011_1_?????_?????_000 : begin opv_op = VOP_VMSBC;          opv_form = FORM_VV;  end  // vmsbc.vv
                20'b010011_0_?????_?????_100 : begin opv_op = VOP_VMSBC;          opv_form = FORM_VXM; end  // vmsbc.vxm
                20'b010011_1_?????_?????_100 : begin opv_op = VOP_VMSBC;          opv_form = FORM_VX;  end  // vmsbc.vx

                // merge (vm=0) / move (vm=1, vs2 must be v0)
                20'b010111_0_?????_?????_000 : begin opv_op = VOP_VMERGE;         opv_form = FORM_VVM; end  // vmerge.vvm
                20'b010111_1_00000_?????_000 : begin opv_op = VOP_VMV_V;          opv_form = FORM_VV;  end  // vmv.v.v
                20'b010111_0_?????_?????_100 : begin opv_op = VOP_VMERGE;         opv_form = FORM_VXM; end  // vmerge.vxm
                20'b010111_1_00000_?????_100 : begin opv_op = VOP_VMV_V;          opv_form = FORM_VX;  end  // vmv.v.x
                20'b010111_0_?????_?????_011 : begin opv_op = VOP_VMERGE;         opv_form = FORM_VIM; end  // vmerge.vim
                20'b010111_1_00000_?????_011 : begin opv_op = VOP_VMV_V;          opv_form = FORM_VI;  end  // vmv.v.i

                // widening integer reductions
                20'b110000_?_?????_?????_000 : begin opv_op = VOP_VWREDSUMU;      opv_form = FORM_VS;  end  // vwredsumu.vs
                20'b110001_?_?????_?????_000 : begin opv_op = VOP_VWREDSUM;       opv_form = FORM_VS;  end  // vwredsum.vs

                // whole-register move: simm5 = nr - 1, only 0 / 1 / 3 / 7 exist
                20'b100111_1_?????_00000_011 : begin opv_op = VOP_VMVNR;          opv_form = FORM_NR;  end  // vmv1r.v
                20'b100111_1_?????_00001_011 : begin opv_op = VOP_VMVNR;          opv_form = FORM_NR;  end  // vmv2r.v
                20'b100111_1_?????_00011_011 : begin opv_op = VOP_VMVNR;          opv_form = FORM_NR;  end  // vmv4r.v
                20'b100111_1_?????_00111_011 : begin opv_op = VOP_VMVNR;          opv_form = FORM_NR;  end  // vmv8r.v

                // OPMVV / OPMVX
                20'b000000_?_?????_?????_010 : begin opv_op = VOP_VREDSUM;        opv_form = FORM_VS;  end  // vredsum.vs
                20'b000001_?_?????_?????_010 : begin opv_op = VOP_VREDAND;        opv_form = FORM_VS;  end  // vredand.vs
                20'b000010_?_?????_?????_010 : begin opv_op = VOP_VREDOR;         opv_form = FORM_VS;  end  // vredor.vs
                20'b000011_?_?????_?????_010 : begin opv_op = VOP_VREDXOR;        opv_form = FORM_VS;  end  // vredxor.vs
                20'b000100_?_?????_?????_010 : begin opv_op = VOP_VREDMINU;       opv_form = FORM_VS;  end  // vredminu.vs
                20'b000101_?_?????_?????_010 : begin opv_op = VOP_VREDMIN;        opv_form = FORM_VS;  end  // vredmin.vs
                20'b000110_?_?????_?????_010 : begin opv_op = VOP_VREDMAXU;       opv_form = FORM_VS;  end  // vredmaxu.vs
                20'b000111_?_?????_?????_010 : begin opv_op = VOP_VREDMAX;        opv_form = FORM_VS;  end  // vredmax.vs
                20'b001000_?_?????_?????_010 : begin opv_op = VOP_VAADDU;         opv_form = FORM_VV;  end  // vaaddu.vv
                20'b001000_?_?????_?????_110 : begin opv_op = VOP_VAADDU;         opv_form = FORM_VX;  end  // vaaddu.vx
                20'b001001_?_?????_?????_010 : begin opv_op = VOP_VAADD;          opv_form = FORM_VV;  end  // vaadd.vv
                20'b001001_?_?????_?????_110 : begin opv_op = VOP_VAADD;          opv_form = FORM_VX;  end  // vaadd.vx
                20'b001010_?_?????_?????_010 : begin opv_op = VOP_VASUBU;         opv_form = FORM_VV;  end  // vasubu.vv
                20'b001010_?_?????_?????_110 : begin opv_op = VOP_VASUBU;         opv_form = FORM_VX;  end  // vasubu.vx
                20'b001011_?_?????_?????_010 : begin opv_op = VOP_VASUB;          opv_form = FORM_VV;  end  // vasub.vv
                20'b001011_?_?????_?????_110 : begin opv_op = VOP_VASUB;          opv_form = FORM_VX;  end  // vasub.vx
                20'b001110_?_?????_?????_110 : begin opv_op = VOP_VSLIDE1UP;      opv_form = FORM_VX;  end  // vslide1up.vx
                20'b001111_?_?????_?????_110 : begin opv_op = VOP_VSLIDE1DOWN;    opv_form = FORM_VX;  end  // vslide1down.vx
                20'b100000_?_?????_?????_010 : begin opv_op = VOP_VDIVU;          opv_form = FORM_VV;  end  // vdivu.vv
                20'b100000_?_?????_?????_110 : begin opv_op = VOP_VDIVU;          opv_form = FORM_VX;  end  // vdivu.vx
                20'b100001_?_?????_?????_010 : begin opv_op = VOP_VDIV;           opv_form = FORM_VV;  end  // vdiv.vv
                20'b100001_?_?????_?????_110 : begin opv_op = VOP_VDIV;           opv_form = FORM_VX;  end  // vdiv.vx
                20'b100010_?_?????_?????_010 : begin opv_op = VOP_VREMU;          opv_form = FORM_VV;  end  // vremu.vv
                20'b100010_?_?????_?????_110 : begin opv_op = VOP_VREMU;          opv_form = FORM_VX;  end  // vremu.vx
                20'b100011_?_?????_?????_010 : begin opv_op = VOP_VREM;           opv_form = FORM_VV;  end  // vrem.vv
                20'b100011_?_?????_?????_110 : begin opv_op = VOP_VREM;           opv_form = FORM_VX;  end  // vrem.vx
                20'b100100_?_?????_?????_010 : begin opv_op = VOP_VMULHU;         opv_form = FORM_VV;  end  // vmulhu.vv
                20'b100100_?_?????_?????_110 : begin opv_op = VOP_VMULHU;         opv_form = FORM_VX;  end  // vmulhu.vx
                20'b100101_?_?????_?????_010 : begin opv_op = VOP_VMUL;           opv_form = FORM_VV;  end  // vmul.vv
                20'b100101_?_?????_?????_110 : begin opv_op = VOP_VMUL;           opv_form = FORM_VX;  end  // vmul.vx
                20'b100110_?_?????_?????_010 : begin opv_op = VOP_VMULHSU;        opv_form = FORM_VV;  end  // vmulhsu.vv
                20'b100110_?_?????_?????_110 : begin opv_op = VOP_VMULHSU;        opv_form = FORM_VX;  end  // vmulhsu.vx
                20'b100111_?_?????_?????_010 : begin opv_op = VOP_VMULH;          opv_form = FORM_VV;  end  // vmulh.vv
                20'b100111_?_?????_?????_110 : begin opv_op = VOP_VMULH;          opv_form = FORM_VX;  end  // vmulh.vx
                20'b101001_?_?????_?????_010 : begin opv_op = VOP_VMADD;          opv_form = FORM_VV;  end  // vmadd.vv
                20'b101001_?_?????_?????_110 : begin opv_op = VOP_VMADD;          opv_form = FORM_VX;  end  // vmadd.vx
                20'b101011_?_?????_?????_010 : begin opv_op = VOP_VNMSUB;         opv_form = FORM_VV;  end  // vnmsub.vv
                20'b101011_?_?????_?????_110 : begin opv_op = VOP_VNMSUB;         opv_form = FORM_VX;  end  // vnmsub.vx
                20'b101101_?_?????_?????_010 : begin opv_op = VOP_VMACC;          opv_form = FORM_VV;  end  // vmacc.vv
                20'b101101_?_?????_?????_110 : begin opv_op = VOP_VMACC;          opv_form = FORM_VX;  end  // vmacc.vx
                20'b101111_?_?????_?????_010 : begin opv_op = VOP_VNMSAC;         opv_form = FORM_VV;  end  // vnmsac.vv
                20'b101111_?_?????_?????_110 : begin opv_op = VOP_VNMSAC;         opv_form = FORM_VX;  end  // vnmsac.vx
                20'b110000_?_?????_?????_010 : begin opv_op = VOP_VWADDU;         opv_form = FORM_VV;  end  // vwaddu.vv
                20'b110000_?_?????_?????_110 : begin opv_op = VOP_VWADDU;         opv_form = FORM_VX;  end  // vwaddu.vx
                20'b110001_?_?????_?????_010 : begin opv_op = VOP_VWADD;          opv_form = FORM_VV;  end  // vwadd.vv
                20'b110001_?_?????_?????_110 : begin opv_op = VOP_VWADD;          opv_form = FORM_VX;  end  // vwadd.vx
                20'b110010_?_?????_?????_010 : begin opv_op = VOP_VWSUBU;         opv_form = FORM_VV;  end  // vwsubu.vv
                20'b110010_?_?????_?????_110 : begin opv_op = VOP_VWSUBU;         opv_form = FORM_VX;  end  // vwsubu.vx
                20'b110011_?_?????_?????_010 : begin opv_op = VOP_VWSUB;          opv_form = FORM_VV;  end  // vwsub.vv
                20'b110011_?_?????_?????_110 : begin opv_op = VOP_VWSUB;          opv_form = FORM_VX;  end  // vwsub.vx
                20'b110100_?_?????_?????_010 : begin opv_op = VOP_VWADDU;         opv_form = FORM_WV;  end  // vwaddu.wv
                20'b110100_?_?????_?????_110 : begin opv_op = VOP_VWADDU;         opv_form = FORM_WX;  end  // vwaddu.wx
                20'b110101_?_?????_?????_010 : begin opv_op = VOP_VWADD;          opv_form = FORM_WV;  end  // vwadd.wv
                20'b110101_?_?????_?????_110 : begin opv_op = VOP_VWADD;          opv_form = FORM_WX;  end  // vwadd.wx
                20'b110110_?_?????_?????_010 : begin opv_op = VOP_VWSUBU;         opv_form = FORM_WV;  end  // vwsubu.wv
                20'b110110_?_?????_?????_110 : begin opv_op = VOP_VWSUBU;         opv_form = FORM_WX;  end  // vwsubu.wx
                20'b110111_?_?????_?????_010 : begin opv_op = VOP_VWSUB;          opv_form = FORM_WV;  end  // vwsub.wv
                20'b110111_?_?????_?????_110 : begin opv_op = VOP_VWSUB;          opv_form = FORM_WX;  end  // vwsub.wx
                20'b111000_?_?????_?????_010 : begin opv_op = VOP_VWMULU;         opv_form = FORM_VV;  end  // vwmulu.vv
                20'b111000_?_?????_?????_110 : begin opv_op = VOP_VWMULU;         opv_form = FORM_VX;  end  // vwmulu.vx
                20'b111010_?_?????_?????_010 : begin opv_op = VOP_VWMULSU;        opv_form = FORM_VV;  end  // vwmulsu.vv
                20'b111010_?_?????_?????_110 : begin opv_op = VOP_VWMULSU;        opv_form = FORM_VX;  end  // vwmulsu.vx
                20'b111011_?_?????_?????_010 : begin opv_op = VOP_VWMUL;          opv_form = FORM_VV;  end  // vwmul.vv
                20'b111011_?_?????_?????_110 : begin opv_op = VOP_VWMUL;          opv_form = FORM_VX;  end  // vwmul.vx
                20'b111100_?_?????_?????_010 : begin opv_op = VOP_VWMACCU;        opv_form = FORM_VV;  end  // vwmaccu.vv
                20'b111100_?_?????_?????_110 : begin opv_op = VOP_VWMACCU;        opv_form = FORM_VX;  end  // vwmaccu.vx
                20'b111101_?_?????_?????_010 : begin opv_op = VOP_VWMACC;         opv_form = FORM_VV;  end  // vwmacc.vv
                20'b111101_?_?????_?????_110 : begin opv_op = VOP_VWMACC;         opv_form = FORM_VX;  end  // vwmacc.vx
                20'b111110_?_?????_?????_110 : begin opv_op = VOP_VWMACCUS;       opv_form = FORM_VX;  end  // vwmaccus.vx
                20'b111111_?_?????_?????_010 : begin opv_op = VOP_VWMACCSU;       opv_form = FORM_VV;  end  // vwmaccsu.vv
                20'b111111_?_?????_?????_110 : begin opv_op = VOP_VWMACCSU;       opv_form = FORM_VX;  end  // vwmaccsu.vx

                // VWXUNARY0 (vs1 selects) / VRXUNARY0 (vs2 must be v0)
                20'b010000_1_?????_00000_010 : begin opv_op = VOP_VMV_X_S;        opv_form = FORM_XS;  end  // vmv.x.s
                20'b010000_?_?????_10000_010 : begin opv_op = VOP_VCPOP;          opv_form = FORM_M;   end  // vcpop.m
                20'b010000_?_?????_10001_010 : begin opv_op = VOP_VFIRST;         opv_form = FORM_M;   end  // vfirst.m
                20'b010000_1_00000_?????_110 : begin opv_op = VOP_VMV_S_X;        opv_form = FORM_SX;  end  // vmv.s.x

                // VXUNARY0: integer extension
                20'b010010_?_?????_00010_010 : begin opv_op = VOP_VZEXT;          opv_form = FORM_VF8; end  // vzext.vf8
                20'b010010_?_?????_00011_010 : begin opv_op = VOP_VSEXT;          opv_form = FORM_VF8; end  // vsext.vf8
                20'b010010_?_?????_00100_010 : begin opv_op = VOP_VZEXT;          opv_form = FORM_VF4; end  // vzext.vf4
                20'b010010_?_?????_00101_010 : begin opv_op = VOP_VSEXT;          opv_form = FORM_VF4; end  // vsext.vf4
                20'b010010_?_?????_00110_010 : begin opv_op = VOP_VZEXT;          opv_form = FORM_VF2; end  // vzext.vf2
                20'b010010_?_?????_00111_010 : begin opv_op = VOP_VSEXT;          opv_form = FORM_VF2; end  // vsext.vf2

                // VMUNARY0
                20'b010100_?_?????_00001_010 : begin opv_op = VOP_VMSBF;          opv_form = FORM_M;   end  // vmsbf.m
                20'b010100_?_?????_00010_010 : begin opv_op = VOP_VMSOF;          opv_form = FORM_M;   end  // vmsof.m
                20'b010100_?_?????_00011_010 : begin opv_op = VOP_VMSIF;          opv_form = FORM_M;   end  // vmsif.m
                20'b010100_?_?????_10000_010 : begin opv_op = VOP_VIOTA;          opv_form = FORM_M;   end  // viota.m
                20'b010100_?_00000_10001_010 : begin opv_op = VOP_VID;            opv_form = FORM_V;   end  // vid.v

                // compress and mask logical: always unmasked (vm=1)
                20'b010111_1_?????_?????_010 : begin opv_op = VOP_VCOMPRESS;      opv_form = FORM_VM;  end  // vcompress.vm
                20'b011000_1_?????_?????_010 : begin opv_op = VOP_VMANDN;         opv_form = FORM_MM;  end  // vmandn.mm
                20'b011001_1_?????_?????_010 : begin opv_op = VOP_VMAND;          opv_form = FORM_MM;  end  // vmand.mm
                20'b011010_1_?????_?????_010 : begin opv_op = VOP_VMOR;           opv_form = FORM_MM;  end  // vmor.mm
                20'b011011_1_?????_?????_010 : begin opv_op = VOP_VMXOR;          opv_form = FORM_MM;  end  // vmxor.mm
                20'b011100_1_?????_?????_010 : begin opv_op = VOP_VMORN;          opv_form = FORM_MM;  end  // vmorn.mm
                20'b011101_1_?????_?????_010 : begin opv_op = VOP_VMNAND;         opv_form = FORM_MM;  end  // vmnand.mm
                20'b011110_1_?????_?????_010 : begin opv_op = VOP_VMNOR;          opv_form = FORM_MM;  end  // vmnor.mm
                20'b011111_1_?????_?????_010 : begin opv_op = VOP_VMXNOR;         opv_form = FORM_MM;  end  // vmxnor.mm

                // OPFVV / OPFVF
                20'b000000_?_?????_?????_001 : begin opv_op = VOP_VFADD;          opv_form = FORM_VV;  end  // vfadd.vv
                20'b000000_?_?????_?????_101 : begin opv_op = VOP_VFADD;          opv_form = FORM_VF;  end  // vfadd.vf
                20'b000010_?_?????_?????_001 : begin opv_op = VOP_VFSUB;          opv_form = FORM_VV;  end  // vfsub.vv
                20'b000010_?_?????_?????_101 : begin opv_op = VOP_VFSUB;          opv_form = FORM_VF;  end  // vfsub.vf
                20'b000100_?_?????_?????_001 : begin opv_op = VOP_VFMIN;          opv_form = FORM_VV;  end  // vfmin.vv
                20'b000100_?_?????_?????_101 : begin opv_op = VOP_VFMIN;          opv_form = FORM_VF;  end  // vfmin.vf
                20'b000110_?_?????_?????_001 : begin opv_op = VOP_VFMAX;          opv_form = FORM_VV;  end  // vfmax.vv
                20'b000110_?_?????_?????_101 : begin opv_op = VOP_VFMAX;          opv_form = FORM_VF;  end  // vfmax.vf
                20'b001000_?_?????_?????_001 : begin opv_op = VOP_VFSGNJ;         opv_form = FORM_VV;  end  // vfsgnj.vv
                20'b001000_?_?????_?????_101 : begin opv_op = VOP_VFSGNJ;         opv_form = FORM_VF;  end  // vfsgnj.vf
                20'b001001_?_?????_?????_001 : begin opv_op = VOP_VFSGNJN;        opv_form = FORM_VV;  end  // vfsgnjn.vv
                20'b001001_?_?????_?????_101 : begin opv_op = VOP_VFSGNJN;        opv_form = FORM_VF;  end  // vfsgnjn.vf
                20'b001010_?_?????_?????_001 : begin opv_op = VOP_VFSGNJX;        opv_form = FORM_VV;  end  // vfsgnjx.vv
                20'b001010_?_?????_?????_101 : begin opv_op = VOP_VFSGNJX;        opv_form = FORM_VF;  end  // vfsgnjx.vf
                20'b001110_?_?????_?????_101 : begin opv_op = VOP_VFSLIDE1UP;     opv_form = FORM_VF;  end  // vfslide1up.vf
                20'b001111_?_?????_?????_101 : begin opv_op = VOP_VFSLIDE1DOWN;   opv_form = FORM_VF;  end  // vfslide1down.vf
                20'b011000_?_?????_?????_001 : begin opv_op = VOP_VMFEQ;          opv_form = FORM_VV;  end  // vmfeq.vv
                20'b011000_?_?????_?????_101 : begin opv_op = VOP_VMFEQ;          opv_form = FORM_VF;  end  // vmfeq.vf
                20'b011001_?_?????_?????_001 : begin opv_op = VOP_VMFLE;          opv_form = FORM_VV;  end  // vmfle.vv
                20'b011001_?_?????_?????_101 : begin opv_op = VOP_VMFLE;          opv_form = FORM_VF;  end  // vmfle.vf
                20'b011011_?_?????_?????_001 : begin opv_op = VOP_VMFLT;          opv_form = FORM_VV;  end  // vmflt.vv
                20'b011011_?_?????_?????_101 : begin opv_op = VOP_VMFLT;          opv_form = FORM_VF;  end  // vmflt.vf
                20'b011100_?_?????_?????_001 : begin opv_op = VOP_VMFNE;          opv_form = FORM_VV;  end  // vmfne.vv
                20'b011100_?_?????_?????_101 : begin opv_op = VOP_VMFNE;          opv_form = FORM_VF;  end  // vmfne.vf
                20'b011101_?_?????_?????_101 : begin opv_op = VOP_VMFGT;          opv_form = FORM_VF;  end  // vmfgt.vf
                20'b011111_?_?????_?????_101 : begin opv_op = VOP_VMFGE;          opv_form = FORM_VF;  end  // vmfge.vf
                20'b100000_?_?????_?????_001 : begin opv_op = VOP_VFDIV;          opv_form = FORM_VV;  end  // vfdiv.vv
                20'b100000_?_?????_?????_101 : begin opv_op = VOP_VFDIV;          opv_form = FORM_VF;  end  // vfdiv.vf
                20'b100001_?_?????_?????_101 : begin opv_op = VOP_VFRDIV;         opv_form = FORM_VF;  end  // vfrdiv.vf
                20'b100100_?_?????_?????_001 : begin opv_op = VOP_VFMUL;          opv_form = FORM_VV;  end  // vfmul.vv
                20'b100100_?_?????_?????_101 : begin opv_op = VOP_VFMUL;          opv_form = FORM_VF;  end  // vfmul.vf
                20'b100111_?_?????_?????_101 : begin opv_op = VOP_VFRSUB;         opv_form = FORM_VF;  end  // vfrsub.vf
                20'b101000_?_?????_?????_001 : begin opv_op = VOP_VFMADD;         opv_form = FORM_VV;  end  // vfmadd.vv
                20'b101000_?_?????_?????_101 : begin opv_op = VOP_VFMADD;         opv_form = FORM_VF;  end  // vfmadd.vf
                20'b101001_?_?????_?????_001 : begin opv_op = VOP_VFNMADD;        opv_form = FORM_VV;  end  // vfnmadd.vv
                20'b101001_?_?????_?????_101 : begin opv_op = VOP_VFNMADD;        opv_form = FORM_VF;  end  // vfnmadd.vf
                20'b101010_?_?????_?????_001 : begin opv_op = VOP_VFMSUB;         opv_form = FORM_VV;  end  // vfmsub.vv
                20'b101010_?_?????_?????_101 : begin opv_op = VOP_VFMSUB;         opv_form = FORM_VF;  end  // vfmsub.vf
                20'b101011_?_?????_?????_001 : begin opv_op = VOP_VFNMSUB;        opv_form = FORM_VV;  end  // vfnmsub.vv
                20'b101011_?_?????_?????_101 : begin opv_op = VOP_VFNMSUB;        opv_form = FORM_VF;  end  // vfnmsub.vf
                20'b101100_?_?????_?????_001 : begin opv_op = VOP_VFMACC;         opv_form = FORM_VV;  end  // vfmacc.vv
                20'b101100_?_?????_?????_101 : begin opv_op = VOP_VFMACC;         opv_form = FORM_VF;  end  // vfmacc.vf
                20'b101101_?_?????_?????_001 : begin opv_op = VOP_VFNMACC;        opv_form = FORM_VV;  end  // vfnmacc.vv
                20'b101101_?_?????_?????_101 : begin opv_op = VOP_VFNMACC;        opv_form = FORM_VF;  end  // vfnmacc.vf
                20'b101110_?_?????_?????_001 : begin opv_op = VOP_VFMSAC;         opv_form = FORM_VV;  end  // vfmsac.vv
                20'b101110_?_?????_?????_101 : begin opv_op = VOP_VFMSAC;         opv_form = FORM_VF;  end  // vfmsac.vf
                20'b101111_?_?????_?????_001 : begin opv_op = VOP_VFNMSAC;        opv_form = FORM_VV;  end  // vfnmsac.vv
                20'b101111_?_?????_?????_101 : begin opv_op = VOP_VFNMSAC;        opv_form = FORM_VF;  end  // vfnmsac.vf
                20'b110000_?_?????_?????_001 : begin opv_op = VOP_VFWADD;         opv_form = FORM_VV;  end  // vfwadd.vv
                20'b110000_?_?????_?????_101 : begin opv_op = VOP_VFWADD;         opv_form = FORM_VF;  end  // vfwadd.vf
                20'b110010_?_?????_?????_001 : begin opv_op = VOP_VFWSUB;         opv_form = FORM_VV;  end  // vfwsub.vv
                20'b110010_?_?????_?????_101 : begin opv_op = VOP_VFWSUB;         opv_form = FORM_VF;  end  // vfwsub.vf
                20'b110100_?_?????_?????_001 : begin opv_op = VOP_VFWADD;         opv_form = FORM_WV;  end  // vfwadd.wv
                20'b110100_?_?????_?????_101 : begin opv_op = VOP_VFWADD;         opv_form = FORM_WF;  end  // vfwadd.wf
                20'b110110_?_?????_?????_001 : begin opv_op = VOP_VFWSUB;         opv_form = FORM_WV;  end  // vfwsub.wv
                20'b110110_?_?????_?????_101 : begin opv_op = VOP_VFWSUB;         opv_form = FORM_WF;  end  // vfwsub.wf
                20'b111000_?_?????_?????_001 : begin opv_op = VOP_VFWMUL;         opv_form = FORM_VV;  end  // vfwmul.vv
                20'b111000_?_?????_?????_101 : begin opv_op = VOP_VFWMUL;         opv_form = FORM_VF;  end  // vfwmul.vf
                20'b111100_?_?????_?????_001 : begin opv_op = VOP_VFWMACC;        opv_form = FORM_VV;  end  // vfwmacc.vv
                20'b111100_?_?????_?????_101 : begin opv_op = VOP_VFWMACC;        opv_form = FORM_VF;  end  // vfwmacc.vf
                20'b111101_?_?????_?????_001 : begin opv_op = VOP_VFWNMACC;       opv_form = FORM_VV;  end  // vfwnmacc.vv
                20'b111101_?_?????_?????_101 : begin opv_op = VOP_VFWNMACC;       opv_form = FORM_VF;  end  // vfwnmacc.vf
                20'b111110_?_?????_?????_001 : begin opv_op = VOP_VFWMSAC;        opv_form = FORM_VV;  end  // vfwmsac.vv
                20'b111110_?_?????_?????_101 : begin opv_op = VOP_VFWMSAC;        opv_form = FORM_VF;  end  // vfwmsac.vf
                20'b111111_?_?????_?????_001 : begin opv_op = VOP_VFWNMSAC;       opv_form = FORM_VV;  end  // vfwnmsac.vv
                20'b111111_?_?????_?????_101 : begin opv_op = VOP_VFWNMSAC;       opv_form = FORM_VF;  end  // vfwnmsac.vf

                // FP reductions
                20'b000001_?_?????_?????_001 : begin opv_op = VOP_VFREDUSUM;      opv_form = FORM_VS;  end  // vfredusum.vs
                20'b000011_?_?????_?????_001 : begin opv_op = VOP_VFREDOSUM;      opv_form = FORM_VS;  end  // vfredosum.vs
                20'b000101_?_?????_?????_001 : begin opv_op = VOP_VFREDMIN;       opv_form = FORM_VS;  end  // vfredmin.vs
                20'b000111_?_?????_?????_001 : begin opv_op = VOP_VFREDMAX;       opv_form = FORM_VS;  end  // vfredmax.vs
                20'b110001_?_?????_?????_001 : begin opv_op = VOP_VFWREDUSUM;     opv_form = FORM_VS;  end  // vfwredusum.vs
                20'b110011_?_?????_?????_001 : begin opv_op = VOP_VFWREDOSUM;     opv_form = FORM_VS;  end  // vfwredosum.vs

                // VWFUNARY0 / VRFUNARY0: FP scalar moves
                20'b010000_1_?????_00000_001 : begin opv_op = VOP_VFMV_F_S;       opv_form = FORM_FS;  end  // vfmv.f.s
                20'b010000_1_00000_?????_101 : begin opv_op = VOP_VFMV_S_F;       opv_form = FORM_SF;  end  // vfmv.s.f

                // FP merge (vm=0) / splat (vm=1, vs2 must be v0)
                20'b010111_0_?????_?????_101 : begin opv_op = VOP_VFMERGE;        opv_form = FORM_VFM; end  // vfmerge.vfm
                20'b010111_1_00000_?????_101 : begin opv_op = VOP_VFMV_V;         opv_form = FORM_VF;  end  // vfmv.v.f

                // VFUNARY0: converts
                20'b010010_?_?????_00000_001 : begin opv_op = VOP_VFCVT_XU_F;     opv_form = FORM_V;   end  // vfcvt.xu.f.v
                20'b010010_?_?????_00001_001 : begin opv_op = VOP_VFCVT_X_F;      opv_form = FORM_V;   end  // vfcvt.x.f.v
                20'b010010_?_?????_00010_001 : begin opv_op = VOP_VFCVT_F_XU;     opv_form = FORM_V;   end  // vfcvt.f.xu.v
                20'b010010_?_?????_00011_001 : begin opv_op = VOP_VFCVT_F_X;      opv_form = FORM_V;   end  // vfcvt.f.x.v
                20'b010010_?_?????_00110_001 : begin opv_op = VOP_VFCVT_RTZ_XU_F; opv_form = FORM_V;   end  // vfcvt.rtz.xu.f.v
                20'b010010_?_?????_00111_001 : begin opv_op = VOP_VFCVT_RTZ_X_F;  opv_form = FORM_V;   end  // vfcvt.rtz.x.f.v
                20'b010010_?_?????_01000_001 : begin opv_op = VOP_VFWCVT_XU_F;    opv_form = FORM_V;   end  // vfwcvt.xu.f.v
                20'b010010_?_?????_01001_001 : begin opv_op = VOP_VFWCVT_X_F;     opv_form = FORM_V;   end  // vfwcvt.x.f.v
                20'b010010_?_?????_01010_001 : begin opv_op = VOP_VFWCVT_F_XU;    opv_form = FORM_V;   end  // vfwcvt.f.xu.v
                20'b010010_?_?????_01011_001 : begin opv_op = VOP_VFWCVT_F_X;     opv_form = FORM_V;   end  // vfwcvt.f.x.v
                20'b010010_?_?????_01100_001 : begin opv_op = VOP_VFWCVT_F_F;     opv_form = FORM_V;   end  // vfwcvt.f.f.v
                20'b010010_?_?????_01110_001 : begin opv_op = VOP_VFWCVT_RTZ_XU_F; opv_form = FORM_V;   end  // vfwcvt.rtz.xu.f.v
                20'b010010_?_?????_01111_001 : begin opv_op = VOP_VFWCVT_RTZ_X_F; opv_form = FORM_V;   end  // vfwcvt.rtz.x.f.v
                20'b010010_?_?????_10000_001 : begin opv_op = VOP_VFNCVT_XU_F;    opv_form = FORM_W;   end  // vfncvt.xu.f.w
                20'b010010_?_?????_10001_001 : begin opv_op = VOP_VFNCVT_X_F;     opv_form = FORM_W;   end  // vfncvt.x.f.w
                20'b010010_?_?????_10010_001 : begin opv_op = VOP_VFNCVT_F_XU;    opv_form = FORM_W;   end  // vfncvt.f.xu.w
                20'b010010_?_?????_10011_001 : begin opv_op = VOP_VFNCVT_F_X;     opv_form = FORM_W;   end  // vfncvt.f.x.w
                20'b010010_?_?????_10100_001 : begin opv_op = VOP_VFNCVT_F_F;     opv_form = FORM_W;   end  // vfncvt.f.f.w
                20'b010010_?_?????_10101_001 : begin opv_op = VOP_VFNCVT_ROD_F_F; opv_form = FORM_W;   end  // vfncvt.rod.f.f.w
                20'b010010_?_?????_10110_001 : begin opv_op = VOP_VFNCVT_RTZ_XU_F; opv_form = FORM_W;   end  // vfncvt.rtz.xu.f.w
                20'b010010_?_?????_10111_001 : begin opv_op = VOP_VFNCVT_RTZ_X_F; opv_form = FORM_W;   end  // vfncvt.rtz.x.f.w

                // VFUNARY1
                20'b010011_?_?????_00000_001 : begin opv_op = VOP_VFSQRT;         opv_form = FORM_V;   end  // vfsqrt.v
                20'b010011_?_?????_00100_001 : begin opv_op = VOP_VFRSQRT7;       opv_form = FORM_V;   end  // vfrsqrt7.v
                20'b010011_?_?????_00101_001 : begin opv_op = VOP_VFREC7;         opv_form = FORM_V;   end  // vfrec7.v
                20'b010011_?_?????_10000_001 : begin opv_op = VOP_VFCLASS;        opv_form = FORM_V;   end  // vfclass.v

                // OPCFG
                20'b0?????_?_?????_?????_111 : begin opv_op = VOP_VSETVLI;        opv_form = FORM_NONE; end  // vsetvli
                20'b11????_?_?????_?????_111 : begin opv_op = VOP_VSETIVLI;       opv_form = FORM_NONE; end  // vsetivli
                20'b100000_0_?????_?????_111 : begin opv_op = VOP_VSETVL;         opv_form = FORM_NONE; end  // vsetvl

                default : begin opv_op = VOP_NONE; opv_form = FORM_NONE; end
        endcase
    end

    // ------------------------------------------------------------
    //  Loads / stores
    // ------------------------------------------------------------

    // LOAD-FP / STORE-FP also hold the scalar flw/fsw..., told apart by the
    // width field: 000, 101, 110, 111 are vector (EEW 8, 16, 32, 64).
    logic       mem_width_vector;
    logic [1:0] mem_eew;
    vop_t       mem_op;
    logic [1:0] mem_umop;

    assign mem_width_vector = (funct3 == 3'b000) || (funct3[2] && (funct3[1:0] != 2'b00));
    assign mem_eew          = (funct3 == 3'b000) ? 2'd0 : funct3[1:0];

    always_comb begin
        mem_op   = VOP_NONE;
        mem_umop = UMOP_NORMAL;

        if (opcode == OPCODE_LOAD_FP) begin
            unique case (mop_field)
                MEM_UNIT: begin
                    unique case (vs2_field)    // lumop
                        5'b00000: begin mem_op = VOP_VLE;   mem_umop = UMOP_NORMAL; end
                        5'b01000: begin mem_op = VOP_VLR;   mem_umop = UMOP_WHOLE;  end
                        5'b01011: begin mem_op = VOP_VLM;   mem_umop = UMOP_MASK;   end
                        5'b10000: begin mem_op = VOP_VLEFF; mem_umop = UMOP_FF;     end
                        default : begin mem_op = VOP_NONE;  mem_umop = UMOP_NORMAL; end
                    endcase
                end
                MEM_STRIDED          : mem_op = VOP_VLSE;
                MEM_INDEXED_UNORDERED: mem_op = VOP_VLUXEI;
                MEM_INDEXED_ORDERED  : mem_op = VOP_VLOXEI;
                default              : mem_op = VOP_NONE;
            endcase
        end else if (opcode == OPCODE_STORE_FP) begin
            unique case (mop_field)
                MEM_UNIT: begin
                    unique case (vs2_field)    // sumop
                        5'b00000: begin mem_op = VOP_VSE;  mem_umop = UMOP_NORMAL; end
                        5'b01000: begin mem_op = VOP_VSR;  mem_umop = UMOP_WHOLE;  end
                        5'b01011: begin mem_op = VOP_VSM;  mem_umop = UMOP_MASK;   end
                        default : begin mem_op = VOP_NONE; mem_umop = UMOP_NORMAL; end
                    endcase
                end
                MEM_STRIDED          : mem_op = VOP_VSSE;
                MEM_INDEXED_UNORDERED: mem_op = VOP_VSUXEI;
                MEM_INDEXED_ORDERED  : mem_op = VOP_VSOXEI;
                default              : mem_op = VOP_NONE;
            endcase
        end
    end

    // ------------------------------------------------------------
    //  Vector CSRs
    // ------------------------------------------------------------

    logic is_vector_csr;
    logic csr_funct3_ok;
    vop_t csr_op;

    assign is_vector_csr = (csr_field == CSR_VSTART) || (csr_field == CSR_VXSAT) ||
                           (csr_field == CSR_VXRM)   || (csr_field == CSR_VCSR)  ||
                           (csr_field == CSR_VL)     || (csr_field == CSR_VTYPE) ||
                           (csr_field == CSR_VLENB);

    // funct3 000 is ecall/ebreak/..., 100 is unused
    assign csr_funct3_ok = (funct3[1:0] != 2'b00);

    always_comb begin
        unique case (funct3[1:0])
            2'b01  : csr_op = VOP_CSRRW;
            2'b10  : csr_op = VOP_CSRRS;
            2'b11  : csr_op = VOP_CSRRC;
            default: csr_op = VOP_NONE;
        endcase
    end

    // ------------------------------------------------------------
    //  Which space the instruction is in
    // ------------------------------------------------------------

    assign is_opv        = (opcode == OPCODE_OP_V);
    assign is_load_store = ((opcode == OPCODE_LOAD_FP) || (opcode == OPCODE_STORE_FP)) && mem_width_vector;
    assign is_csr_access = (opcode == OPCODE_SYSTEM) && csr_funct3_ok && is_vector_csr;

    // ------------------------------------------------------------
    //  Assemble the decoded instruction
    // ------------------------------------------------------------

    vop_t       op;
    vform_t     form;
    vop_info_t  info;
    logic [3:0] nr;
    logic       is_cfg;
    logic       uses_vm;
    logic       form_vs1_vector;
    logic       form_scalar_x;
    logic       form_scalar_f;
    logic       form_scalar_imm;
    logic       form_wide_vs2;
    vwidth_t    mem_data_width;
    logic       mem_indexed;
    logic       seg_past_v31;
    logic [5:0] seg_last_reg;

    // Rank of a SEW-relative width, so "is vd wider than this source" is one
    // compare. Widths without a rank (mask, ei16, EEW, none) never match.
    function automatic logic [2:0] width_rank (input vwidth_t w);
        unique case (w)
            EW_SEW_DIV8: return 3'd1;
            EW_SEW_DIV4: return 3'd2;
            EW_SEW_DIV2: return 3'd3;
            EW_SEW     : return 3'd4;
            EW_2SEW    : return 3'd5;
            default    : return 3'd0;
        endcase
    endfunction

    function automatic logic wider (input vwidth_t dst, input vwidth_t src);
        return (width_rank(dst) != 3'd0) && (width_rank(src) != 3'd0) &&
               (width_rank(dst) > width_rank(src));
    endfunction

    always_comb begin

        // which op, which form
        op   = VOP_NONE;
        form = FORM_NONE;
        if (is_opv) begin
            op   = opv_op;
            form = opv_form;
        end else if (is_load_store) begin
            op   = mem_op;
            form = (mem_op != VOP_NONE) ? FORM_MEM : FORM_NONE;
        end else if (is_csr_access) begin
            op   = csr_op;
            form = funct3[2] ? FORM_CSR_IMM : FORM_CSR_REG;
        end

        info   = vop_info(op);
        is_cfg = info.is_config;

        // vm only exists on OP-V arithmetic and loads/stores (on vset* that bit is vtypei)
        uses_vm = ((is_opv && !is_cfg) || is_load_store) && (op != VOP_NONE);

        form_vs1_vector = (form == FORM_VV)  || (form == FORM_WV) || (form == FORM_VVM) ||
                          (form == FORM_VS)  || (form == FORM_MM) || (form == FORM_VM);
        form_scalar_x   = (form == FORM_VX)  || (form == FORM_WX) || (form == FORM_VXM) || (form == FORM_SX);
        form_scalar_f   = (form == FORM_VF)  || (form == FORM_WF) || (form == FORM_VFM) || (form == FORM_SF);
        form_scalar_imm = (form == FORM_VI)  || (form == FORM_WI) || (form == FORM_VIM);
        form_wide_vs2   = (form == FORM_WV)  || (form == FORM_WX) || (form == FORM_WI)  ||
                          (form == FORM_WF)  || (form == FORM_W);

        mem_indexed    = (mop_field == MEM_INDEXED_UNORDERED) || (mop_field == MEM_INDEXED_ORDERED);
        mem_data_width = mem_indexed               ? EW_SEW  :
                         (mem_umop == UMOP_MASK)   ? EW_MASK : EW_MEM;

        // whole-register count
        nr = 4'd0;
        if (op == VOP_VMVNR)
            nr = 4'(vs1_field[2:0]) + 4'd1;
        else if (form == FORM_MEM && mem_umop == UMOP_WHOLE)
            nr = 4'(nf_field) + 4'd1;

        decoded = '0;

        // ---- what it is ------------------------------------------------

        decoded.is_vector      = is_opv || is_load_store || is_csr_access;
        decoded.op             = op;
        decoded.form           = form;
        decoded.unit           = info.unit;

        decoded.is_arithmetic  = info.is_arithmetic;
        decoded.is_logic       = info.is_logic;
        decoded.is_shift       = info.is_shift;
        decoded.is_compare     = info.is_compare;
        decoded.is_minmax      = info.is_minmax;
        decoded.is_mul         = info.is_mul;
        decoded.is_div         = info.is_div;
        decoded.is_fp          = info.is_fp;
        decoded.is_reduction   = info.is_reduction;
        decoded.is_permutation = info.is_permutation;
        decoded.is_mask        = info.is_mask;
        decoded.is_move        = info.is_move;
        decoded.is_fixed_point = info.is_fixed_point;
        decoded.is_widening    = info.is_widening;
        decoded.is_narrowing   = info.is_narrowing;
        decoded.is_load        = info.is_load;
        decoded.is_store       = info.is_store;
        decoded.is_config      = info.is_config;
        decoded.is_csr         = info.is_csr;

        // ---- register specifiers (raw) ---------------------------------

        decoded.vd  = vd_field;
        decoded.vs3 = vd_field;
        decoded.rd  = vd_field;
        decoded.vs1 = vs1_field;
        decoded.rs1 = vs1_field;
        decoded.vs2 = vs2_field;
        decoded.rs2 = vs2_field;
        decoded.vm  = uses_vm ? vm_bit : 1'b1;

        // ---- operand usage ---------------------------------------------

        if (is_opv && !is_cfg) begin
            if      (form_scalar_x)   decoded.scalar_src = SCALAR_X;
            else if (form_scalar_f)   decoded.scalar_src = SCALAR_F;
            else if (form_scalar_imm) decoded.scalar_src = SCALAR_IMM;
        end else if (is_cfg) begin
            decoded.scalar_src = (op == VOP_VSETIVLI) ? SCALAR_IMM : SCALAR_X;    // AVL
        end else if (is_csr_access) begin
            decoded.scalar_src = funct3[2] ? SCALAR_IMM : SCALAR_X;
        end

        if (decoded.scalar_src == SCALAR_IMM) begin
            if (form_scalar_imm && !info.imm_unsigned)
                decoded.imm = {{(XLEN-5){vs1_field[4]}}, vs1_field};     // simm5
            else
                decoded.imm = {{(XLEN-5){1'b0}}, vs1_field};             // uimm5
        end

        if (is_opv && !is_cfg && op != VOP_NONE) begin
            decoded.vs1_read = form_vs1_vector;
            decoded.vs2_read = (form != FORM_SX) && (form != FORM_SF) &&
                               (op != VOP_VMV_V) && (op != VOP_VFMV_V) && (op != VOP_VID);
            decoded.vd_write = (op != VOP_VMV_X_S) && (op != VOP_VFMV_F_S) &&
                               (op != VOP_VCPOP)   && (op != VOP_VFIRST);
            decoded.vs3_read = info.vd_is_source;
        end else if (form == FORM_MEM) begin
            decoded.vs2_read = mem_indexed;
            decoded.vd_write = info.is_load;
            decoded.vs3_read = info.is_store;
        end

        decoded.v0_read  = uses_vm && !vm_bit;
        decoded.rs1_read = (decoded.scalar_src == SCALAR_X) || (form == FORM_MEM);
        decoded.rs2_read = ((form == FORM_MEM) && (mop_field == MEM_STRIDED)) || (op == VOP_VSETVL);
        decoded.rd_write = (op == VOP_VMV_X_S) || (op == VOP_VCPOP) || (op == VOP_VFIRST) ||
                           is_cfg || info.is_csr;
        decoded.fd_write = (op == VOP_VFMV_F_S);

        // ---- element widths --------------------------------------------

        decoded.vd_width  = EW_NONE;
        decoded.vs1_width = EW_NONE;
        decoded.vs2_width = EW_NONE;
        decoded.vs3_width = EW_NONE;

        if (form == FORM_MEM) begin
            if (decoded.vd_write) decoded.vd_width  = mem_data_width;
            if (decoded.vs3_read) decoded.vs3_width = mem_data_width;
            if (decoded.vs2_read) decoded.vs2_width = EW_MEM;      // index EEW
        end else begin
            if (decoded.vd_write) decoded.vd_width  = info.vd_width;
            if (decoded.vs3_read) decoded.vs3_width = info.vd_width;
            if (decoded.vs1_read) decoded.vs1_width = info.vs1_width;
            if (decoded.vs2_read) begin
                if      (form_wide_vs2)     decoded.vs2_width = EW_2SEW;
                else if (form == FORM_VF2)  decoded.vs2_width = EW_SEW_DIV2;
                else if (form == FORM_VF4)  decoded.vs2_width = EW_SEW_DIV4;
                else if (form == FORM_VF8)  decoded.vs2_width = EW_SEW_DIV8;
                else                        decoded.vs2_width = info.vs2_width;
            end
        end

        decoded.vs2_signed        = info.vs2_signed;
        decoded.vs1_signed        = info.vs1_signed;
        decoded.uses_vxrm         = info.uses_vxrm;
        decoded.writes_vxsat      = info.writes_vxsat;
        decoded.needs_vstart_zero = info.needs_vstart_zero;

        decoded.nr = nr;

        // ---- loads / stores --------------------------------------------

        if (form == FORM_MEM) begin
            decoded.mem_mode = mop_field;
            decoded.mem_umop = mem_umop;
            decoded.mem_eew  = mem_eew;
            decoded.nf       = nf_field;
        end

        // ---- configuration ---------------------------------------------

        if (op == VOP_VSETVLI)
            decoded.vtypei = instruction[30:20];
        else if (op == VOP_VSETIVLI)
            decoded.vtypei = {1'b0, instruction[29:20]};

        // ---- CSR -------------------------------------------------------

        if (is_csr_access) begin
            decoded.csr_addr  = csr_field;
            // csrrw(i) always writes, reads only if rd != x0;
            // csrrs(i) / csrrc(i) always read, write only if rs1 / uimm != 0
            decoded.csr_write = (funct3[1:0] == 2'b01) ? 1'b1 : (vs1_field != 5'd0);
            decoded.csr_read  = (funct3[1:0] == 2'b01) ? (vd_field != 5'd0) : 1'b1;
        end

        // ---- reserved encodings ----------------------------------------

        decoded.reserved_encoding = decoded.is_vector && (op == VOP_NONE);

        // vmv<nr>r.v: vd and vs2 aligned to nr
        if (op == VOP_VMVNR && (((vd_field | vs2_field) & 5'(nr - 4'd1)) != 5'd0))
            decoded.reserved_encoding = 1'b1;

        if (form == FORM_MEM) begin
            // mew = 1 is for EEW > 64, none defined
            if (mew_field)
                decoded.reserved_encoding = 1'b1;
            // whole register: unmasked, nf = 0 / 1 / 3 / 7, vd aligned,
            // and stores only exist with width 000
            if (mem_umop == UMOP_WHOLE &&
                (!vm_bit || !(nf_field == 3'd0 || nf_field == 3'd1 || nf_field == 3'd3 || nf_field == 3'd7) ||
                 ((vd_field & 5'(nr - 4'd1)) != 5'd0) ||
                 (info.is_store && funct3 != 3'b000)))
                decoded.reserved_encoding = 1'b1;
            // mask load / store: unmasked, EEW=8, one field
            if (mem_umop == UMOP_MASK && (!vm_bit || nf_field != 3'd0 || funct3 != 3'b000))
                decoded.reserved_encoding = 1'b1;
        end

        // vl / vtype / vlenb are read-only
        if (is_csr_access && decoded.csr_write && (csr_field[11:10] == 2'b11))
            decoded.reserved_encoding = 1'b1;

        // ---- reserved register numbers (rules that hold at any LMUL) ---

        seg_last_reg = 6'(vd_field) + 6'(nf_field);
        seg_past_v31 = (form == FORM_MEM) && (mem_umop != UMOP_WHOLE) && (seg_last_reg > 6'd31);

        if (op != VOP_NONE) begin
            // a masked instruction can't write v0, unless it writes a mask
            // or a reduction's scalar (vmsbf/if/of: not even then)
            if (decoded.v0_read && decoded.vd_write && vd_field == 5'd0 && !info.is_reduction &&
                (decoded.vd_width != EW_MASK || info.vd_no_overlap))
                decoded.reserved_operands = 1'b1;

            // vrgather, vcompress, vslideup, vslide1up, vmsbf/if/of, viota
            if (info.vd_no_overlap &&
                ((decoded.vs2_read && vd_field == vs2_field) || (decoded.vs1_read && vd_field == vs1_field)))
                decoded.reserved_operands = 1'b1;

            // vd wider than a source: they may only overlap in vd's upper
            // half, so the same base register is always reserved
            if (decoded.vd_write && !info.is_reduction &&
                ((decoded.vs2_read && vd_field == vs2_field && wider(decoded.vd_width, decoded.vs2_width)) ||
                 (decoded.vs1_read && vd_field == vs1_field && wider(decoded.vd_width, decoded.vs1_width))))
                decoded.reserved_operands = 1'b1;

            // segments can't run past v31 (EMUL >= 1 makes it worse, issue stage checks that)
            if (seg_past_v31)
                decoded.reserved_operands = 1'b1;
        end

        // ---- outside this configuration --------------------------------

        if (info.is_fp && !FP_ENABLE)
            decoded.unsupported = 1'b1;

        if (form == FORM_MEM && mem_eew == 2'd3) begin
            // EEW=64 data needs ELEN=64; EEW=64 indices also need XLEN=64
            if (mem_indexed ? ((ELEN < 64) || (XLEN < 64)) : (ELEN < 64))
                decoded.unsupported = 1'b1;
        end

        decoded.illegal = decoded.is_vector &&
                          (decoded.reserved_encoding || decoded.reserved_operands || decoded.unsupported);
    end

endmodule
