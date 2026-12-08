`include "nova_gpu_config.vh"

module nova_mul #(
    parameter int DATA_W = `NOVA_DATA_WIDTH
)(
    input  logic              clk,
    input  logic              rst_n,
    input  logic              valid_in,
    input  logic [DATA_W-1:0] a,
    input  logic [DATA_W-1:0] b,
    output logic              valid_out,
    output logic [DATA_W-1:0] result
);

    // Stage 1 registers: 32x32 partial products
    logic [63:0] p_ll_s1;
    logic [31:0] p_lh_s1;
    logic [31:0] p_hl_s1;
    logic        valid_s1;

    // Stage 2 registers: cross-term accumulation
    logic [63:0] p_ll_s2;
    logic [31:0] cross_s2;
    logic        valid_s2;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            p_ll_s1   <= 64'd0;
            p_lh_s1   <= 32'd0;
            p_hl_s1   <= 32'd0;
            valid_s1  <= 1'b0;

            p_ll_s2   <= 64'd0;
            cross_s2  <= 32'd0;
            valid_s2  <= 1'b0;

            result    <= 64'd0;
            valid_out <= 1'b0;
        end else begin
            // Stage 1: Partial products
            p_ll_s1  <= a[31:0]  * b[31:0];
            p_lh_s1  <= a[31:0]  * b[63:32];
            p_hl_s1  <= a[63:32] * b[31:0];
            valid_s1 <= valid_in;

            // Stage 2: Sum upper cross terms
            p_ll_s2  <= p_ll_s1;
            cross_s2 <= p_lh_s1 + p_hl_s1;
            valid_s2 <= valid_s1;

            // Stage 3: Final 64-bit product
            result    <= p_ll_s2 + {cross_s2, 32'd0};
            valid_out <= valid_s2;
        end
    end

endmodule
