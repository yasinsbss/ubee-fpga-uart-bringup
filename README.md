# uBee FPGA UART Bring-up

EHB326E project 1 integrates the uBee RISC-V SoC with AXI UART Lite in Vivado for the Arty A7 target. The testbench decodes the serial output and checks that the firmware sends `Hello from uBee on Arty A7` followed by CR/LF.

## Architecture

- Target part `xc7a100tcsg324-1`, 100 MHz system clock, and 9600-baud UART.
- `compiled_assembly_files/` contains the instruction and data memory images.
- `create_hw1.tcl` creates the Vivado project, block design, and local IP output products.
- `RTL_files/` contains the UART testbench and independent interrupt-priority and block RAM testbenches.

## Run the simulation

Open Vivado 2023.1 with no project open. In its Tcl console, run the following commands, replacing the first path with the path to this checkout:

```tcl
source C:/uBee/HW1/create_hw1.tcl
launch_simulation
run all
```

Vivado uses the bundled memory images and generates the project and vendor IP in `vivado_hw1/`. Start in a checkout without that generated directory. The recorded XSim PASS came from the original saved project. The project-creation script was reviewed separately.

The reset configuration uses `C_AUX_RESET_HIGH=1` because the auxiliary reset input is tied low. If a regenerated installation loads an outdated exported reset wrapper, `diagnose_reset_hw1.tcl` checks the active setting and `repair_reset_export_hw1.tcl` refreshes that export from the generated source.

## Recorded validation

- Vivado XSim printed the expected message and `PASS: tb_design_1_hello` at 29.511385 ms of simulated time. See the [transcript](evidence/xsim_pass_user_transcript.txt) and [UART waveform](evidence/uart_wave_screenshot.jpeg).
- Independent Icarus Verilog tests checked 65,536 interrupt-priority vectors and 12 block RAM operations. Re-run them with `sh run_standalone.sh` from a shell with Icarus Verilog 12 or newer.
- Run `python3 verify_package.py` to check the uBee IP references, memory images, and expected UART bytes.

This project was validated in behavioral simulation. Open [uart_hello.wcfg](evidence/uart_hello.wcfg) with a fresh simulation to use the saved signal layout.

## Upstream

The processor IP and baseline UART example are from [GSTL-ITU/uBee](https://github.com/GSTL-ITU/uBee/tree/8531207ea2c05bc6ff11bc3ca50293a12df83f52).
