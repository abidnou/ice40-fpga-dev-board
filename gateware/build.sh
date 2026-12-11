#!/bin/bash
# Open-source flow: GHDL+Yosys -> nextpnr-ice40 -> icepack.  Program with: iceprog build/top.bin
export GHDL_PREFIX=${GHDL_PREFIX:-/usr/lib/ghdl/mcode/vhdl}
set -e; cd "$(dirname "$0")"; mkdir -p build
yosys -q -m ghdl -p "ghdl --std=08 rtl/uart_rx.vhd rtl/uart_tx.vhd rtl/top.vhd -e top; synth_ice40 -top top -json build/top.json" -l build/yosys.log
nextpnr-ice40 --up5k --package sg48 --json build/top.json --pcf top.pcf --asc build/top.asc --freq 12 -l build/nextpnr.log -q
icepack build/top.asc build/top.bin
grep -A12 "Device utilisation" build/nextpnr.log | head -14
grep "Max frequency for clock" build/nextpnr.log | tail -1
ls -l build/top.bin
