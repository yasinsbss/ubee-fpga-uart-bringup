# For the existing Windows hw1 project; does not bypass any reset input.
close_sim
open_bd_design [get_files */design_1.bd]
set_property CONFIG.C_AUX_RESET_HIGH {1} [get_bd_cells rst_100m]
validate_bd_design
save_bd_design
generate_target all [get_files */design_1.bd]
set_property xsim.simulate.runtime {0ns} [get_filesets sim_1]
launch_simulation
run 1ms
set soc /tb_design_1_hello/dut/design_1_i/uBee_soc_0/inst
puts "RESET_AFTER_1MS = [get_value -radix bin $soc/rst_ni]"
puts "PC_AFTER_1MS = [get_value -radix hex $soc/dbg_fetch_pc_o]"
