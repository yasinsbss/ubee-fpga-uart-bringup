# Vivado Tcl console: source /absolute/path/HW1/create_hw1.tcl
# Creates a new, self-contained project under HW1/vivado_hw1.
# Prepared from Chapter 2; NOT executed in Vivado on the report host.
# Default part matches the chapter example, not a claim about the user's board.
set hw1_root [file normalize [file dirname [info script]]]
set hw1_part xc7a100tcsg324-1
if {[info exists ::env(HW1_PART)]} { set hw1_part $::env(HW1_PART) }
set hw1_out [file join $hw1_root vivado_hw1]
if {[file exists $hw1_out]} { error "Output already exists: $hw1_out. Choose a fresh output directory." }
create_project hw1 $hw1_out -part $hw1_part
set_property target_language Verilog [current_project]
set_property ip_repo_paths [list [file join $hw1_root IP]] [current_project]
update_ip_catalog -rebuild
if {[llength [get_ipdefs -all uBee.org:user:uBee_soc:1.0]] == 0} {
  error "uBee IP not found. Check IP/uBee_soc/component.xml."
}
add_files -norecurse [file join $hw1_root RTL_files sources_1 interrupt_order_manager.v]
create_bd_design design_1
create_bd_cell -type ip -vlnv uBee.org:user:uBee_soc:1.0 uBee_soc_0
set_property -dict [list CONFIG.IMEM_INIT_FILE [file join $hw1_root compiled_assembly_files imem.hex] CONFIG.DMEM_INIT_FILE [file join $hw1_root compiled_assembly_files dmem.hex] CONFIG.AXI_BASE {0x60000000} CONFIG.AXI_MASK {0xF0000000} CONFIG.DEBUG_ENABLE {1}] [get_bd_cells uBee_soc_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_uartlite:2.0 axi_uartlite_0
set_property -dict [list CONFIG.C_BAUDRATE {9600} CONFIG.C_DATA_BITS {8} CONFIG.C_USE_PARITY {0} CONFIG.C_S_AXI_ACLK_FREQ_HZ {100000000}] [get_bd_cells axi_uartlite_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {1}] [get_bd_cells axi_interconnect_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_0
set_property -dict [list CONFIG.PRIM_IN_FREQ {100.000} CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {100.000} CONFIG.USE_RESET {true} CONFIG.RESET_TYPE {ACTIVE_HIGH}] [get_bd_cells clk_wiz_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_100m
set_property -dict [list CONFIG.C_EXT_RESET_HIGH {1} CONFIG.C_AUX_RESET_HIGH {1}] [get_bd_cells rst_100m]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 zero_1
set_property -dict [list CONFIG.CONST_WIDTH {1} CONFIG.CONST_VAL {0}] [get_bd_cells zero_1]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 one_1
set_property -dict [list CONFIG.CONST_WIDTH {1} CONFIG.CONST_VAL {1}] [get_bd_cells one_1]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 zero_32
set_property -dict [list CONFIG.CONST_WIDTH {32} CONFIG.CONST_VAL {0}] [get_bd_cells zero_32]
create_bd_cell -type module -reference interrupt_order_manager interrupt_order_manager_0
create_bd_port -dir I -type clk clk_100MHz
set_property CONFIG.FREQ_HZ {100000000} [get_bd_ports clk_100MHz]
create_bd_port -dir I -type rst reset_rtl_0
set_property CONFIG.POLARITY {ACTIVE_HIGH} [get_bd_ports reset_rtl_0]
create_bd_port -dir I uart_rtl_0_rxd
create_bd_port -dir O uart_rtl_0_txd
connect_bd_net [get_bd_ports clk_100MHz] [get_bd_pins clk_wiz_0/clk_in1]
connect_bd_net [get_bd_ports reset_rtl_0] [get_bd_pins clk_wiz_0/reset] [get_bd_pins rst_100m/ext_reset_in]
connect_bd_net [get_bd_pins clk_wiz_0/locked] [get_bd_pins rst_100m/dcm_locked]
connect_bd_net [get_bd_pins zero_1/dout] [get_bd_pins rst_100m/aux_reset_in] [get_bd_pins rst_100m/mb_debug_sys_rst]
# Resolve each pin through get_bd_pins; avoid expanding a Vivado object collection.
foreach hw1_pin {
  uBee_soc_0/clk_i
  axi_uartlite_0/s_axi_aclk
  rst_100m/slowest_sync_clk
  axi_interconnect_0/ACLK
  axi_interconnect_0/S00_ACLK
  axi_interconnect_0/M00_ACLK
} {
  connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins $hw1_pin]
}
connect_bd_net [get_bd_pins rst_100m/interconnect_aresetn] [get_bd_pins axi_interconnect_0/ARESETN] [get_bd_pins axi_interconnect_0/S00_ARESETN] [get_bd_pins axi_interconnect_0/M00_ARESETN]
connect_bd_net [get_bd_pins rst_100m/peripheral_aresetn] [get_bd_pins uBee_soc_0/rst_ni] [get_bd_pins axi_uartlite_0/s_axi_aresetn]
connect_bd_intf_net [get_bd_intf_pins uBee_soc_0/M_AXI] [get_bd_intf_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M00_AXI] [get_bd_intf_pins axi_uartlite_0/S_AXI]
connect_bd_net [get_bd_ports uart_rtl_0_rxd] [get_bd_pins axi_uartlite_0/rx]
connect_bd_net [get_bd_ports uart_rtl_0_txd] [get_bd_pins axi_uartlite_0/tx]
connect_bd_net [get_bd_pins axi_uartlite_0/interrupt] [get_bd_pins interrupt_order_manager_0/in_0]
connect_bd_net [get_bd_pins interrupt_order_manager_0/interrupt_array] [get_bd_pins uBee_soc_0/ext_irq_i]
for {set hw1_i 1} {$hw1_i < 16} {incr hw1_i} {
  connect_bd_net [get_bd_pins zero_1/dout] [get_bd_pins interrupt_order_manager_0/in_$hw1_i]
}
connect_bd_net [get_bd_pins zero_32/dout] [get_bd_pins uBee_soc_0/gpio_in_i]
connect_bd_net [get_bd_pins one_1/dout] [get_bd_pins uBee_soc_0/uart_rx_i]
assign_bd_address -offset 0x60000000 -range 0x00010000 -target_address_space [get_bd_addr_spaces uBee_soc_0/Reg] [get_bd_addr_segs axi_uartlite_0/S_AXI/Reg]
regenerate_bd_layout
validate_bd_design
save_bd_design
set hw1_bd [get_files */design_1.bd]
generate_target all $hw1_bd
set hw1_wrapper [make_wrapper -files $hw1_bd -top]
add_files -norecurse $hw1_wrapper
set_property top design_1_wrapper [get_filesets sources_1]
add_files -fileset sim_1 -norecurse [file join $hw1_root RTL_files sim_1 tb_design_1_hello.sv]
set_property top tb_design_1_hello [get_filesets sim_1]
set_property xsim.simulate.runtime {200ms} [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "Project created. Run launch_simulation, then run all. Inspect UART text and PASS/FAIL."
# No pin constraints or bitstream are generated for this behavioral lab.
