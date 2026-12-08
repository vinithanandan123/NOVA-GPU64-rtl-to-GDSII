# 25.0 ns (40 MHz) clock for 64-bit 8-lane GPU on Sky130 HD
create_clock -name clk -period 25.0 [get_ports clk]
set_input_delay  2.0 -clock clk [get_ports {rst_n imem_instr* lane_mask*}]
set_output_delay 2.0 -clock clk [all_outputs]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 [get_ports {rst_n imem_instr* lane_mask*}]
set_load 0.05 [all_outputs]
