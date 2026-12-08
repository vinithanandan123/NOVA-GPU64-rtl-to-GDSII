`ifndef NOVA_GPU_ISA_VH
`define NOVA_GPU_ISA_VH

// Instruction bit fields

`define NOVA_OP_MSB     31
`define NOVA_OP_LSB     26

`define NOVA_RD_MSB     25
`define NOVA_RD_LSB     21

`define NOVA_RS1_MSB    20
`define NOVA_RS1_LSB    16

`define NOVA_RS2_MSB    15
`define NOVA_RS2_LSB    11

`define NOVA_FUNCT_MSB  10
`define NOVA_FUNCT_LSB  0

// Custom GPU Opcodes

`define OP_NOP      6'b000000
`define OP_VADD     6'b000001
`define OP_VSUB     6'b000010
`define OP_VMUL     6'b000011
`define OP_VAND     6'b000100
`define OP_VOR      6'b000101
`define OP_VXOR     6'b000110
`define OP_VSHL     6'b000111
`define OP_VSHR     6'b001000
`define OP_VCMP     6'b001001
`define OP_VMAC     6'b001010
`define OP_VLOAD    6'b001011
`define OP_VSTORE   6'b001100
`define OP_BARRIER  6'b001101
`define OP_HALT     6'b111111

`endif
