# Read-only Vivado/project diagnostics. Writes evidence/reset_diagnostic.txt.
# Run with the hw1 project and its current xsim session still open.
namespace eval ::hw1diag {
    variable fp
    variable root
    variable base /tb_design_1_hello/dut/design_1_i
}
proc ::hw1diag::emit {s} {
    variable fp
    puts $fp $s
}
proc ::hw1diag::probe {label command} {
    if {[catch {uplevel #0 $command} result]} {
        emit "$label = READ_ERROR: $result"
    } else {
        emit "$label = $result"
    }
}
proc ::hw1diag::read_matching {path pattern} {
    emit "\nFILE: $path"
    if {![file isfile $path]} {emit "FILE_NOT_FOUND"; return}
    if {[catch {open $path r} handle]} {emit "READ_ERROR: $handle"; return}
    set contents [read $handle]
    close $handle
    set line_no 0
    foreach line [split $contents "\n"] {
        incr line_no
        if {[regexp -nocase -- $pattern $line]} {
            emit "$line_no: $line"
        }
    }
}
proc ::hw1diag::main {script_path} {
    variable fp
    variable root
    variable base
    if {[current_project -quiet] eq ""} {error "Open hw1.xpr first."}
    set root [file normalize [file dirname $script_path]]
    set evidence [file join $root evidence]
    file mkdir $evidence
    set output [file join $evidence reset_diagnostic.txt]
    set fp [open $output w]
    fconfigure $fp -encoding utf-8
    emit "HW1 reset diagnosis - [clock format [clock seconds]]"
    probe VIVADO_VERSION {version -short}
    probe PROJECT_DIRECTORY {get_property DIRECTORY [current_project]}
    probe SIM_TIME {current_time}
    emit "\nCURRENT SIMULATION VALUES"
    foreach pin {
        clk_wiz_0/reset clk_wiz_0/locked clk_wiz_0/clk_in1 clk_wiz_0/clk_out1
        rst_100m/slowest_sync_clk rst_100m/ext_reset_in rst_100m/aux_reset_in
        rst_100m/mb_debug_sys_rst rst_100m/dcm_locked
        rst_100m/peripheral_aresetn rst_100m/peripheral_reset
        rst_100m/interconnect_aresetn rst_100m/mb_reset
        uBee_soc_0/rst_ni uBee_soc_0/inst/rst_ni uBee_soc_0/inst/rst_n_sync_q
    } {
        probe $pin [list get_value -radix bin $base/$pin]
    }
    foreach path {
        /glbl/GSR /glbl/GTS
        /tb_design_1_hello/reset_rtl_0 /tb_design_1_hello/char_idx_q
    } {
        probe $path [list get_value -radix hex $path]
    }
    probe CPU_PC [list get_value -radix hex $base/uBee_soc_0/inst/dbg_fetch_pc_o]
    emit "\nACTUAL RESET MODEL OBJECTS AND GENERICS"
    probe RESET_SCOPES [list get_scopes -r $base/rst_100m/*]
    if {![catch {get_objects -r $base/rst_100m/*} objects]} {
        foreach object $objects {
            if {[regexp -nocase {(c_(aux|ext)_reset_high|c_(aux|ext)_rst_width|reset_high|aux_reset|ext_reset|dcm_locked|lpf_reset|buc_reset|pr_int)} $object]} {
                probe $object [list get_value -radix bin $object]
            }
        }
    }
    emit "\nPROJECT RESET CONFIGURATION"
    probe OPEN_BD {open_bd_design [get_files */design_1.bd]}
    foreach parameter {C_EXT_RESET_HIGH C_AUX_RESET_HIGH C_EXT_RST_WIDTH C_AUX_RST_WIDTH} {
        probe $parameter [list get_property CONFIG.$parameter [get_bd_cells rst_100m]]
    }
    emit "\nRESET AND CLOCK NET CONNECTIONS"
    foreach pin {
        clk_wiz_0/clk_out1 rst_100m/slowest_sync_clk rst_100m/aux_reset_in
        rst_100m/ext_reset_in rst_100m/dcm_locked rst_100m/peripheral_aresetn
        uBee_soc_0/rst_ni
    } {
        if {[catch {get_bd_nets -of_objects [get_bd_pins $pin]} nets]} {
            emit "$pin: READ_ERROR: $nets"
        } else {
            emit "$pin: NETS=$nets"
            probe CONNECTED_PINS [list get_bd_pins -of_objects $nets]
            probe CONNECTED_PORTS [list get_bd_ports -of_objects $nets]
        }
    }
    set project_dir [get_property DIRECTORY [current_project]]
    set project_name [get_property NAME [current_project]]
    emit "\nEXPORTED AND GENERATED RESET WRAPPERS"
    foreach stem [list \
        [file join $project_dir $project_name.ip_user_files bd design_1 ip design_1_rst_100m_0] \
        [file join $project_dir $project_name.gen sources_1 bd design_1 ip design_1_rst_100m_0] \
        [file join $project_dir $project_name.srcs sources_1 bd design_1 ip design_1_rst_100m_0]] {
        foreach path [glob -nocomplain -types f $stem/sim/*.vhd $stem/sim/*.v $stem/synth/*.vhd $stem/synth/*.v] {
            read_matching $path {reset_high|aux_reset_in|ext_reset_in|slowest_sync_clk|dcm_locked|peripheral_aresetn}
        }
    }
    set sim_dir [file join $project_dir $project_name.sim sim_1 behav xsim]
    emit "\nSIMULATOR SOURCE LIST"
    foreach path [glob -nocomplain -types f $sim_dir/*_vhdl.prj $sim_dir/*_vlog.prj] {
        read_matching $path {rst_100m|proc_sys_reset|glbl}
    }
    emit "\nNo simulation restart or design parameter change was performed."
    close $fp
    puts "Diagnosis saved: $output"
    puts "Please send reset_diagnostic.txt."
}
::hw1diag::main [info script]
namespace delete ::hw1diag
