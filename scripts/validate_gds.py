import pya
import re
import os
import sys

gds = "backend/results/nova_gpu_top.gds"
def_file = "backend/results/05_routed.def"
top_name = "nova_gpu_top"

print("========== LOAD GDS ==========")
layout = pya.Layout()
layout.read(gds)

print("GDS DBU:", layout.dbu)
print("GDS cells:", sum(1 for _ in layout.each_cell()))

top = layout.cell(top_name)

if top is None:
    print("FAIL: Expected top cell not found:", top_name)
    sys.exit(1)

print("PASS: Top cell found:", top.name)
print("Top-cell bounding box:", top.bbox())

print("\n========== GDS TOP-LEVEL INSTANCES ==========")
gds_masters = {}
gds_instances = 0

for inst in top.each_inst():
    gds_instances += 1
    master = layout.cell(inst.cell_index).name
    gds_masters[master] = gds_masters.get(master, 0) + 1

print("Direct top-level instances:", gds_instances)
print("Unique referenced master cells:", len(gds_masters))

print("\n========== PARSE DEF COMPONENTS ==========")
with open(def_file, errors="replace") as f:
    def_text = f.read()

match = re.search(
    r"COMPONENTS\s+\d+\s*;(.*?)END COMPONENTS",
    def_text,
    re.S | re.I
)

if not match:
    print("FAIL: Cannot find DEF COMPONENTS section")
    sys.exit(1)

def_masters = {}
for line in match.group(1).splitlines():
    m = re.match(r"\s*-\s+\S+\s+(\S+)", line)
    if m:
        master = m.group(1)
        def_masters[master] = def_masters.get(master, 0) + 1

print("DEF component instances:", sum(def_masters.values()))
print("Unique DEF master cells:", len(def_masters))

print("\n========== MASTER CELL COMPARISON ==========")
missing = sorted(set(def_masters) - set(gds_masters))

if missing:
    print("FAIL: DEF masters missing from GDS hierarchy:", len(missing))
    for name in missing[:50]:
        print("  MISSING:", name)
else:
    print("PASS: Every DEF component master is referenced in GDS")

print("\n========== INSTANCE COUNT COMPARISON ==========")
print("DEF instances:", sum(def_masters.values()))
print("GDS direct instances:", gds_instances)

if sum(def_masters.values()) == gds_instances:
    print("PASS: Top-level instance counts match")
else:
    print("CHECK: Instance counts differ; investigate DEF/GDS hierarchy")

print("\n========== GDS TOP CELLS ==========")
for cell in layout.top_cells():
    print(cell.name)

print("\n========== VALIDATION FINISHED ==========")
