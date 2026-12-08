`include "nova_gpu_config.vh"
`include "nova_gpu_isa.vh"

module nova_gpu_top
#(
    parameter int SIMD_W    = `NOVA_SIMD_WIDTH,
    parameter int NUM_LANES = `NOVA_NUM_LANES
)(
    input  logic                 clk,
    input  logic                 rst_n,

    // Instruction memory interface
    output logic [31:0]          imem_pc,
    input  logic [31:0]          imem_instr,

    // Active lane predicate mask
    input  logic [NUM_LANES-1:0] lane_mask,

    // Status & Debug outputs
    output logic                 halted,
    output logic                 wb_valid,
    output logic [4:0]           wb_rd,
    output logic [SIMD_W-1:0]    wb_data
);

    // =========================================================================
    // Control & Hazard Signals
    // =========================================================================
    logic       pc_stall, if_id_stall, id_ex_stall, id_ex_flush;
    logic [1:0] fwd_a, fwd_b;
    logic       id_is_halt;
    logic       mul_valid_out;
    logic       mul_started;

    // =========================================================================
    // STAGE 1: IF (Instruction Fetch)
    // =========================================================================
    nova_fetch u_fetch (
        .clk   (clk),
        .rst_n (rst_n),
        .stall (pc_stall),
        .halt  (halted),
        .pc    (imem_pc)
    );

    // IF/ID Pipeline Register
    logic [31:0] if_id_instr;
    always_ff @(posedge clk) begin
        if (!rst_n)
            if_id_instr <= 32'd0;
        else if (!if_id_stall && !halted)
            if_id_instr <= imem_instr;
    end

    // =========================================================================
    // STAGE 2: ID (Decode + Vector Register File Read)
    // =========================================================================
    logic [5:0]  id_opcode;
    logic [4:0]  id_rd, id_rs1, id_rs2;
    logic [10:0] id_funct;
    nova_gpu_pkg::alu_op_t     id_alu_op;
    logic        id_vrf_we, id_is_mul, id_mem_read, id_mem_write, id_wb_from_mem;

    nova_decoder u_decoder (
        .instr       (if_id_instr),
        .opcode      (id_opcode),
        .rd          (id_rd),
        .rs1         (id_rs1),
        .rs2         (id_rs2),
        .funct       (id_funct),
        .alu_op      (id_alu_op),
        .vrf_we      (id_vrf_we),
        .is_mul      (id_is_mul),
        .mem_read    (id_mem_read),
        .mem_write   (id_mem_write),
        .wb_from_mem (id_wb_from_mem),
        .is_halt     (id_is_halt)
    );

    logic [SIMD_W-1:0] id_vrf_rs1_data, id_vrf_rs2_data;
    logic              mem_wb_vrf_we;
    logic [4:0]        mem_wb_rd;
    logic [SIMD_W-1:0] mem_wb_data;

    nova_vrf u_vrf (
        .clk       (clk),
        .rst_n     (rst_n),
        .rs1_addr  (id_rs1),
        .rs1_data  (id_vrf_rs1_data),
        .rs2_addr  (id_rs2),
        .rs2_data  (id_vrf_rs2_data),
        .we        (mem_wb_vrf_we),
        .lane_mask (lane_mask),
        .rd_addr   (mem_wb_rd),
        .rd_data   (mem_wb_data)
    );

    // ID/EX Pipeline Register
    nova_gpu_pkg::alu_op_t           id_ex_alu_op;
    logic              id_ex_vrf_we, id_ex_is_mul, id_ex_mem_read, id_ex_mem_write, id_ex_wb_from_mem, id_ex_is_halt;
    logic [4:0]        id_ex_rd, id_ex_rs1, id_ex_rs2;
    logic [7:0]        id_ex_mem_row;
    logic [SIMD_W-1:0] id_ex_op_a, id_ex_op_b;

    always_ff @(posedge clk) begin
        if (!rst_n || id_ex_flush) begin
            id_ex_alu_op      <= nova_gpu_pkg::ALU_ADD;
            id_ex_vrf_we      <= 1'b0;
            id_ex_is_mul      <= 1'b0;
            id_ex_mem_read    <= 1'b0;
            id_ex_mem_write   <= 1'b0;
            id_ex_wb_from_mem <= 1'b0;
            id_ex_is_halt     <= 1'b0;
            id_ex_rd          <= 5'd0;
            id_ex_rs1         <= 5'd0;
            id_ex_rs2         <= 5'd0;
            id_ex_mem_row     <= 8'd0;
            id_ex_op_a        <= {SIMD_W{1'b0}};
            id_ex_op_b        <= {SIMD_W{1'b0}};
        end else if (!id_ex_stall) begin
            id_ex_alu_op      <= id_alu_op;
            id_ex_vrf_we      <= id_vrf_we;
            id_ex_is_mul      <= id_is_mul;
            id_ex_mem_read    <= id_mem_read;
            id_ex_mem_write   <= id_mem_write;
            id_ex_wb_from_mem <= id_wb_from_mem;
            id_ex_is_halt     <= id_is_halt;
            id_ex_rd          <= id_rd;
            id_ex_rs1         <= id_rs1;
            id_ex_rs2         <= id_rs2;
            id_ex_mem_row     <= id_funct[7:0];
            id_ex_op_a        <= (mem_wb_vrf_we && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_rs1)) ? mem_wb_data : id_vrf_rs1_data;
            id_ex_op_b        <= (mem_wb_vrf_we && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_rs2)) ? mem_wb_data : id_vrf_rs2_data;
        end
    end

    // =========================================================================
    // STAGE 3: EX (Forwarding + 8-Lane SIMD Execution)
    // =========================================================================
    logic [SIMD_W-1:0] ex_mem_alu_res;
    logic [SIMD_W-1:0] ex_op_a_fwd, ex_op_b_fwd;
    logic [SIMD_W-1:0] simd_result;
    logic [NUM_LANES-1:0] simd_zero_flags;

    always_comb begin
        case (fwd_a)
            2'b01:   ex_op_a_fwd = ex_mem_alu_res;
            2'b10:   ex_op_a_fwd = mem_wb_data;
            default: ex_op_a_fwd = id_ex_op_a;
        endcase
        case (fwd_b)
            2'b01:   ex_op_b_fwd = ex_mem_alu_res;
            2'b10:   ex_op_b_fwd = mem_wb_data;
            default: ex_op_b_fwd = id_ex_op_b;
        endcase
    end

    // Issue exactly 1 pulse to 3-stage multiplier per VMUL instruction
    always_ff @(posedge clk) begin
        if (!rst_n)
            mul_started <= 1'b0;
        else if (id_ex_is_mul && !mul_started)
            mul_started <= 1'b1;
        else if (mul_valid_out)
            mul_started <= 1'b0;
    end

    nova_simd_array u_simd (
        .clk             (clk),
        .rst_n           (rst_n),
        .lane_mask       (lane_mask),
        .alu_op          (id_ex_alu_op),
        .is_mul          (id_ex_is_mul),
        .mul_valid_in    (id_ex_is_mul && !mul_started),
        .vec_a           (ex_op_a_fwd),
        .vec_b           (ex_op_b_fwd),
        .vec_result      (simd_result),
        .mul_valid_out   (mul_valid_out),
        .lane_zero_flags (simd_zero_flags)
    );

    // EX/MEM Pipeline Register
    logic              ex_mem_vrf_we, ex_mem_mem_read, ex_mem_mem_write, ex_mem_wb_from_mem, ex_mem_is_halt;
    logic [4:0]        ex_mem_rd;
    logic [7:0]        ex_mem_mem_row;
    logic [SIMD_W-1:0] ex_mem_store_data;

    always_ff @(posedge clk) begin
        if (!rst_n || id_ex_stall) begin
            ex_mem_vrf_we      <= 1'b0;
            ex_mem_mem_read    <= 1'b0;
            ex_mem_mem_write   <= 1'b0;
            ex_mem_wb_from_mem <= 1'b0;
            ex_mem_is_halt     <= 1'b0;
            ex_mem_rd          <= 5'd0;
            ex_mem_mem_row     <= 8'd0;
            ex_mem_alu_res     <= {SIMD_W{1'b0}};
            ex_mem_store_data  <= {SIMD_W{1'b0}};
        end else begin
            ex_mem_vrf_we      <= id_ex_vrf_we;
            ex_mem_mem_read    <= id_ex_mem_read;
            ex_mem_mem_write   <= id_ex_mem_write;
            ex_mem_wb_from_mem <= id_ex_wb_from_mem;
            ex_mem_is_halt     <= id_ex_is_halt;
            ex_mem_rd          <= id_ex_rd;
            ex_mem_mem_row     <= id_ex_mem_row;
            ex_mem_alu_res     <= simd_result;
            ex_mem_store_data  <= ex_op_b_fwd;
        end
    end

    // =========================================================================
    // STAGE 4: MEM (Load/Store Unit + 8-Bank Scratchpad)
    // =========================================================================
    logic [SIMD_W-1:0] mem_load_data;

    nova_lsu u_lsu (
        .clk           (clk),
        .mem_read      (ex_mem_mem_read),
        .mem_write     (ex_mem_mem_write),
        .lane_mask     (lane_mask),
        .base_row_addr (ex_mem_mem_row),
        .store_data    (ex_mem_store_data),
        .load_data     (mem_load_data)
    );

    // MEM/WB Pipeline Register
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            mem_wb_vrf_we <= 1'b0;
            mem_wb_rd     <= 5'd0;
            mem_wb_data   <= {SIMD_W{1'b0}};
            halted        <= 1'b0;
        end else begin
            mem_wb_vrf_we <= ex_mem_vrf_we;
            mem_wb_rd     <= ex_mem_rd;
            mem_wb_data   <= ex_mem_wb_from_mem ? mem_load_data : ex_mem_alu_res;
            if (ex_mem_is_halt)
                halted <= 1'b1;
        end
    end

    // =========================================================================
    // Hazard & Forwarding Control
    // =========================================================================
    nova_hazard_forward u_haz_fwd (
        .id_ex_mem_read (id_ex_mem_read),
        .id_ex_rd       (id_ex_rd),
        .if_id_rs1      (id_rs1),
        .if_id_rs2      (id_rs2),
        .id_ex_is_mul   (id_ex_is_mul),
        .mul_valid_out  (mul_valid_out),
        .id_ex_rs1      (id_ex_rs1),
        .id_ex_rs2      (id_ex_rs2),
        .ex_mem_vrf_we  (ex_mem_vrf_we),
        .ex_mem_rd      (ex_mem_rd),
        .mem_wb_vrf_we  (mem_wb_vrf_we),
        .mem_wb_rd      (mem_wb_rd),
        .pc_stall       (pc_stall),
        .if_id_stall    (if_id_stall),
        .id_ex_stall    (id_ex_stall),
        .id_ex_flush    (id_ex_flush),
        .fwd_a          (fwd_a),
        .fwd_b          (fwd_b)
    );

    assign wb_valid = mem_wb_vrf_we;
    assign wb_rd    = mem_wb_rd;
    assign wb_data  = mem_wb_data;

endmodule
