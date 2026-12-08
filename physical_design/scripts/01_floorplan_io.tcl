########################################################################
# NOVA-GPU64
# Backend Stage 01: Floorplan and IO Placement
# Technology : SkyWater SKY130 HD
# Tool       : OpenROAD
########################################################################

puts "\n=========================================================="
puts " NOVA-GPU64 BACKEND - STAGE 01"
puts " FLOORPLAN AND IO PLACEMENT"
puts "==========================================================\n"

########################################################################
# 1. PROJECT CONFIGURATION
########################################################################

set DESIGN_NAME "nova_gpu_top"

set PROJECT_DIR [file normalize [pwd]]

set PLATFORM_DIR \
    "$::env(HOME)/OpenROAD-flow-scripts/flow/platforms/sky130hd"

set PDK_ROOT \
    "$::env(HOME)/pdk/volare/sky130/versions/7519dfb04400f224f140749cda44ee7de6f5e095/sky130A"

set NETLIST "$PROJECT_DIR/synthesis/nova_gpu_top_sky130.v"
set SDC_FILE "$PROJECT_DIR/constraints/nova_gpu_top.sdc"

# Sky130 HD technology LEF: defines routing layers and placement sites.
set TECH_LEF_CANDIDATES [glob -nocomplain \
    "$PDK_ROOT/libs.ref/sky130_fd_sc_hd/techlef/*.tlef"]

if {[llength $TECH_LEF_CANDIDATES] == 0} {
    error "Sky130 HD technology LEF (.tlef) not found under $PDK_ROOT"
}

set TECH_LEF [lindex $TECH_LEF_CANDIDATES 0]

set STD_LEF \
    "$PLATFORM_DIR/lef/sky130_fd_sc_hd_merged.lef"

set STD_LIB \
    "$PLATFORM_DIR/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"

set OUTPUT_ODB \
    "$PROJECT_DIR/results/odb/01_floorplan.odb"

set OUTPUT_DEF \
    "$PROJECT_DIR/results/def/01_floorplan.def"

########################################################################
# 2. FLOORPLAN PARAMETERS
########################################################################

# Initial utilization: 35%
# Aspect ratio: 1.0 (approximately square)
# Core-to-die spacing: 10 microns

set CORE_UTILIZATION 35
set CORE_ASPECT_RATIO 1.0
set CORE_MARGIN 10

# Sky130 HD placement site
set PLACE_SITE ""

# IO placement layers
set HORIZONTAL_PIN_LAYER "met3"
set VERTICAL_PIN_LAYER "met2"

########################################################################
# 3. CHECK REQUIRED FILES
########################################################################

puts "========== CHECKING INPUT FILES =========="

foreach f [list $NETLIST $SDC_FILE $TECH_LEF $STD_LEF $STD_LIB] {
    if {![file exists $f]} {
        error "Required input file not found: $f"
    }
    puts "FOUND: $f"
}

if {![file exists "$PLATFORM_DIR/make_tracks.tcl"]} {
    error "Sky130 make_tracks.tcl not found"
}

if {![file exists "$PLATFORM_DIR/tapcell.tcl"]} {
    error "Sky130 tapcell.tcl not found"
}

########################################################################
# 4. CHECK FOR SRAM MACRO INSTANCES
########################################################################

puts "\n========== CHECKING MEMORY MACROS =========="

set fp [open $NETLIST r]
set netlist_text [read $fp]
close $fp

set has_sram 0

if {[regexp -nocase {sky130_sram|sky130_fd_sram} $netlist_text]} {
    set has_sram 1
    puts "SRAM macro references detected."
} else {
    puts "No recognizable Sky130 SRAM macro references detected."
}

########################################################################
# 5. READ TECHNOLOGY LEF AND LIBERTY
########################################################################

puts "\n========== LOADING SKY130 HD TECHNOLOGY =========="

# Load technology LEF FIRST. It defines li1, met1, met2,
# met3, met4, met5, nwell, pwell and placement-site definitions.

puts "Technology LEF: $TECH_LEF"
read_lef $TECH_LEF

# Extract the actual placement site from the technology LEF.
set fp [open $TECH_LEF r]
set tech_lef_text [read $fp]
close $fp

if {![regexp -nocase {(?m)^\\s*SITE\\s+([^\\s;]+)} \
    $tech_lef_text -> PLACE_SITE]} {
    error "No SITE definition found in $TECH_LEF"
}

puts "Detected Sky130 placement site: $PLACE_SITE"

# Load standard-cell LEF AFTER technology LEF.
read_lef $STD_LEF
read_liberty $STD_LIB

