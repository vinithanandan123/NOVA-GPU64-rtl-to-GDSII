set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"

# Use 4 threads to reduce peak RAM usage on a 15 GB VM
set_thread_count 4

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_db      backend/results/05_global_routed.odb
read_sdc     constraints/nova_gpu_top.sdc
set_propagated_clock [all_clocks]

# Fix DRT-0305: promote non-special POWER/GROUND nets (e.g., u_vrf/zero_)
set block [ord::get_db_block]
foreach net [$block getNets] {
    set sig [$net getSigType]
    if {($sig eq "GROUND" || $sig eq "POWER") && ![$net isSpecial]} {
        puts "Promoting [$net getName] ($sig) to special net"
        $net setSpecial
    }
}

# Detailed Routing (TritonRoute)
detailed_route \
    -output_drc backend/reports/05_route_drc.rpt \
    -droute_end_iter 20 \
    -verbose 1

# Insert filler cells and reconnect power/ground for clean DRC/LVS
filler_placement {sky130_fd_sc_hd__fill_1 sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_4 sky130_fd_sc_hd__fill_8}
global_connect

# Export final routed database, DEF, and PG-inclusive Verilog netlist
write_db      backend/results/05_routed.odb
write_def     backend/results/05_routed.def
write_verilog -include_pwr_gnd backend/results/05_routed_pg.v

puts "================ TOP-LEVEL ROUTING COMPLETE ================"
exit
