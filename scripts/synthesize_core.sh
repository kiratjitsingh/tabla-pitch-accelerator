#!/usr/bin/env bash

set -e

cd "$(dirname "$0")/.."

mkdir -p results/synthesis

yosys -Q -T -p "
    read_liberty -lib technology/Nangate45.lib
    read_verilog -sv rtl/*.sv

    synth -top pitch_core -flatten -noabc

    dfflibmap -liberty technology/Nangate45.lib
    abc -liberty technology/Nangate45.lib

    clean
    check
    stat -liberty technology/Nangate45.lib

    write_verilog -noattr -noexpr -nodec \
        results/synthesis/core.v
" > results/synthesis/core.log

tail -n 55 results/synthesis/core.log
