# Virtual clock for combinational NOVA-GPU64 ALU (100 MHz = 10.0 ns)
create_clock -name vclk -period 10.0

# External I/O timing budget
set_input_delay  2.0 -clock vclk [all_inputs]
set_output_delay 2.0 -clock vclk [all_outputs]

# Realistic Sky130 HD driving cell and output load
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 [all_inputs]
set_load 0.05 [all_outputs]
