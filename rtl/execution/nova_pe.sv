`include "nova_gpu_config.vh"

module nova_pe
#(
    parameter int DATA_W = `NOVA_DATA_WIDTH
)(
    input  logic              clk,
    input  logic              rst_n,
    input  logic              lane_en,
    input  nova_gpu_pkg::alu_op_t           alu_op,
    input  logic              is_mul,
    input  logic              mul_valid_in,
    input  logic [DATA_W-1:0] op_a,
    input  logic [DATA_W-1:0] op_b,
    output logic [DATA_W-1:0] pe_result,
    output logic              mul_valid_out,
    output logic              zero_flag
);

    logic [DATA_W-1:0] alu_res;
    logic [DATA_W-1:0] mul_res;
    logic              neg_f, carry_f, ovf_f;

    // 1-cycle 64-bit ALU
    nova_alu u_alu (
        .operand_a     (op_a),
        .operand_b     (op_b),
        .alu_operation (alu_op),
        .result        (alu_res),
        .zero_flag     (zero_flag),
        .negative_flag (neg_f),
        .carry_flag    (carry_f),
        .overflow_flag (ovf_f)
    );

    // 3-stage pipelined 64-bit Multiplier
    nova_mul #(.DATA_W(DATA_W)) u_mul (
        .clk       (clk),
        .rst_n     (rst_n),
        .valid_in  (mul_valid_in && lane_en),
        .a         (op_a),
        .b         (op_b),
        .valid_out (mul_valid_out),
        .result    (mul_res)
    );

    always_comb begin
        if (!lane_en)
            pe_result = {DATA_W{1'b0}};
        else if (is_mul)
            pe_result = mul_res;
        else
            pe_result = alu_res;
    end

endmodule
