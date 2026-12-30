# Refresh generated output products and exported wrappers after a BD parameter change.
# Requires the existing hw1 project, saved with C_AUX_RESET_HIGH=1.
# User-run verification in Vivado is pending.
close_sim
set bd_file [get_files */design_1.bd]
generate_target -force all $bd_file
export_ip_user_files -of_objects $bd_file -no_script -force
reset_simulation
set_property xsim.simulate.runtime {0ns} [get_filesets sim_1]
launch_simulation
run 1ms
set soc /tb_design_1_hello/dut/design_1_i/uBee_soc_0/inst
puts "RESET = [get_value -radix bin $soc/rst_ni]"
puts "PC = [get_value -radix hex $soc/dbg_fetch_pc_o]"
