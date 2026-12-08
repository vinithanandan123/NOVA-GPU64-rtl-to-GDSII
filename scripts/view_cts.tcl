read_liberty /home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_db /home/vinith/vlsi_projects/nova_gpu64/backend/results/04_cts.odb
read_sdc /home/vinith/vlsi_projects/nova_gpu64/constraints/nova_gpu_top.sdc
set_propagated_clock [all_clocks]
gui::fit
