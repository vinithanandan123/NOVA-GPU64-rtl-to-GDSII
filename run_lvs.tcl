set pdk "/home/vinith/pdk/volare/sky130/versions/7519dfb04400f224f140749cda44ee7de6f5e095/sky130A"

set c1 [readnet spice backend/pe/results/nova_pe_extracted.spice]
set c2 [readnet spice "$pdk/libs.ref/sky130_fd_sc_hd/spice/sky130_fd_sc_hd.spice"]
readnet verilog backend/pe/results/06_filled_pg.v $c2

lvs "$c1 nova_pe" "$c2 nova_pe" backend/pe/lvs_setup.tcl backend/pe/reports/08_netgen_lvs.rpt
