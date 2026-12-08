read_liberty /path/to/sky130_fd_sc_hd__tt_025C_1v80.lib
read_lef /path/to/sky130_fd_sc_hd.tlef
read_lef /path/to/sky130_fd_sc_hd_merged.lef
read_verilog /path/to/netlist.v
link_design YOUR_TOP_NAME

foreach p {0 1} {
  set port [get_ports "imem_pc\[$p\]"]
  set net  [get_nets -of_objects $port]
  puts "port imem_pc\[$p\] -> net [get_full_name $net]"
  puts "  pins: [get_full_name [get_pins -of_objects $net]]"
}

set block [ord::get_db_block]
foreach bt [$block getBTerms] {
  if {[string match "imem_pc*" [$bt getName]]} {
    puts "[$bt getName] -> [[$bt getNet] getName]"
  }
}
