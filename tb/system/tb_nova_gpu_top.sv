`timescale 1ns/1ps
`include "nova_gpu_config.vh"
`include "nova_gpu_isa.vh"

module tb_nova_gpu_top;

    logic         clk;
    logic         rst_n;
    logic [31:0]  imem_pc;
    logic [31:0]  imem_instr;
    logic [7:0]   lane_mask;
    logic         halted;
    logic         wb_valid;
    logic [4:0]   wb_rd;
    logic [511:0] wb_data;

    logic [31:0] imem [0:31];

    nova_gpu_top dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .imem_pc    (imem_pc),
        .imem_instr (imem_instr),
        .lane_mask  (lane_mask),
        .halted     (halted),
        .wb_valid   (wb_valid),
        .wb_rd      (wb_rd),
        .wb_data    (wb_data)
    );

    assign imem_instr = imem[imem_pc[6:2]];

    initial clk = 0;
    always #5 clk = ~clk;

    function automatic logic [31:0] enc(
        input logic [5:0]  op,
        input logic [4:0]  rd,
        input logic [4:0]  rs1,
        input logic [4:0]  rs2,
        input logic [10:0] funct
    );
        return {op, rd, rs1, rs2, funct};
    endfunction

    int pass_cnt = 0;
    int fail_cnt = 0;

    initial begin
        $dumpfile("build/nova_gpu_top.vcd");
        $dumpvars(0, tb_nova_gpu_top);

        // Initialize instruction memory with NOPs
        for (int i = 0; i < 32; i++) imem[i] = enc(`OP_NOP, 0, 0, 0, 0);

        // Program:
        // 0: VLOAD  V1, row 0       -> V1[l] = 10 + l
        // 1: VLOAD  V2, row 1       -> V2[l] = 2
        // 2: VADD   V3, V1, V2      -> V3[l] = 12 + l  (tests Load-Use hazard + Forwarding)
        // 3: VMUL   V4, V3, V2      -> V4[l] = (12 + l) * 2 (tests 3-stage MUL stall + Forwarding)
        // 4: VSTORE V4, row 2       -> SPAD[row 2] = V4
        // 5: HALT
        imem[0] = enc(`OP_VLOAD,  5'd1, 5'd0, 5'd0, 11'd0);
        imem[1] = enc(`OP_VLOAD,  5'd2, 5'd0, 5'd0, 11'd1);
        imem[2] = enc(`OP_VADD,   5'd3, 5'd1, 5'd2, 11'd0);
        imem[3] = enc(`OP_VMUL,   5'd4, 5'd3, 5'd2, 11'd0);
        imem[4] = enc(`OP_VSTORE, 5'd0, 5'd0, 5'd4, 11'd2);
        imem[5] = enc(`OP_HALT,   5'd0, 5'd0, 5'd0, 11'd0);

        // Preload Scratchpad row 0 and row 1 across all 8 banks
        dut.u_lsu.u_spad.gen_bank[0].mem[0] = 64'd10; dut.u_lsu.u_spad.gen_bank[0].mem[1] = 64'd2;
        dut.u_lsu.u_spad.gen_bank[1].mem[0] = 64'd11; dut.u_lsu.u_spad.gen_bank[1].mem[1] = 64'd2;
        dut.u_lsu.u_spad.gen_bank[2].mem[0] = 64'd12; dut.u_lsu.u_spad.gen_bank[2].mem[1] = 64'd2;
        dut.u_lsu.u_spad.gen_bank[3].mem[0] = 64'd13; dut.u_lsu.u_spad.gen_bank[3].mem[1] = 64'd2;
        dut.u_lsu.u_spad.gen_bank[4].mem[0] = 64'd14; dut.u_lsu.u_spad.gen_bank[4].mem[1] = 64'd2;
        dut.u_lsu.u_spad.gen_bank[5].mem[0] = 64'd15; dut.u_lsu.u_spad.gen_bank[5].mem[1] = 64'd2;
        dut.u_lsu.u_spad.gen_bank[6].mem[0] = 64'd16; dut.u_lsu.u_spad.gen_bank[6].mem[1] = 64'd2;
        dut.u_lsu.u_spad.gen_bank[7].mem[0] = 64'd17; dut.u_lsu.u_spad.gen_bank[7].mem[1] = 64'd2;

        rst_n = 0;
        lane_mask = 8'hFF;
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // Run until HALT or timeout
        for (int cyc = 0; cyc < 50 && !halted; cyc++) begin
            @(posedge clk);
        end

        $display("======================================");
        $display(" NOVA-GPU64 Full System Verification");
        $display("======================================");

        if (halted) begin $display("PASS: GPU reached OP_HALT"); pass_cnt++; end
        else        begin $display("FAIL: GPU did not halt");    fail_cnt++; end

        // Verify V3 (VADD result) and V4 (VMUL result) across all 8 lanes
        for (int l = 0; l < 8; l++) begin
            logic [63:0] got_v3, got_v4, exp_v3, exp_v4;
            got_v3 = dut.u_vrf.vregs[3][l*64 +: 64];
            got_v4 = dut.u_vrf.vregs[4][l*64 +: 64];
            exp_v3 = 64'd12 + l;
            exp_v4 = (64'd12 + l) * 64'd2;

            if (got_v3 === exp_v3 && got_v4 === exp_v4) begin
                $display("PASS: Lane %0d | VADD=%0d VMUL=%0d", l, got_v3, got_v4);
                pass_cnt++;
            end else begin
                $display("FAIL: Lane %0d | VADD got=%0d exp=%0d | VMUL got=%0d exp=%0d",
                         l, got_v3, exp_v3, got_v4, exp_v4);
                fail_cnt++;
            end
        end


        // Verify VSTORE wrote V4 (24..38) into Scratchpad row 2 across all 8 banks
        begin
            logic [63:0] spad_row2 [0:7];
            spad_row2[0] = dut.u_lsu.u_spad.gen_bank[0].mem[2];
            spad_row2[1] = dut.u_lsu.u_spad.gen_bank[1].mem[2];
            spad_row2[2] = dut.u_lsu.u_spad.gen_bank[2].mem[2];
            spad_row2[3] = dut.u_lsu.u_spad.gen_bank[3].mem[2];
            spad_row2[4] = dut.u_lsu.u_spad.gen_bank[4].mem[2];
            spad_row2[5] = dut.u_lsu.u_spad.gen_bank[5].mem[2];
            spad_row2[6] = dut.u_lsu.u_spad.gen_bank[6].mem[2];
            spad_row2[7] = dut.u_lsu.u_spad.gen_bank[7].mem[2];
            for (int b = 0; b < 8; b++) begin
                logic [63:0] exp_s;
                exp_s = (64'd12 + b) * 64'd2;
                if (spad_row2[b] === exp_s) begin
                    $display("PASS: Bank %0d | VSTORE row2=%0d", b, spad_row2[b]);
                    pass_cnt++;
                end else begin
                    $display("FAIL: Bank %0d | VSTORE row2 got=%0d exp=%0d", b, spad_row2[b], exp_s);
                    fail_cnt++;
                end
            end
        end

        $display("--------------------------------------");
        $display("PASS = %0d | FAIL = %0d", pass_cnt, fail_cnt);
        if (fail_cnt == 0)
            $display("NOVA-GPU64 FULL SYSTEM: PASS");
        else
            $display("NOVA-GPU64 FULL SYSTEM: FAIL");

        $finish;
    end

endmodule