########################################################################
# 6. LOAD SRAM MACRO VIEWS IF REQUIRED
########################################################################

if {$has_sram} {

    set SRAM_LEFS \
        [glob -nocomplain "$PDK_ROOT/libs.ref/sky130_sram_macros/lef/*.lef"]

    set SRAM_LIBS \
        [glob -nocomplain "$PDK_ROOT/libs.ref/sky130_sram_macros/lib/*.lib"]

    if {[llength $SRAM_LEFS] == 0 || [llength $SRAM_LIBS] == 0} {
        error "SRAM instances detected, but SRAM LEF or Liberty views are missing."
    }

    foreach f $SRAM_LEFS {
        puts "Loading SRAM LEF: $f"
        read_lef $f
    }

    foreach f $SRAM_LIBS {
        puts "Loading SRAM Liberty: $f"
        read_liberty $f
    }
}

########################################################################
# 7. READ SYNTHESIZED GPU NETLIST
########################################################################

puts "\n========== READING GPU NETLIST =========="

read_verilog $NETLIST

puts "\n========== LINKING GPU DESIGN =========="

link_design $DESIGN_NAME

########################################################################
# 8. READ EXISTING SDC
########################################################################

puts "\n========== READING TIMING CONSTRAINTS =========="

read_sdc $SDC_FILE

########################################################################
# 9. INITIALIZE FLOORPLAN
########################################################################

puts "\n========== INITIALIZING FLOORPLAN =========="

initialize_floorplan \
    -utilization $CORE_UTILIZATION \
    -aspect_ratio $CORE_ASPECT_RATIO \
    -core_space $CORE_MARGIN \
    -site $PLACE_SITE

puts "Floorplan initialization completed."

########################################################################
# 10. CREATE ROUTING TRACKS
########################################################################

puts "\n========== CREATING ROUTING TRACKS =========="

source "$PLATFORM_DIR/make_tracks.tcl"

puts "Routing tracks created using Sky130 HD platform settings."

########################################################################
# 11. INSERT TAPCELLS
########################################################################

puts "\n========== INSERTING TAPCELLS =========="

# Obtain the tapcell master from the Sky130 platform config.mk.

set CONFIG_FILE "$PLATFORM_DIR/config.mk"

set fp [open $CONFIG_FILE r]
set config_text [read $fp]
close $fp

if {![regexp -line \
    {^\s*(?:export\s+)?TAP_CELL_NAME\s*[:?+]?=\s*([^\s#]+)} \
    $config_text -> TAP_MASTER]} {
    error "Could not determine TAP_CELL_NAME from $CONFIG_FILE"
}

set ::env(TAP_CELL_NAME) $TAP_MASTER

puts "Tapcell master: $TAP_MASTER"
puts "Tapcell distance: 14 microns"

source "$PLATFORM_DIR/tapcell.tcl"

puts "Tapcell insertion completed."

########################################################################
# 12. PLACE IO PINS
########################################################################

puts "\n========== PLACING IO PINS =========="

place_pins \
    -hor_layers $HORIZONTAL_PIN_LAYER \
    -ver_layers $VERTICAL_PIN_LAYER

puts "IO pin placement completed."

########################################################################
# 13. CHECK PLACEMENT
########################################################################

puts "\n========== CHECKING FLOORPLAN PLACEMENT =========="

check_placement -verbose

########################################################################
# 14. SAVE FLOORPLAN DATABASE
########################################################################

puts "\n========== SAVING FLOORPLAN DATABASE =========="

write_db $OUTPUT_ODB
write_def $OUTPUT_DEF

########################################################################
# 15. STAGE 01 COMPLETION
########################################################################

puts "\n=========================================================="
puts " NOVA-GPU64 STAGE 01 COMPLETED"
puts "=========================================================="

puts "Design       : $DESIGN_NAME"
puts "Technology   : Sky130 HD"
puts "Utilization  : $CORE_UTILIZATION percent"
puts "Aspect Ratio : $CORE_ASPECT_RATIO"
puts "Core Margin  : $CORE_MARGIN microns"
puts "Horizontal IO layer: $HORIZONTAL_PIN_LAYER"
puts "Vertical IO layer  : $VERTICAL_PIN_LAYER"

puts "\nGenerated files:"
puts "$OUTPUT_ODB"
puts "$OUTPUT_DEF"

puts "\nNEXT GATE:"
puts "Inspect the floorplan and confirm placement is legal."
puts "Do not proceed to PDN until Stage 01 is verified."

puts "\n=========================================================="
puts " END OF STAGE 01"
puts "==========================================================\n"
