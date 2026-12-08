`include "nova_gpu_config.vh"

module nova_lsu #(
    parameter int NUM_LANES = `NOVA_NUM_LANES,
    parameter int SIMD_W    = `NOVA_SIMD_WIDTH,
    parameter int ROW_AW    = 8
)(
    input  logic                 clk,
    input  logic                 mem_read,
    input  logic                 mem_write,
    input  logic [NUM_LANES-1:0] lane_mask,
    input  logic [ROW_AW-1:0]    base_row_addr,
    input  logic [SIMD_W-1:0]    store_data,
    output logic [SIMD_W-1:0]    load_data
);

    logic [SIMD_W-1:0] spad_rdata;

    nova_spad #(
        .ROW_AW(ROW_AW)
    ) u_spad (
        .clk       (clk),
        .we        (mem_write),
        .bank_mask (lane_mask),
        .row_addr  (base_row_addr),
        .wdata     (store_data),
        .rdata     (spad_rdata)
    );

    assign load_data = mem_read ? spad_rdata : {SIMD_W{1'b0}};

endmodule
