# NOVA-GPU64 Architecture Specification

## 1. Project Overview
NOVA-GPU64 is a custom 64-bit SIMD GPU processor architecture.
It uses eight processing lanes to execute vector operations.

## 2. Processor Configuration
- Architecture: Custom SIMD GPU
- Datapath width: 64 bits
- Number of processing lanes: 8
- Total SIMD datapath width: 512 bits
- Instruction width: 32 bits
- Pipeline stages: 5

## 3. Processing Elements
The processor contains eight processing elements:
PE0, PE1, PE2, PE3, PE4, PE5, PE6 and PE7.

Each processing element contains:
- 64-bit ALU
- 32 vector registers
- Each vector register is 64 bits wide

## 4. Register Architecture
- Vector registers: 32 per processing lane
- Vector register width: 64 bits
- Scalar registers: 16
- Scalar register width and port configuration:
  To be finalised during RTL microarchitecture design.

## 5. Pipeline Architecture
The main pipeline contains five stages:
1. IF - Instruction Fetch
2. ID - Instruction Decode
3. EX - Execute
4. MEM - Memory Access
5. WB - Write Back

The multiplier has three internal pipeline stages.
Its latency and stall/forwarding behaviour must be verified during integration.

## 6. Arithmetic and Logic Unit
The initial ALU supports:
- Addition
- Subtraction
- Bitwise AND
- Bitwise OR
- Bitwise XOR
- Logical Shift Left
- Logical Shift Right
- Comparison
- Zero, Carry and Overflow flags

## 7. Instruction Architecture
Instruction width: 32 bits.

Initial R-type field layout:
- OPCODE: [31:26] = 6 bits
- RD:     [25:21] = 5 bits
- RS1:    [20:16] = 5 bits
- RS2:    [15:11] = 5 bits
- FUNCT:  [10:0]  = 11 bits

Load/store immediate formats and control-flow formats
must be specified before implementing the complete decoder.

## 8. Memory Architecture
Scratchpad memory:
- Total capacity: 16 KB
- Number of banks: 8
- Bank depth: 256 words
- Word width: 64 bits
- Total capacity: 8 x 256 x 64 bits

Physical implementation may use SRAM macros or another
memory implementation, depending on PDK availability.

## 9. Control Subsystem
- Program Counter
- Instruction Fetch
- Instruction Decoder
- Instruction Scheduler
- Lane Mask Controller
- Pipeline Hazard Controller

## 10. Development Flow
Architecture Specification
-> RTL Design
-> Unit Simulation
-> Module Verification
-> SIMD Integration
-> Pipeline Integration
-> Functional Verification
-> Front-End Completion
-> Synthesis and Back-End Implementation

## 11. Design Status
This document defines the initial architecture baseline.
Detailed ISA semantics, memory addressing, register-file
ports, pipeline hazards and multiplier behaviour remain
to be finalised and verified during Front-End development.
