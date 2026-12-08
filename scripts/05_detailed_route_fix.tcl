set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"

set_thread_count 8

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_db      backend/results/05_global_routed.odb
read_sdc     constraints/nova_gpu_top.sdc
set_propagated_clock [all_clocks]

# Promote any non-special POWER/GROUND nets (e.g., u_vrf/zero_) to special nets
set block [ord::get_db_block]
foreach net [$block getNets] {
    set sig [$net getSigType]
    if {($sig eq "GROUND" || $sig eq "POWER") && ![$net isSpecial]} {
        puts "Promoting [$net getName] ($sig) to special net"
        $net setSpecial
    }
}

# Run Detailed Routing (TritonRoute)
detailed_route \
    -output_drc backend/reports/05_route_drc.rpt \
    -droute_end_iter 20 \
    -verbose 1

# Save Final Routed Database & DEF
write_db  backend/results/05_routed.odb
write_def backend/results/05_routed.def

puts "================ ROUTING COMPLETE ================"
exit
