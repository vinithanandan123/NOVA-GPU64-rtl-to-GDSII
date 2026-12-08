`timescale 1ns/1ps
`include "nova_gpu_config.vh"

module tb_nova_srf;

    logic        clk;
    logic        rst_n;
    logic [3:0]  rs1_addr, rs2_addr, rd_addr;
    logic [63:0] rs1_data, rs2_data, rd_data;
    logic        we;

    int pass_cnt = 0;
    int fail_cnt = 0;

    nova_srf dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .rs1_addr (rs1_addr),
        .rs1_data (rs1_data),
        .rs2_addr (rs2_addr),
        .rs2_data (rs2_data),
        .we       (we),
        .rd_addr  (rd_addr),
        .rd_data  (rd_data)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check(input string name, input logic [63:0] got, input logic [63:0] exp);
        if (got === exp) begin
            $display("PASS: %s", name);
            pass_cnt++;
        end else begin
            $display("FAIL: %s | got=0x%016h exp=0x%016h", name, got, exp);
            fail_cnt++;
        end
    endtask

    initial begin
        $dumpfile("build/nova_srf.vcd");
        $dumpvars(0, tb_nova_srf);

        $display("======================================");
        $display(" NOVA-GPU64 Scalar RF Verification");
        $display("======================================");

        // Init & Reset
        rst_n = 0; we = 0; rs1_addr = 0; rs2_addr = 0; rd_addr = 0; rd_data = 0;
        @(posedge clk); #1;
        rst_n = 1;
        @(posedge clk); #1;

        // 1. Reset check
        rs1_addr = 4'd1; rs2_addr = 4'd15; #1;
        check("Reset clears S1", rs1_data, 64'h0);
        check("Reset clears S15", rs2_data, 64'h0);

        // 2. Write S0 (must remain 0)
        we = 1; rd_addr = 4'd0; rd_data = 64'hDEADBEEF_CAFEBABE;
        @(posedge clk); #1;
        we = 0; rs1_addr = 4'd0; #1;
        check("S0 hardwired to zero", rs1_data, 64'h0);

        // 3. Write & Read S1 and S15 simultaneously
        we = 1; rd_addr = 4'd1; rd_data = 64'h11223344_55667788;
        @(posedge clk); #1;
        rd_addr = 4'd15; rd_data = 64'hAABBCCDD_EEFF0011;
        @(posedge clk); #1;
        we = 0; rs1_addr = 4'd1; rs2_addr = 4'd15; #1;
        check("Dual read port 1 (S1)", rs1_data, 64'h11223344_55667788);
        check("Dual read port 2 (S15)", rs2_data, 64'hAABBCCDD_EEFF0011);

        // 4. Write disabled must not overwrite
        we = 0; rd_addr = 4'd1; rd_data = 64'hFFFFFFFF_FFFFFFFF;
        @(posedge clk); #1;
        rs1_addr = 4'd1; #1;
        check("Write-enable=0 preserves S1", rs1_data, 64'h11223344_55667788);

        // 5. Overwrite S1
        we = 1; rd_addr = 4'd1; rd_data = 64'h01234567_89ABCDEF;
        @(posedge clk); #1;
        we = 0; rs1_addr = 4'd1; #1;
        check("Overwrite S1", rs1_data, 64'h01234567_89ABCDEF);

        $display("--------------------------------------");
        $display("PASS = %0d", pass_cnt);
        $display("FAIL = %0d", fail_cnt);
        if (fail_cnt == 0)
            $display("NOVA-GPU64 SRF VERIFICATION: PASS");
        else
            $display("NOVA-GPU64 SRF VERIFICATION: FAIL");

        $finish;
    end

endmodule
