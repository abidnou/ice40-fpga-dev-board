# iCE40UP5K FPGA Development Board

![KiCad](https://img.shields.io/badge/KiCad-7-blue) ![PCB](https://img.shields.io/badge/PCB-4--layer-green) ![DRC](https://img.shields.io/badge/DRC-0%20errors-brightgreen) ![HDL](https://img.shields.io/badge/HDL-VHDL-orange)

*Personal project by Nour Abid. KiCad 7, 4-layer PCB, open-source VHDL toolchain (GHDL + Yosys + nextpnr).*

This is a compact 70 × 46 mm FPGA board built around the Lattice **iCE40 UltraPlus UP5K**. One USB-C cable does three jobs:
- powers the board;
- programs the FPGA through an on-board **FT2232H** (the same scheme as the iCEBreaker and the Lattice iCEstick);
- gives a UART link to the PC.

Two **Digilent PMOD** ports make it easy to extend.

![top](images/board_3d.png)

## Specifications

| Item | Value |
|---|---|
| FPGA | iCE40UP5K-SG48 (5280 LUTs, 1 Mbit SPRAM, 120 kbit EBR, 8 DSP blocks, PLL) |
| Programmer / UART | FT2232HL. Channel A: MPSSE SPI to the flash and FPGA (`iceprog`). Channel B: UART 115200 Bd |
| Configuration | W25Q32JV 32 Mbit SPI flash. CRESET and CDONE are controlled by the FT2232H |
| Clock | 12 MHz oscillator on FPGA pin 35 (global buffer); 12 MHz crystal for the FT2232H |
| Power | USB-C (5.1 kΩ CC pull-downs), 500 mA polyfuse, USBLC6 ESD protection, AP2112K-3.3 and AP2112K-1.2 LDOs. The FT2232H core runs from its internal 1.8 V regulator |
| User I/O | 2 × 12-pin PMOD (16 I/O), RGB LED on the hard constant-current drivers, 2 LEDs, 2 push-buttons |
| PCB | 70 × 46 mm, 1.6 mm FR-4, 4 layers: **F.Cu signal / In1 GND / In2 +3V3 / B.Cu signal** |
| Rules | 0.2 mm tracks / 0.15 mm clearance; supply nets 0.25–0.4 mm; USB pair 0.3 mm; vias 0.6/0.3 mm |

## Hardware design notes

- **Stack-up:** the GND plane sits directly under the top signal layer, so every fast signal (SPI, USB, clock) has a continuous return path.
- **Supply fan-out:** every GND and +3V3 pin escapes to its plane through its own via (103 fan-outs, plus a 3 × 3 thermal via grid in the QFN exposed pad). Outer layers carry GND pours stitched every 3.5 mm.
- **VCCPLL:** filtered with 100 Ω + 10 µF + 100 nF, as Lattice TN1252 recommends.
- **Pin assignment:** done with the PCB in mind. PMOD A uses the top edge of the QFN and PMOD B the right and bottom edges, so the I/O fans out towards its connector without crossings. The pin constraints are generated from the same netlist source as the KiCad schematic, so the gateware and the PCB cannot disagree.
- **RGB LED:** driven by the `SB_RGBA_DRV` hard IP (open-drain constant current), so it needs no series resistors.

## Verification

- **Schematic ↔ design source:** netlist check, 250/250 pins match.
- **PCB DRC (KiCad 7):** **0 errors, 0 unconnected pads.**
- **Gateware:**
  - The UART echo loop simulates in GHDL (self-checking testbench: `TEST PASSED`).
  - Synthesis → place & route → bitstream completes: 268 / 5280 LCs (5 %), Fmax 31 MHz against the 12 MHz target.

## Board

![PCB top view](images/board_top.png)

## Schematic

![Schematic](images/schematic.png)

## Demo gateware (`gateware/`)

- **LED1:** heartbeat. **LED2:** mirrors BTN2.
- **RGB LED:** breathes red → green → blue. Hold BTN1 to freeze it.
- **UART:** echoes every received byte, with letters upper-cased (`hello` → `HELLO`).
- **PMOD A/B:** a walking-one pattern, for probing with a scope or logic analyser.

```bash
cd gateware
./build.sh                 # GHDL + Yosys -> nextpnr-ice40 -> icepack
iceprog build/top.bin      # program the SPI flash through the FT2232H (channel A)
screen /dev/ttyUSB1 115200 # UART on channel B
```

## Code structure

```
gateware/rtl/      top.vhd, uart_rx.vhd, uart_tx.vhd
gateware/sim/      tb_uart.vhd (GHDL self-checking testbench)
gateware/build.sh  GHDL + Yosys -> nextpnr-ice40 -> icepack
```

## Author

**Nour Abid**, Electronics & Embedded Systems Engineer · [LinkedIn](https://www.linkedin.com/in/abid-nour/) · [Portfolio](https://nourabid.netlify.app/)
