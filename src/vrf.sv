module vrf #(
    parameter int VLEN = 128
)(
    input  logic            clk,

    // read ports
    input  logic [4:0]      vs1,
    input  logic [4:0]      vs2,
    input  logic [4:0]      vs3,

    output logic [VLEN-1:0] vs1_data,
    output logic [VLEN-1:0] vs2_data,
    output logic [VLEN-1:0] vs3_data,
    output logic [VLEN-1:0] v0_data,

    // write port
    input  logic            vd_write_enable,
    input  logic [4:0]      vd,
    input  logic [VLEN-1:0] vd_data
);

    localparam int NUM_REGS = 32;

    logic [VLEN-1:0] regs [NUM_REGS];


    // ------------------------------------------------------------
    //  Write
    // ------------------------------------------------------------

    always_ff @(posedge clk) begin
        if (vd_write_enable)
            regs[vd] <= vd_data;
    end


    // ------------------------------------------------------------
    //  Read (registered, write-first)
    // ------------------------------------------------------------


    always_ff @(posedge clk) begin
        vs1_data <= (vd_write_enable && vd == vs1) ? vd_data : regs[vs1];
        vs2_data <= (vd_write_enable && vd == vs2) ? vd_data : regs[vs2];
        vs3_data <= (vd_write_enable && vd == vs3) ? vd_data : regs[vs3];
    end


    // ------------------------------------------------------------
    //  v0
    // ------------------------------------------------------------

    // Masked ops always read v0, so it needs no mux: just tap register 0.
    assign v0_data = regs[0];


    // ------------------------------------------------------------
    //  Elaboration checks
    // ------------------------------------------------------------

`ifndef SYNTHESIS
    initial begin
        if (VLEN % 32 != 0)
            $fatal(1, "vrf: VLEN (%0d) must be a multiple of 32 (4 x 32-bit lanes)", VLEN);
    end
`endif

endmodule
