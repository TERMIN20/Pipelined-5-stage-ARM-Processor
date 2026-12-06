# Create work library
vlib work

# Compile Verilog
#     All Verilog files that are part of this design should have
#     their own "vlog" line below.
vlog "./datastructs.sv"
vlog "./pipelinereg.sv"
vlog "./forwarding.sv"
vlog "./decode.sv"
vlog "./execute.sv"
vlog "./fetch.sv"
vlog "./memory.sv"
vlog "./mux2_1.sv"
vlog "./regfile.sv"
vlog "./D_FF.sv"
vlog "./alu.sv"
vlog "./control.sv"
vlog "./cpu.sv"
vlog "./pc.sv"
vlog "./datamem.sv"
vlog "./instructmem.sv"

# Call vsim to invoke simulator
#     Make sure the last item on the line is the name of the
#     testbench module you want to execute.
vsim -voptargs="+acc" -t 1ps -lib work cpu_testbench

# Source the wave do file
#     This should be the file that sets up the signal window for
#     the module you are testing.
# do mux2_1_wave.do
do cpu.do

# Set the window types
view wave
view structure
view signals

# Run the simulation
run -all
wave zoom full
# End
