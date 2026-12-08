`timescale 1ns/1ps
`include "nova_gpu_config.vh"

module tb_nova_mul;

    logic        clk;
    logic        rst_n;
    logic        valid_in;
    logic [63:0] a, b;
    logic        valid_out;
    logic [63:0] result;

    int pass_cnt = 0;
    int fail_cnt = 0;

    nova_mul dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .valid_in  (valid_in),
        .a         (a),
        .b         (b),
        .valid_out (valid_out),
        .result    (result)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check_single(
        input string       name,
        input logic [63:0] op_a,
        input logic [63:0] op_b,
        input logic [63:0] exp
    );
        // Apply input for 1 cycle
        @(negedge clk);
        valid_in = 1'b1; a = op_a; b = op_b;
        @(negedge clk);
        valid_in = 1'b0; a = 64'd0; b = 64'd0;

        // Wait remaining 2 cycles (total 3 posedges)
        @(negedge clk);
        @(negedge clk);

        if (valid_out === 1'b1 && result === exp) begin
            $display("PASS: %s", name);
            pass_cnt++;
        end else begin
            $display("FAIL: %s | valid=%b got=0x%016h exp=0x%016h", name, valid_out, result, exp);
            fail_cnt++;
        end
    endtask

    initial begin
        $dumpfile("build/nova_mul.vcd");
        $dumpvars(0, tb_nova_mul);

        $display("======================================");
        $display(" NOVA-GPU64 3-Stage MUL Verification");
        $display("======================================");

        rst_n = 0; valid_in = 0; a = 0; b = 0;
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // Single-issue tests (verify exact 3-cycle latency)
        check_single("Basic positive (12 * 15)",        64'd12,                  64'd15,                  64'd180);
        check_single("Multiply by zero",                64'd0,                   64'h1234_5678_9ABC_DEF0, 64'd0);
        check_single("32-bit boundary crossing",        64'h0000_0001_0000_0000, 64'd5,                   64'h0000_0005_0000_0000);
        check_single("Signed neg * pos (-7 * 6)",       -64'sd7,                 64'sd6,                  -64'sd42);
        check_single("Signed neg * neg (-100 * -200)",  -64'sd100,               -64'sd200,               64'd20000);
        check_single("64-bit wrap (-1 * -1 = 1)",       64'hFFFF_FFFF_FFFF_FFFF, 64'hFFFF_FFFF_FFFF_FFFF, 64'd1);

        // Back-to-back pipelined throughput test (4 consecutive ops)
        @(negedge clk); valid_in = 1; a = 64'd3;  b = 64'd10; // cycle 0 -> out cycle 3 (30)
        @(negedge clk); valid_in = 1; a = 64'd4;  b = 64'd10; // cycle 1 -> out cycle 4 (40)
        @(negedge clk); valid_in = 1; a = 64'd5;  b = 64'd10; // cycle 2 -> out cycle 5 (50)
        @(negedge clk); valid_in = 1; a = 64'd6;  b = 64'd10; // cycle 3 -> out cycle 6 (60)
        if (valid_out === 1'b1 && result === 64'd30) begin $display("PASS: Pipeline back-to-back #1"); pass_cnt++; end
        else begin $display("FAIL: Pipeline back-to-back #1 | got=%0d exp=30", result); fail_cnt++; end

        @(negedge clk); valid_in = 0; a = 0; b = 0;
        if (valid_out === 1'b1 && result === 64'd40) begin $display("PASS: Pipeline back-to-back #2"); pass_cnt++; end
        else begin $display("FAIL: Pipeline back-to-back #2 | got=%0d exp=40", result); fail_cnt++; end

        @(negedge clk);
        if (valid_out === 1'b1 && result === 64'd50) begin $display("PASS: Pipeline back-to-back #3"); pass_cnt++; end
        else begin $display("FAIL: Pipeline back-to-back #3 | got=%0d exp=50", result); fail_cnt++; end

        @(negedge clk);
        if (valid_out === 1'b1 && result === 64'd60) begin $display("PASS: Pipeline back-to-back #4"); pass_cnt++; end
        else begin $display("FAIL: Pipeline back-to-back #4 | got=%0d exp=60", result); fail_cnt++; end

        $display("--------------------------------------");
        $display("PASS = %0d", pass_cnt);
        $display("FAIL = %0d", fail_cnt);
        if (fail_cnt == 0)
            $display("NOVA-GPU64 MUL VERIFICATION: PASS");
        else
            $display("NOVA-GPU64 MUL VERIFICATION: FAIL");

        $finish;
    end

endmodule
