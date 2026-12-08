`timescale 1ns/1ps

module tb_nova_alu;

    import nova_gpu_pkg::*;

    logic [63:0] operand_a;
    logic [63:0] operand_b;
    alu_op_t alu_operation;

    logic [63:0] result;
    logic zero_flag;
    logic carry_flag;
    logic overflow_flag;
    logic negative_flag;

    integer pass_count = 0;
    integer fail_count = 0;

    nova_alu #(.DATA_W(64)) dut (
        .operand_a(operand_a),
        .operand_b(operand_b),
        .alu_operation(alu_operation),
        .result(result),
        .zero_flag(zero_flag),
        .carry_flag(carry_flag),
        .overflow_flag(overflow_flag),
        .negative_flag(negative_flag)
    );

    task automatic check_result(
        input string test_name,
        input alu_op_t op,
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [63:0] expected_result,
        input logic expected_carry,
        input logic expected_overflow
    );

        logic expected_zero;
        logic expected_negative;

        begin
            alu_operation = op;
            operand_a = a;
            operand_b = b;

            expected_zero = (expected_result == 64'b0);
            expected_negative = expected_result[63];

            #1;

            if ((result === expected_result) &&
                (zero_flag === expected_zero) &&
                (carry_flag === expected_carry) &&
                (overflow_flag === expected_overflow) &&
                (negative_flag === expected_negative)) begin

                $display("PASS: %s", test_name);
                pass_count = pass_count + 1;

            end else begin

                $display("FAIL: %s", test_name);

                $display("Expected result=%h Z=%b C=%b V=%b N=%b",
                    expected_result, expected_zero, expected_carry,
                    expected_overflow, expected_negative);

                $display("Actual   result=%h Z=%b C=%b V=%b N=%b",
                    result, zero_flag, carry_flag,
                    overflow_flag, negative_flag);

                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin

        $dumpfile("build/nova_alu.vcd");
        $dumpvars(0, tb_nova_alu);

        $display("======================================");
        $display(" NOVA-GPU64 64-bit ALU Verification");
        $display("======================================");

        check_result("ADD basic", ALU_ADD,
            64'd10, 64'd20, 64'd30, 0, 0);

        check_result("ADD carry", ALU_ADD,
            64'hFFFF_FFFF_FFFF_FFFF, 64'd1,
            64'h0000_0000_0000_0000, 1, 0);

        check_result("ADD signed overflow", ALU_ADD,
            64'h7FFF_FFFF_FFFF_FFFF, 64'd1,
            64'h8000_0000_0000_0000, 0, 1);

        check_result("SUB basic", ALU_SUB,
            64'd9, 64'd4, 64'd5, 1, 0);

        check_result("SUB borrow", ALU_SUB,
            64'd3, 64'd5,
            64'hFFFF_FFFF_FFFF_FFFE, 0, 0);

        check_result("AND", ALU_AND,
            64'hF0F0, 64'h0FF0, 64'h00F0, 0, 0);

        check_result("OR", ALU_OR,
            64'hF000, 64'h00F0, 64'hF0F0, 0, 0);

        check_result("XOR", ALU_XOR,
            64'hAAAA, 64'hFFFF, 64'h5555, 0, 0);

        check_result("Shift left", ALU_SLL,
            64'd1, 64'd4, 64'd16, 0, 0);

        check_result("Shift right", ALU_SRL,
            64'h8000_0000_0000_0000, 64'd63,
            64'd1, 0, 0);

        check_result("Signed less-than", ALU_SLT,
            64'hFFFF_FFFF_FFFF_FFFF, 64'd1,
            64'd1, 0, 0);

        check_result("Unsigned less-than", ALU_SLTU,
            64'hFFFF_FFFF_FFFF_FFFF, 64'd1,
            64'd0, 0, 0);

        check_result("PASS A", ALU_PASS,
            64'h1234_5678_9ABC_DEF0, 64'd0,
            64'h1234_5678_9ABC_DEF0, 0, 0);

        $display("--------------------------------------");
        $display("PASS = %0d", pass_count);
        $display("FAIL = %0d", fail_count);

        if (fail_count == 0) begin
            $display("NOVA-GPU64 ALU VERIFICATION: PASS");
            $finish;
        end else begin
            $fatal(1, "NOVA-GPU64 ALU VERIFICATION: FAIL");
        end

    end

endmodule
