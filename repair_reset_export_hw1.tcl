# Repair the specific stale exported reset wrapper documented by reset_diagnostic.txt.
# Canonical generated source is copied without editing its contents.
# The script stops if the loaded simulator still has the wrong reset generic.
namespace eval ::hw1resetexport {}
proc ::hw1resetexport::read_file {path} {
    set f [open $path rb]
    set contents [read $f]
    close $f
    return $contents
}
proc ::hw1resetexport::main {script_path} {
    if {[current_project -quiet] eq ""} {error "Open hw1.xpr first."}
    set project_dir [get_property DIRECTORY [current_project]]
    set project_name [get_property NAME [current_project]]
    set relative {bd/design_1/ip/design_1_rst_100m_0/sim/design_1_rst_100m_0.vhd}
    set generated [file join $project_dir $project_name.gen sources_1 $relative]
    set exported [file join $project_dir $project_name.ip_user_files $relative]
    set evidence [file join [file dirname [file normalize $script_path]] evidence]
    file mkdir $evidence
    set report_path [file join $evidence reset_export_repair.txt]
    if {![file isfile $generated]} {error "Generated reset wrapper not found: $generated"}
    if {![file isfile $exported]} {error "Exported reset wrapper not found: $exported"}
    set correct_source [read_file $generated]
    if {![regexp -nocase {C_AUX_RESET_HIGH\s*=>\s*'1'} $correct_source]} {
        error "Canonical generated wrapper does not have C_AUX_RESET_HIGH=1. No file was replaced."
    }
    set old_source [read_file $exported]
    set backup [file join $evidence reset_export_before_repair.vhd]
    if {![file exists $backup]} {file copy $exported $backup}
    close_sim
    if {$::tcl_platform(platform) eq "windows"} {
        file attributes $exported -readonly 0
    }
    file copy -force $generated $exported
    if {[read_file $exported] ne $correct_source} {
        error "Exported wrapper does not match the canonical generated source. Simulation was not launched."
    }
    set f [open $report_path w]
    fconfigure $f -encoding utf-8
    puts $f "HW1 reset export repair - [clock format [clock seconds]]"
    puts $f "CANONICAL=$generated"
    puts $f "EXPORTED=$exported"
    puts $f "BACKUP=$backup"
    puts $f "EXPORTED_SOURCE_MATCHES_CANONICAL=1"
    puts $f "ORIGINAL_EXPORTED_AUX_WAS_ZERO=[regexp -nocase {C_AUX_RESET_HIGH\s*=>\s*'0'} $old_source]"
    close $f
    reset_simulation
    set_property xsim.simulate.runtime {0ns} [get_filesets sim_1]
    launch_simulation
    set base /tb_design_1_hello/dut/design_1_i
    set soc $base/uBee_soc_0/inst
    set actual_aux [get_value -radix bin $base/rst_100m/U0/C_AUX_RESET_HIGH]
    puts "AUX_RUNTIME = $actual_aux"
    set f [open $report_path a]
    puts $f "AUX_RUNTIME=$actual_aux"
    puts $f "EXPORTED_SOURCE_STILL_MATCHES_CANONICAL=[expr {[read_file $exported] eq $correct_source}]"
    close $f
    if {$actual_aux ne "1"} {
        error "Loaded reset generic is still not 1. Stopped before running the simulation. Send evidence/reset_export_repair.txt."
    }
    log_wave /tb_design_1_hello/*
    log_wave $soc/rst_ni
    run 1ms
    set reset [get_value -radix bin $soc/rst_ni]
    set pc [get_value -radix hex $soc/dbg_fetch_pc_o]
    set cause [get_value -radix hex $soc/dbg_csr_mcause_o]
    puts "RESET = $reset"
    puts "PC = $pc"
    puts "MCAUSE = $cause"
    set f [open $report_path a]
    puts $f "SIM_TIME=[current_time]"
    puts $f "RESET=$reset"
    puts $f "PC=$pc"
    puts $f "MCAUSE=$cause"
    puts $f "UART_HELLO_PASS_NOT_YET_VERIFIED"
    close $f
    if {$reset ne "1"} {
        error "Reset is still asserted. Stopped at 1ms; send evidence/reset_export_repair.txt."
    }
    puts "Reset released. Short check finished at 1ms. Full UART test has not yet run."
    puts "Repair record: $report_path"
}
::hw1resetexport::main [info script]
namespace delete ::hw1resetexport
