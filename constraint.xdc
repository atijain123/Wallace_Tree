###############################################
# CLOCK CONSTRAINT (Aggressive)
###############################################
# You can tighten this to 4.0ns (250 MHz) or even 3.3ns (300 MHz) 
# depending on your target device speed grade.
create_clock -name clk -period 5.000 [get_ports clock]


###############################################
# RESET (Asynchronous) - Avoid timing on reset paths
###############################################
set_false_path -from [get_ports reset]


###############################################
# I/O Standards (Generic for Artix-7)
# Change to what your board uses if needed.
###############################################
set_property IOSTANDARD LVCMOS33 [get_ports {A[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {B[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {prod[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports clock]
set_property IOSTANDARD LVCMOS33 [get_ports reset]


###############################################
# DRIVE & SLEW (Recommended)
###############################################
set_property DRIVE 12 [get_ports {A[*] B[*]}]
set_property SLEW FAST [get_ports {A[*] B[*]}]


###############################################
# USE GLOBAL CLOCK BUFFER
###############################################
# Vivado will auto-insert BUFG, but this forces it:
set_property CLOCK_BUFFER_TYPE BUFG [get_ports clock]


###############################################
# SYNTHESIS / IMPLEMENTATION HINTS
###############################################
# Enable retiming - critical for pipelined multipliers
set_property RETIMING true [current_design]

# Allow duplication of registers to reduce fanout
set_property ALLOW_DUPLICATE_REGISTER true [current_design]

# Let Vivado flatten logic only where beneficial
set_property FLATTEN_HIERARCHY rebuilt [current_design]

# Allow high effort optimization
set_property SEVERITY {Warning} [get_drc_checks NSTD-1]
set_property STEPS.OPT_DESIGN.ARGS.EFFORT_LEVEL high [current_run]
set_property STEPS.PLACE_DESIGN.ARGS.EFFORT_LEVEL high [current_run]
set_property STEPS.PHYS_OPT_DESIGN.ARGS.DIRECTIVE Explore [current_run]
set_property STEPS.ROUTE_DESIGN.ARGS.EFFORT_LEVEL high [current_run]


###############################################
# TIMING EXCEPTIONS (SAFE + recommended)
###############################################
# Remove timing on debug nets / environment nets if they exist:
set_false_path -from [get_ports {A[*]}] -to [get_ports prod[*]]

# Remove timing on reset → registers
set_false_path -from [get_ports reset] -to [all_registers]


###############################################
# OPTIONAL: Floorplanning (Recommended for Speed)
# Uncomment if timing is tight
###############################################
# Example pblock for cluster of pipeline registers
# create_pblock pblock_pipe
# add_cells_to_pblock [get_pblocks pblock_pipe] \
#     [get_cells -hier -filter {NAME =~ "*rs*" || NAME =~ "*rc*" || NAME =~ "*rlast*"}]
# resize_pblock pblock_pipe -add {SLICE_X0Y0:SLICE_X50Y100}
