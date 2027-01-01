# RV32I RISC-V Processor: single-cycle and 5-stage pipelined core

A RISC-V (RV32I) processor designed from scratch in SystemVerilog, built in two versions: a **single-cycle core** and a **5-stage pipelined core** (IF, ID, EX, MEM, WB). Both cores are verified instruction by instruction against **Spike**, the official RISC-V reference simulator, and both are synthesized and timed in Vivado for an Artix-7 FPGA.

The project also includes two memory-mapped peripherals: a **hardware CRC-16 accelerator** (the checksum used by MAVLink) and an **LED output register**.

> Author: Gadidesi Deekshitha (ECE). Tools: Vivado 2023.2 (xsim), Spike, riscv64-unknown-elf-gcc, Python 3, WSL Ubuntu.

---

## Results at a glance

### Verification: pipelined core against Spike

Every retired instruction (program counter, instruction word, register written and value written) is compared with Spike's commit log.

| Program | Instructions | Cycles | CPI | Spike match |
|---|---|---|---|---|
| sum | 304 | 505 | 1.66 | yes |
| logic | 16 | 19 | 1.19 | yes |
| call | 9 | 20 | 2.22 | yes |
| branch | 22 | 33 | 1.50 | yes |
| upper | 16 | 19 | 1.19 | yes |
| mem2 | 17 | 20 | 1.18 | yes |
| crc1 | 54 | 69 | 1.28 | yes |
| crc2 | 384 | 498 | 1.30 | yes |
| crc3 | 1329 | 1724 | 1.30 | yes |
| **All nine** | **2151** | **2907** | **1.35** | **9 of 9** |

Spike cannot model the CRC and LED peripherals, so the two programs that use them (`crc_hw`, `led_test`) are checked with self-checking testbenches instead (`cpu_pipe_hw_tb`, `cpu_pipe_led_tb`).

### Hardware CRC accelerator

| | Single-cycle core | Pipelined core |
|---|---|---|
| Software CRC (parser) | 351 cycles | - |
| Hardware CRC (parser) | 86 cycles | - |
| Speedup (cycles) | about 4.1x | - |
| `crc_hw` whole program | 120 cycles | 176 cycles (CPI 1.47) |

### FPGA timing and area (Vivado 2023.2, xc7a35tcpg236-1, out-of-context)

Both numbers are for the same program (`crc_hw`) in instruction memory. Maximum clock is estimated as 1 / (clock period - worst negative slack).

| | Single-cycle | 5-stage pipeline |
|---|---|---|
| Slowest path | about 15.3 ns | about 9.2 ns |
| Estimated max clock | about 65 MHz | about 108 MHz |
| LUTs | 1125 | 1317 |
| Registers | 47 | 499 |
| `crc_hw` run time (cycles / clock) | about 1.84 us | about 1.63 us |

**Reading the numbers honestly:** the pipeline's clock is about 1.65x faster, but it needs more cycles per instruction (CPI 1.35 on average), so the real speedup on `crc_hw` is about 1.13x. The pipeline's advantage grows on longer programs with few branches. LUT counts and timing depend on the program loaded in the instruction ROM (constant ROM contents let the synthesizer remove unused logic), so they are only comparable when the same program is used.

### A timing fix, measured

