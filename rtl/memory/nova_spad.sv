`include "nova_gpu_config.vh"

module nova_spad #(
    parameter int DATA_W    = `NOVA_DATA_WIDTH,
    parameter int NUM_BANKS = `NOVA_SPAD_BANKS,
    parameter int DEPTH     = `NOVA_SPAD_BANK_DEPTH,
    parameter int SIMD_W    = `NOVA_SIMD_WIDTH,
    parameter int ROW_AW    = 8
)(
    input  logic                 clk,
    input  logic                 we,
    input  logic [NUM_BANKS-1:0] bank_mask,
    input  logic [ROW_AW-1:0]    row_addr,
    input  logic [SIMD_W-1:0]    wdata,
    output logic [SIMD_W-1:0]    rdata
);

    genvar b;
    generate
        for (b = 0; b < NUM_BANKS; b = b + 1) begin : gen_bank
            logic [DATA_W-1:0] mem [0:DEPTH-1];

            always_ff @(posedge clk) begin
                if (we && bank_mask[b]) begin
                    mem[row_addr] <= wdata[b*DATA_W +: DATA_W];
                end
            end

            assign rdata[b*DATA_W +: DATA_W] = mem[row_addr];
        end
    endgenerate

endmodule
