# Run inside the temporary project prepared by vivado_check.py.
# All paths below are relative to that isolated build directory.
set mode [lindex $argv 0]
if {$mode eq "rtl"} {
    open_project RISC-V_CPU.xpr
    set sim [get_filesets sim_1]
    # No GUI waveform is needed in batch mode. The saved GUI layout is
    # specific to tb_RISC_V_CPU and would otherwise be loaded for every bench.
    set layouts [get_files -quiet -all *.wcfg]
    if {[llength $layouts]} {remove_files -fileset sim_1 $layouts}
    set_property xsim.simulate.runtime all $sim
    foreach bench [lsort [glob RISC-V_CPU.srcs/sim_1/new/tb_*.v]] {
        set top [file rootname [file tail $bench]]
        set_property top $top $sim
        update_compile_order -fileset sim_1
        launch_simulation -mode behavioral
        close_sim
    }
    close_project
} elseif {$mode eq "fpga"} {
    # Measure internal register paths without assuming a board or pin map.
    read_verilog [glob RISC-V_CPU.srcs/sources_1/new/*.v]
    synth_design -mode out_of_context -top RISC_V_CPU -part xc7k70tfbv676-1
    # Model a known clock buffer for this part. A board wrapper must
    # substitute the actual source and constrain the external interfaces.
    set_property HD.CLK_SRC BUFGCTRL_X0Y0 [get_ports clk]
    create_clock -name cpu_clk -period 10.000 [get_ports clk]
    set blocks [get_cells -quiet -hierarchical -filter {REF_NAME =~ RAMB*}]
    set cells [get_cells -quiet -hierarchical -filter {IS_PRIMITIVE}]
    puts "CPU primitives [llength $cells], RAM blocks [llength $blocks] ($blocks)"
    if {[llength $blocks] < 2} {error "Expected block RAM for both code and data"}
    if {[llength [get_cells -quiet -hierarchical -filter {REF_NAME =~ LD*}]]} {
        error "Unexpected latch inferred"
    }
    write_verilog -mode funcsim cpu_netlist.v
    opt_design
    place_design
    phys_opt_design
    route_design
    report_utilization -file utilization.rpt
    report_route_status -file route_status.rpt
    report_timing_summary -delay_type min_max -file timing.rpt
    foreach kind {max min} {
        set path [get_timing_paths -delay_type $kind -max_paths 1]
        if {![llength $path]} {error "Missing $kind clock path"}
        set slack [get_property SLACK $path]
        puts "CPU $kind slack $slack ns"
        if {$slack < 0} {
            puts [report_timing -delay_type $kind -max_paths 1 -return_string]
            error "Timing violation on $kind paths"
        }
    }
} else {
    error "Expected rtl or fpga"
}
exit
