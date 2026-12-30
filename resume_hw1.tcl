# Resume the project stopped by the original clock connection error.
# Run only after confirming that error, with hw1/design_1 still open.
set hw1_root [file normalize [file dirname [info script]]]
if {[current_project -quiet] eq ""} { error "Open hw1.xpr before resuming." }
if {[current_bd_design -quiet] ne "design_1"} { error "Open design_1 before resuming." }
set_property -dict [list CONFIG.C_EXT_RESET_HIGH {1} CONFIG.C_AUX_RESET_HIGH {1}] [get_bd_cells rst_100m]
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
