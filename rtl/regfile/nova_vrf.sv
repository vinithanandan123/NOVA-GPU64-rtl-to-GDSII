`include "nova_gpu_config.vh"

module nova_vrf #(
    parameter int DATA_W    = `NOVA_DATA_WIDTH,
    parameter int NUM_LANES = `NOVA_NUM_LANES,
    parameter int SIMD_W    = `NOVA_SIMD_WIDTH,
    parameter int NUM_REGS  = `NOVA_NUM_VECTOR_REGS,
    parameter int ADDR_W    = `NOVA_REG_ADDR_WIDTH
)(
    input  logic                 clk,
    input  logic                 rst_n,

    // Read Port 1
    input  logic [ADDR_W-1:0]    rs1_addr,
    output logic [SIMD_W-1:0]    rs1_data,

    // Read Port 2
    input  logic [ADDR_W-1:0]    rs2_addr,
    output logic [SIMD_W-1:0]    rs2_data,

    // Write Port
    input  logic                 we,
    input  logic [NUM_LANES-1:0] lane_mask,
    input  logic [ADDR_W-1:0]    rd_addr,
    input  logic [SIMD_W-1:0]    rd_data
);

    logic [SIMD_W-1:0] vregs [0:NUM_REGS-1];

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            for (int i = 0; i < NUM_REGS; i = i + 1) begin
                vregs[i] <= {SIMD_W{1'b0}};
            end
        end else if (we && (rd_addr != {ADDR_W{1'b0}})) begin
            for (int l = 0; l < NUM_LANES; l = l + 1) begin
                if (lane_mask[l]) begin
                    vregs[rd_addr][l*DATA_W +: DATA_W] <= rd_data[l*DATA_W +: DATA_W];
                end
            end
        end
    end

    always_comb begin
        rs1_data = (rs1_addr == {ADDR_W{1'b0}}) ? {SIMD_W{1'b0}} : vregs[rs1_addr];
        rs2_data = (rs2_addr == {ADDR_W{1'b0}}) ? {SIMD_W{1'b0}} : vregs[rs2_addr];
    end

endmodule
