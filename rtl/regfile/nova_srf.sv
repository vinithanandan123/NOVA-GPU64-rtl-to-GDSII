`include "nova_gpu_config.vh"

module nova_srf #(
    parameter int DATA_W   = `NOVA_DATA_WIDTH,
    parameter int NUM_REGS = `NOVA_NUM_SCALAR_REGS,
    parameter int ADDR_W   = 4
)(
    input  logic              clk,
    input  logic              rst_n,

    // Read Port 1
    input  logic [ADDR_W-1:0] rs1_addr,
    output logic [DATA_W-1:0] rs1_data,

    // Read Port 2
    input  logic [ADDR_W-1:0] rs2_addr,
    output logic [DATA_W-1:0] rs2_data,

    // Write Port
    input  logic              we,
    input  logic [ADDR_W-1:0] rd_addr,
    input  logic [DATA_W-1:0] rd_data
);

    logic [DATA_W-1:0] regs [0:NUM_REGS-1];
    integer i;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            for (i = 0; i < NUM_REGS; i = i + 1) begin
                regs[i] <= {DATA_W{1'b0}};
            end
        end else if (we && (rd_addr != {ADDR_W{1'b0}})) begin
            regs[rd_addr] <= rd_data;
        end
    end

    always_comb begin
        rs1_data = (rs1_addr == {ADDR_W{1'b0}}) ? {DATA_W{1'b0}} : regs[rs1_addr];
        rs2_data = (rs2_addr == {ADDR_W{1'b0}}) ? {DATA_W{1'b0}} : regs[rs2_addr];
    end

endmodule
