import pya

pdk = "/home/vinith/OpenROAD-flow-scripts/flow/platforms/sky130hd"

tech = pya.Technology()
tech.load(f"{pdk}/sky130hd.lyt")
opts = tech.load_layout_options
opts.lefdef_config.lef_files = [
    f"{pdk}/lef/sky130_fd_sc_hd.tlef",
    f"{pdk}/lef/sky130_fd_sc_hd_merged.lef",
]

layout = pya.Layout()
print("Reading 06_filled.def...")
layout.read("backend/pe/results/06_filled.def", opts)

print("Merging sky130_fd_sc_hd.gds...")
gds_opts = pya.LoadLayoutOptions()
gds_opts.cell_conflict_resolution = pya.LoadLayoutOptions.CellConflictResolution.OverwriteCell
layout.read(f"{pdk}/gds/sky130_fd_sc_hd.gds", gds_opts)

top = layout.cell("nova_pe")
assert top is not None, "Top cell nova_pe not found!"
top.write("backend/pe/results/nova_pe.gds")
print("SUCCESS: Wrote backend/pe/results/nova_pe.gds")
