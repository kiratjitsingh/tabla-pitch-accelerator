set period 100.0

if {[info exists ::env(PERIOD)]} {
    set period $::env(PERIOD)
}

read_liberty technology/Nangate45.lib
read_verilog results/synthesis/pitch_estimator.v

link_design pitch_estimator

create_clock -name core_clk -period $period [get_ports clk]

set inputs [get_ports {reset s_axis_tdata* s_axis_tvalid m_axis_tready}]

set_input_delay -clock core_clk -max 0.2 $inputs
set_input_delay -clock core_clk -min 0.0 $inputs

set_output_delay -clock core_clk -max 0.2 [all_outputs]
set_output_delay -clock core_clk -min 0.0 [all_outputs]

set_input_transition 0.05 $inputs
set_load 5.0 [all_outputs]

puts "===== CLOCK PERIOD: $period ns ====="

puts "===== SETUP TIMING ====="
report_checks -path_delay max -digits 4

puts "===== HOLD TIMING ====="
report_checks -path_delay min -digits 4

puts "===== CONSTRAINT CHECK ====="
check_setup

exit
