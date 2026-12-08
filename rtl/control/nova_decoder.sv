`include "nova_gpu_config.vh"
`include "nova_gpu_isa.vh"

module nova_decoder
(
    input  logic [31:0] instr,

    // Decoded fields
    output logic [5:0]  opcode,
    output logic [4:0]  rd,
    output logic [4:0]  rs1,
    output logic [4:0]  rs2,
    output logic [10:0] funct,

    // Control signals
    output nova_gpu_pkg::alu_op_t     alu_op,
    output logic        vrf_we,
    output logic        is_mul,
    output logic        mem_read,
    output logic        mem_write,
    output logic        wb_from_mem,
    output logic        is_halt
);

    assign opcode = instr[`NOVA_OP_MSB:`NOVA_OP_LSB];
    assign rd     = instr[`NOVA_RD_MSB:`NOVA_RD_LSB];
    assign rs1    = instr[`NOVA_RS1_MSB:`NOVA_RS1_LSB];
    assign rs2    = instr[`NOVA_RS2_MSB:`NOVA_RS2_LSB];
    assign funct  = instr[`NOVA_FUNCT_MSB:`NOVA_FUNCT_LSB];

    always_comb begin
        alu_op      = nova_gpu_pkg::ALU_ADD;
        vrf_we      = 1'b0;
        is_mul      = 1'b0;
        mem_read    = 1'b0;
        mem_write   = 1'b0;
        wb_from_mem = 1'b0;
        is_halt     = 1'b0;

        case (opcode)
            `OP_NOP:     begin end
            `OP_VADD:    begin alu_op = nova_gpu_pkg::ALU_ADD;  vrf_we = 1'b1; end
            `OP_VSUB:    begin alu_op = nova_gpu_pkg::ALU_SUB;  vrf_we = 1'b1; end
            `OP_VMUL:    begin is_mul = 1'b1;     vrf_we = 1'b1; end
            `OP_VAND:    begin alu_op = nova_gpu_pkg::ALU_AND;  vrf_we = 1'b1; end
            `OP_VOR:     begin alu_op = nova_gpu_pkg::ALU_OR;   vrf_we = 1'b1; end
            `OP_VXOR:    begin alu_op = nova_gpu_pkg::ALU_XOR;  vrf_we = 1'b1; end
            `OP_VSHL:    begin alu_op = nova_gpu_pkg::ALU_SLL;  vrf_we = 1'b1; end
            `OP_VSHR:    begin alu_op = nova_gpu_pkg::ALU_SRL;  vrf_we = 1'b1; end
            `OP_VCMP:    begin alu_op = nova_gpu_pkg::ALU_SLT;  vrf_we = 1'b1; end
            `OP_VLOAD:   begin mem_read  = 1'b1;  vrf_we = 1'b1; wb_from_mem = 1'b1; end
            `OP_VSTORE:  begin mem_write = 1'b1; end
            `OP_BARRIER: begin end
            `OP_HALT:    begin is_halt   = 1'b1; end
            default:     begin end
        endcase
    end

endmodule
