# Clock and Reset
add wave -divider "Clock and Reset"
add wave /cpu_testbench/clk
add wave /cpu_testbench/reset

# Program Counter
add wave -divider "Program Counter"
add wave -radix unsigned /cpu_testbench/dut/IF_stage/pc_current
add wave -radix unsigned /cpu_testbench/dut/IF_stage/pc_next
add wave -radix hexadecimal /cpu_testbench/dut/IF_stage/instruction

# All Register Contents
add wave -divider "Register"
add wave -expand -radix decimal /cpu_testbench/dut/ID_stage/r1/registers

# Processor Flags
add wave -divider "Processor Flags"
add wave /cpu_testbench/dut/EX_stage/negative_flag
add wave /cpu_testbench/dut/EX_stage/zero_flag
add wave /cpu_testbench/dut/EX_stage/overflow_flag
add wave /cpu_testbench/dut/EX_stage/carry_flag
add wave /cpu_testbench/dut/EX_stage/flag_write_enable

# Data Memory
add wave -divider "Data Memory"
add wave -radix unsigned /cpu_testbench/dut/MEM_stage/d1/address
add wave /cpu_testbench/dut/MEM_stage/d1/read_enable
add wave /cpu_testbench/dut/MEM_stage/d1/write_enable
add wave -radix unsigned /cpu_testbench/dut/MEM_stage/d1/xfer_size
add wave -radix decimal /cpu_testbench/dut/MEM_stage/d1/read_data
add wave -radix decimal /cpu_testbench/dut/MEM_stage/d1/write_data
add wave -radix hexadecimal /cpu_testbench/dut/MEM_stage/d1/mem

# Pipeline Registers
add wave -divider "Pipeline Registers"
add wave -expand /cpu_testbench/dut/IF_ID_q
add wave -expand /cpu_testbench/dut/ID_EX_q
add wave -expand /cpu_testbench/dut/EX_MEM_q
add wave -expand /cpu_testbench/dut/MEM_WB_q

# Branch Control
add wave -divider "Branch Control"
add wave /cpu_testbench/dut/branch_taken
add wave -radix unsigned /cpu_testbench/dut/branch_target