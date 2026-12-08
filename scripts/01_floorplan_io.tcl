set pdk_dir "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"

read_liberty $pdk_dir/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_lef     $pdk_dir/lef/sky130_fd_sc_hd.tlef
read_lef     $pdk_dir/lef/sky130_fd_sc_hd_merged.lef
read_verilog synthesis/nova_gpu_top_pnr.v
link_design  nova_gpu_top
read_sdc     constraints/nova_gpu_top.sdc

# 1. Initialize Floorplan (35% utilization for 512-bit SIMD buses)
initialize_floorplan \
    -utilization 35 \
    -aspect_ratio 1.0 \
    -core_space 20.0 \
    -site unithd

# 2. Generate routing tracks
source $pdk_dir/make_tracks.tcl

# 3. Insert Well-Tap and Endcap cells
tapcell \
    -distance 14 \
    -tapcell_master sky130_fd_sc_hd__tapvpwrvgnd_1 \
    -endcap_master  sky130_fd_sc_hd__decap_3

# 4. Place I/O Pins
place_pins -hor_layers met3 -ver_layers met2

# 5. Save Floorplan Database & DEF
write_db  backend/results/01_floorplan.odb
write_def backend/results/01_floorplan.def

puts "================ FLOORPLAN COMPLETE ================"
report_design_area
exit
