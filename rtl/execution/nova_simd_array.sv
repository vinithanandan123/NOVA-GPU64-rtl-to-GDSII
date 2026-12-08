`include "nova_gpu_config.vh"

module nova_simd_array
#(
    parameter int DATA_W    = `NOVA_DATA_WIDTH,
    parameter int NUM_LANES = `NOVA_NUM_LANES,
    parameter int SIMD_W    = `NOVA_SIMD_WIDTH
)(
    input  logic                 clk,
    input  logic                 rst_n,
    input  logic [NUM_LANES-1:0] lane_mask,
    input  nova_gpu_pkg::alu_op_t              alu_op,
    input  logic                 is_mul,
    input  logic                 mul_valid_in,
    input  logic [SIMD_W-1:0]    vec_a,
    input  logic [SIMD_W-1:0]    vec_b,
    output logic [SIMD_W-1:0]    vec_result,
    output logic                 mul_valid_out,
    output logic [NUM_LANES-1:0] lane_zero_flags
);

    logic [NUM_LANES-1:0] lane_mul_valid;

    genvar l;
    generate
        for (l = 0; l < NUM_LANES; l = l + 1) begin : gen_lane
            nova_pe #(.DATA_W(DATA_W)) u_pe (
                .clk           (clk),
                .rst_n         (rst_n),
                .lane_en       (lane_mask[l]),
                .alu_op        (alu_op),
                .is_mul        (is_mul),
                .mul_valid_in  (mul_valid_in),
                .op_a          (vec_a[l*DATA_W +: DATA_W]),
                .op_b          (vec_b[l*DATA_W +: DATA_W]),
                .pe_result     (vec_result[l*DATA_W +: DATA_W]),
                .mul_valid_out (lane_mul_valid[l]),
                .zero_flag     (lane_zero_flags[l])
            );
        end
    endgenerate

    assign mul_valid_out = |lane_mul_valid;

endmodule
