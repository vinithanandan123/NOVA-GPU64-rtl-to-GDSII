`ifndef NOVA_GPU_CONFIG_VH
`define NOVA_GPU_CONFIG_VH

// NOVA-GPU64 Architecture Configuration

`define NOVA_DATA_WIDTH        64
`define NOVA_INSTR_WIDTH       32
`define NOVA_NUM_LANES         8
`define NOVA_SIMD_WIDTH        512

`define NOVA_NUM_VECTOR_REGS   32
`define NOVA_NUM_SCALAR_REGS   16

`define NOVA_REG_ADDR_WIDTH   5
`define NOVA_PC_WIDTH         32
`define NOVA_OPCODE_WIDTH     6

`define NOVA_PIPELINE_STAGES  5
`define NOVA_MUL_STAGES       3

// Scratchpad Configuration

`define NOVA_SPAD_BANKS       8
`define NOVA_SPAD_BANK_DEPTH  256
`define NOVA_SPAD_BANK_WIDTH  64
`define NOVA_SPAD_ADDR_WIDTH  14
`define NOVA_SPAD_BYTES       16384

`endif
