`timescale 1ns/1ps
`include "nova_gpu_config.vh"

module tb_nova_vrf;

    logic         clk;
    logic         rst_n;
    logic [4:0]   rs1_addr, rs2_addr, rd_addr;
    logic [511:0] rs1_data, rs2_data, rd_data;
    logic         we;
    logic [7:0]   lane_mask;

    logic [511:0] exp_v1, exp_v31, exp_masked;

    int pass_cnt = 0;
    int fail_cnt = 0;

    nova_vrf dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .rs1_addr  (rs1_addr),
        .rs1_data  (rs1_data),
        .rs2_addr  (rs2_addr),
        .rs2_data  (rs2_data),
        .we        (we),
        .lane_mask (lane_mask),
        .rd_addr   (rd_addr),
        .rd_data   (rd_data)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check(input string name, input logic [511:0] got, input logic [511:0] exp);
        if (got === exp) begin
            $display("PASS: %s", name);
            pass_cnt++;
        end else begin
            $display("FAIL: %s", name);
            $display("  got = 0x%0128h", got);
            $display("  exp = 0x%0128h", exp);
            fail_cnt++;
        end
    endtask

    initial begin
        $dumpfile("build/nova_vrf.vcd");
        $dumpvars(0, tb_nova_vrf);

        $display("======================================");
        $display(" NOVA-GPU64 Vector RF Verification");
        $display("======================================");

        // Build test vectors
        for (int l = 0; l < 8; l++) begin
            exp_v1[l*64 +: 64]  = 64'h1000_0000_0000_0000 + l;
            exp_v31[l*64 +: 64] = 64'hF000_0000_0000_0000 + l;
        end

        // Init & Reset
        rst_n = 0; we = 0; lane_mask = 8'h00;
        rs1_addr = 0; rs2_addr = 0; rd_addr = 0; rd_data = 512'h0;
        @(posedge clk); #1;
        rst_n = 1;
        @(posedge clk); #1;

        // 1. Reset check
        rs1_addr = 5'd1; rs2_addr = 5'd31; #1;
        check("Reset clears V1", rs1_data, 512'h0);
        check("Reset clears V31", rs2_data, 512'h0);

        // 2. Write V0 (must remain 0)
        we = 1; lane_mask = 8'hFF; rd_addr = 5'd0; rd_data = exp_v1;
        @(posedge clk); #1;
        we = 0; rs1_addr = 5'd0; #1;
        check("V0 hardwired to zero", rs1_data, 512'h0);

        // 3. Full 8-lane write to V1 and V31 + dual read
        we = 1; lane_mask = 8'hFF; rd_addr = 5'd1; rd_data = exp_v1;
        @(posedge clk); #1;
        rd_addr = 5'd31; rd_data = exp_v31;
        @(posedge clk); #1;
        we = 0; rs1_addr = 5'd1; rs2_addr = 5'd31; #1;
        check("Dual read port 1 (V1 full 8 lanes)", rs1_data, exp_v1);
        check("Dual read port 2 (V31 full 8 lanes)", rs2_data, exp_v31);

        // 4. Partial lane-mask write (lanes 0, 2, 5, 7 updated; 1, 3, 4, 6 preserved)
        exp_masked = exp_v1;
        for (int l = 0; l < 8; l++) begin
            if (l == 0 || l == 2 || l == 5 || l == 7)
                exp_masked[l*64 +: 64] = 64'hAAAA_BBBB_CCCC_0000 + l;
        end
        we = 1; lane_mask = 8'b1010_0101; rd_addr = 5'd1;
        for (int l = 0; l < 8; l++)
            rd_data[l*64 +: 64] = 64'hAAAA_BBBB_CCCC_0000 + l;
        @(posedge clk); #1;
        we = 0; rs1_addr = 5'd1; #1;
        check("Partial lane_mask (8'b1010_0101) updates only enabled lanes", rs1_data, exp_masked);

        // 5. Write-enable=0 preserves V1
        we = 0; lane_mask = 8'hFF; rd_addr = 5'd1; rd_data = {512{1'b1}};
        @(posedge clk); #1;
        rs1_addr = 5'd1; #1;
        check("Write-enable=0 preserves V1", rs1_data, exp_masked);

        $display("--------------------------------------");
        $display("PASS = %0d", pass_cnt);
        $display("FAIL = %0d", fail_cnt);
        if (fail_cnt == 0)
            $display("NOVA-GPU64 VRF VERIFICATION: PASS");
        else
            $display("NOVA-GPU64 VRF VERIFICATION: FAIL");

        $finish;
    end

endmodule
