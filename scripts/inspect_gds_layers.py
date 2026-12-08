import pya

GDS = "backend/results/nova_gpu_top.gds"
TOP = "nova_gpu_top"

layout = pya.Layout()
layout.read(GDS)

top = layout.cell(TOP)

if top is None:
    raise RuntimeError("FAIL: nova_gpu_top not found")

print("========== GDS INFORMATION ==========")
print("DBU:", layout.dbu)
print("Cells:", layout.cells())
print("Top:", top.name)
print("Bounding box:", top.bbox())

print()
print("========== RECURSIVE SHAPE COUNTS ==========")

grand_total = 0

for layer_index in layout.layer_indices():
    info = layout.get_info(layer_index)
    iterator = top.begin_shapes_rec(layer_index)

    count = 0
    while not iterator.at_end():
        count += 1
        iterator.next()

    if count:
        grand_total += count
        print(
            "Layer =", info.layer,
            "Datatype =", info.datatype,
            "Shapes =", count
        )

print()
print("Total recursive shapes:", grand_total)
print("========== INSPECTION COMPLETE ==========")
