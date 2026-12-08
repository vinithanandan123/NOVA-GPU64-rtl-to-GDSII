`include "nova_gpu_config.vh"

module nova_fetch #(
    parameter int PC_W = `NOVA_PC_WIDTH
)(
    input  logic            clk,
    input  logic            rst_n,
    input  logic            stall,
    input  logic            halt,
    output logic [PC_W-1:0] pc
);

    always_ff @(posedge clk) begin
        if (!rst_n)
            pc <= {PC_W{1'b0}};
        else if (!stall && !halt)
            pc <= pc + 32'd4;
    end

endmodule
