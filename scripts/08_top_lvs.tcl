set pdk "/home/vinith/pdk/volare/sky130/versions/7519dfb04400f224f140749cda44ee7de6f5e095/sky130A"

set c1 [readnet spice backend/results/nova_gpu_top_extracted_lvs.spice]
set c2 [readnet spice "$pdk/libs.ref/sky130_fd_sc_hd/spice/sky130_fd_sc_hd.spice"]
readnet verilog backend/results/05_routed_pg_lvs.v $c2

lvs "$c1 nova_gpu_top" "$c2 nova_gpu_top" "$pdk/libs.tech/netgen/sky130A_setup.tcl" backend/reports/08_top_netgen_lvs.rpt
