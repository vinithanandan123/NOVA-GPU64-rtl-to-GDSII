module nova_alu #(
    parameter int DATA_W = 64
) (
    input  logic [DATA_W-1:0] operand_a,
    input  logic [DATA_W-1:0] operand_b,
    input  nova_gpu_pkg::alu_op_t alu_operation,

    output logic [DATA_W-1:0] result,
    output logic zero_flag,
    output logic carry_flag,
    output logic overflow_flag,
    output logic negative_flag
);

    logic [DATA_W:0] arithmetic_ext;

    always @(*) begin

        result         = '0;
        arithmetic_ext = '0;
        carry_flag     = 1'b0;
        overflow_flag  = 1'b0;

        case (alu_operation)

            nova_gpu_pkg::ALU_ADD: begin
                arithmetic_ext =
                    {1'b0, operand_a} + {1'b0, operand_b};

                result = arithmetic_ext[DATA_W-1:0];
                carry_flag = arithmetic_ext[DATA_W];

                overflow_flag =
                    (~(operand_a[DATA_W-1] ^ operand_b[DATA_W-1]))
                    & (result[DATA_W-1] ^ operand_a[DATA_W-1]);
            end

            nova_gpu_pkg::ALU_SUB: begin
                arithmetic_ext =
                    {1'b0, operand_a} - {1'b0, operand_b};

                result = arithmetic_ext[DATA_W-1:0];

                // C=1 means no unsigned borrow.
                carry_flag = (operand_a >= operand_b);

                overflow_flag =
                    (operand_a[DATA_W-1] ^ operand_b[DATA_W-1])
                    & (result[DATA_W-1] ^ operand_a[DATA_W-1]);
            end

            nova_gpu_pkg::ALU_AND:
                result = operand_a & operand_b;

            nova_gpu_pkg::ALU_OR:
                result = operand_a | operand_b;

            nova_gpu_pkg::ALU_XOR:
                result = operand_a ^ operand_b;

            nova_gpu_pkg::ALU_SLL:
                result = operand_a << operand_b[5:0];

            nova_gpu_pkg::ALU_SRL:
                result = operand_a >> operand_b[5:0];

            nova_gpu_pkg::ALU_SLT:
                result = {{(DATA_W-1){1'b0}},
                          ($signed(operand_a) < $signed(operand_b))};

            nova_gpu_pkg::ALU_SLTU:
                result = {{(DATA_W-1){1'b0}},
                          (operand_a < operand_b)};

            nova_gpu_pkg::ALU_PASS:
                result = operand_a;

            default: begin
                result = '0;
                carry_flag = 1'b0;
                overflow_flag = 1'b0;
            end

        endcase
    end

    always @(*) begin
        zero_flag = (result == '0);
        negative_flag = result[DATA_W-1];
    end

endmodule