The first pipeline timing report showed the slowest path ending at the reset pin of the ID/EX register: the branch-taken decision drove a flush signal with a fan-out of 158, and 80% of the delay was routing. Clearing only the control bits of ID/EX on a bubble (the data fields are don't-care) removed that fan-out. Behaviour was unchanged: same cycle counts, all programs still match Spike. (Before and after were not measured on the identical program, so the exact gain from this change alone is not claimed.)

---

## Live pipeline viewer

An interactive replay of the pipeline, recorded from the RTL simulation: the five stages, stalls, flushes, forwarding and the registers, one clock cycle at a time.

**Open it: https://deekshithagadidesi.github.io/riscv-rv32i-5stage-pipeline/viewer/**

The trace is written by `tb/pipeline/cpu_pipe_trace_tb.sv` (`run_pipe.bat cpu_pipe_trace_tb`), and the page in `docs/viewer` plays it back. Nothing on the page is modelled: it shows what the RTL held in each stage on each cycle.

---

## Architecture

### Single-cycle core
Fetch, decode, execute, memory and write-back in one clock cycle. Modules: `pc`, `pc_next`, `instruction_mem`, `control_unit`, `imm_gen`, `regfile`, `alu`, `branch_cmp`, `data_mem`, plus the peripherals.

### 5-stage pipelined core (`rtl/pipeline/cpu_pipe.sv`)

| Stage | What it does |
|---|---|
| IF | fetch the instruction at the PC |
| ID | decode, read registers (write-through bypass from WB), generate the immediate |
| EX | ALU, branch compare, jump target; branches and jumps are resolved here |
| MEM | data memory and the memory-mapped peripherals |
| WB | choose ALU result, loaded data or PC+4 and write the register |

Hazard handling:
- **Data forwarding** from EX/MEM and MEM/WB into the ALU inputs, the branch comparator, the store data and the `jalr` target (`forward_unit.sv`). The newest value wins, and `x0` is never forwarded.
- **Load-use stall:** one bubble when the instruction after a load really reads the loaded register (`hazard_unit.sv`).
- **Control hazards:** branches and jumps are predicted not-taken and resolved in EX. A taken branch, `jal` or `jalr` flushes two instructions (a 2-cycle penalty).
- Bubbles carry a valid bit of 0 and zeroed controls, so they cannot write registers or memory.

### Memory map

| Address | Device |
|---|---|
| `0x80000000` and up | program (instruction memory, in the Spike flow) |
| `0x80001000` region | data memory |
| `0x4xxxxxxx` | CRC peripheral: offset 0 = init, 4 = write a byte, 8 = read the result |
| `0x5xxxxxxx` | LED register (16 bits) |

---

## How the verification works

1. A test program (`programs/*.S`) is assembled and linked with `riscv64-unknown-elf-gcc`.
2. `scripts/mkhex.py` turns it into `program.hex` for the instruction memory.
3. Spike runs the same program and writes a **commit log** (every retired instruction and register write).
4. The RTL testbench (`cpu_pipe_lockstep_tb`) runs the program and writes its own trace (`rtl.trace`), one line per retired instruction.
5. `scripts/compare.py` checks the two traces line by line and reports `MATCH` or the first difference.

`scripts/regress.sh` runs all nine programs and prints the table above in one command.

Other testbenches (in `tb/pipeline`) are self-checking and print PASS/FAIL lines: forwarding unit, hazard unit, register file, a stall test, a branch/flush test, and the peripheral tests.

---

## Repository layout

```
rtl/single_cycle/       single-cycle core
rtl/pipeline/           5-stage core, forwarding and hazard units, peripherals
tb/single_cycle/        testbenches for the single-cycle core
tb/pipeline/            testbenches for the pipelined core
tb/pipeline_early_tests/ early skeleton tests built while the pipeline was grown stage by stage
programs/               assembly test programs and the linker script
scripts/                simulation, Spike comparison and regression scripts
constraints/            Vivado clock constraint
docs/viewer/            the live pipeline viewer (GitHub Pages)
docs/images/            screenshots of results
```

## How to run

Requirements: Vivado 2023.2 (xsim) on Windows, WSL Ubuntu with Spike and `riscv64-unknown-elf-gcc`.

The scripts and testbenches use these Windows paths. If you put the project somewhere else, change them in `scripts/` and in the testbenches' `INIT_FILE` parameter:

- project folder `C:\riscv`, program file `C:\riscv\program.hex`, trace file `C:\riscv\rtl.trace`

Steps for one program (example: `sum`), from `~/riscv` in Ubuntu and Command Prompt in Windows:

```
bash /mnt/c/riscv/prep2.sh sum                      (Ubuntu: build, run Spike)
C:\riscv\run_pipe.bat cpu_pipe_lockstep_tb          (Windows: simulate the pipeline)
python3 /mnt/c/riscv/compare.py sum                 (Ubuntu: compare)
```

Or run all nine at once: `bash /mnt/c/riscv/regress.sh`.

---

## Limitations

- Implements RV32I integer instructions only: no M/A/C extensions, no CSRs, no interrupts or exceptions.
- No branch prediction (always not-taken), so taken branches cost 2 cycles.
- Verified in simulation and by synthesis and implementation in Vivado. **Not yet run on a physical FPGA board** (a board demo is in progress).
- Timing numbers are post-implementation estimates from out-of-context runs, without pin placement.
- Not yet run against the official `riscv-arch-test` suite.

## Roadmap

- [ ] Board demo: LED program running on an FPGA board
- [x] Browser-based pipeline viewer replaying real RTL traces
- [ ] Memory-mapped multiply-accumulate accelerator
- [ ] Small quantized neural network running on the core, with measured speedup from the accelerator
- [ ] Branch prediction
- [ ] `riscv-arch-test` compliance run

## Screenshots

Add your screenshots to `docs/images/` and link them here: Spike matches, testbench PASS output, Vivado timing and utilization.
