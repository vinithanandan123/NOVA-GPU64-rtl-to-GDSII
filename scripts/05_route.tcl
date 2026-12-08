set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"

set_thread_count 8

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_db      backend/results/04_cts.odb
read_sdc     constraints/nova_gpu_top.sdc
set_propagated_clock [all_clocks]

# 1. Configure Sky130 HD routing layers & met1 congestion margin
set_routing_layers -signal met1-met5 -clock met3-met5
set_global_routing_layer_adjustment met1 0.5
set_global_routing_layer_adjustment met2 0.3

# 2. Global Routing
global_route \
    -congestion_iterations 50 \
    -allow_congestion \
    -verbose

# 3. Save post-global-route checkpoint
write_db backend/results/05_global_routed.odb

# 4. Detailed Routing (TritonRoute)
detailed_route \
    -output_drc backend/reports/05_route_drc.rpt \
    -droute_end_iter 20 \
    -verbose 1

# 5. Save Final Routed Database & DEF
write_db  backend/results/05_routed.odb
write_def backend/results/05_routed.def

puts "================ ROUTING COMPLETE ================"
exit
