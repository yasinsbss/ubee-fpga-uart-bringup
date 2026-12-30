#!/bin/sh
# Run from any directory; requires Icarus Verilog 12 or newer on PATH.
set -eu
cd "$(dirname "$0")"
mkdir -p evidence/build
iverilog -g2012 -s tb_interrupt_order_manager -o evidence/build/irq.vvp RTL_files/sources_1/interrupt_order_manager.v RTL_files/sim_1/tb_interrupt_order_manager.sv
vvp evidence/build/irq.vvp > evidence/interrupt_test.log
cat evidence/interrupt_test.log
iverilog -g2012 -s tb_bram_hw1 -o evidence/build/bram.vvp IP/uBee_soc/src/uBee_native_bram.sv RTL_files/sim_1/tb_bram_hw1.sv
vvp evidence/build/bram.vvp > evidence/bram_test.log
cat evidence/bram_test.log
