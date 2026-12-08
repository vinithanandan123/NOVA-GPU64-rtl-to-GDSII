# ==========================================
# NOVA-GPU64 ALU - Initial Timing Constraints
# Sky130 HD
# ==========================================

# Virtual clock: 100 MHz
create_clock -name vclk -period 10.000

# Clock uncertainty
set_clock_uncertainty -setup 0.200 [get_clocks vclk]
set_clock_uncertainty -hold 0.050 [get_clocks vclk]

# Clock transition

# Maximum and minimum input delays
set_input_delay -clock vclk -max 2.000 [all_inputs]
set_input_delay -clock vclk -min 0.000 [all_inputs]

# Maximum and minimum output delays
set_output_delay -clock vclk -max 2.000 [all_outputs]
set_output_delay -clock vclk -min 0.000 [all_outputs]

# Input driving cell
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 [all_inputs]

# Output load: 0.05 pF
set_load 0.05 [all_outputs]
