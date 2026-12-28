# 5-Stage Pipelined RV32I CPU

A five-stage pipelined RISC-V (RV32I) CPU core written in Verilog and simulated with Icarus Verilog. It is a standalone core for simulation: there is no operating system support and no privileged architecture. It is checked with directed, self-checking testbenches.

The top-level module is `cpu_pipe` in `rtl/cpu_pipe.v`. A simpler single-cycle version (`cpu_single`) is kept in the repo as a reference.

## Pipeline

```
 IF          ID               EX                 MEM         WB
+----+ IF/ID +--------+ ID/EX +-------------+ EX/MEM +------+ MEM/WB +-----------+
| PC |------>| decode |------>| ALU         |-------->| data |------->| write     |
|imem|       | regfile|       | branch/jump |         | mem  |        | back to   |
+----+       | imm gen|       | forwarding  |         +------+        | regfile   |
             +--------+       +-------------+                         +-----------+
```

| Stage | What it does |
|-------|--------------|
| IF  | Fetches the instruction at the PC from instruction memory |
| ID  | Decodes the instruction, reads the register file, generates the immediate, detects load-use hazards |
| EX  | ALU operation, address calculation, branch condition and jump target, forwarding muxes |
| MEM | Data memory read or write |
| WB  | Selects the ALU result or loaded data and writes it to the register file |

### Hazard handling

- **Forwarding:** results from the MEM and WB stages are forwarded to the EX stage inputs. MEM has priority over WB because it holds the newer value. There is also a WB-to-ID bypass so an instruction reading a register in the same cycle it is written gets the new value.
- **Load-use stall:** if the instruction in ID needs the result of a load that is currently in EX, the PC and IF/ID register are held for one cycle and a bubble is inserted into ID/EX.
- **Branch and jump flush:** branches and jumps are resolved in EX. When one is taken, the PC is redirected and the two younger instructions (in IF/ID and ID/EX) are turned into bubbles, so a taken branch or jump costs two cycles.

## Supported instructions

| Group | Instructions |
|-------|--------------|
| Register ALU | `add` `sub` `and` `or` `xor` `sll` `srl` `sra` `slt` `sltu` |
| Immediate ALU | `addi` `andi` `ori` `xori` `slli` `srli` `srai` `slti` `sltiu` |
| Loads | `lb` `lh` `lw` `lbu` `lhu` |
| Stores | `sb` `sh` `sw` |
| Branches | `beq` `bne` `blt` `bge` `bltu` `bgeu` |
| Jumps | `jal` `jalr` |
| Upper immediate | `lui` `auipc` |

Memory is little-endian. Data memory and instruction memory are each 256 words (1 KB).

## Repository layout

```
rtl/     design files (cpu_pipe.v is the top level)
tb/      testbenches
tests/   hex programs loaded by the testbenches
program.hex   default program loaded by imem when no testbench overrides it
Makefile      make test
run_tests.ps1 same thing for Windows PowerShell
```

## Running the tests

You need [Icarus Verilog](https://steveicarus.github.io/iverilog/) (`iverilog` and `vvp`) on your PATH. Run everything from the repository root, because the testbenches load `tests/*.hex` using relative paths.

Linux, macOS or MSYS2:

```sh
make test
```

Windows PowerShell:

```powershell
.\run_tests.ps1
```

To run only the pipelined CPU testbench by hand:

```powershell
iverilog -g2012 -o pipe.out rtl/cpu_pipe.v rtl/pc.v rtl/imem.v rtl/control.v rtl/imm_gen.v rtl/regfile.v rtl/alu.v rtl/dmem.v tb/cpu_pipe_tb.v; if ($?) { vvp pipe.out }
```

A passing run ends with `ALL TESTS PASSED`. You will also see warnings like `$readmemh(...): Not enough words in the file`. These are expected: the hex programs are shorter than the 256-word memory, and the rest of the memory is left as zeros.

Each testbench also writes a `.vcd` waveform file that can be opened in GTKWave. These are ignored by git.

## What the tests cover

Pipelined CPU (`tb/cpu_pipe_tb.v`, 42 checks):

| Program | What it checks |
|---------|----------------|
| `pipe_add.hex` | `addi` and `add` with no hazards (nops between instructions) |
| `pipe_ldst.hex` | `sw` followed by `lw` |
| `pipe_fwd.hex` | back-to-back dependent instructions, so forwarding from MEM and WB, and a store that uses a forwarded value |
| `loop.hex` | a loop with `bne`, wrong-path instructions are flushed |
| `jal_lui.hex` | `jal` skips an instruction and writes the return address, `lui` |
| `pipe_load_use.hex` | `lw` followed by a dependent `add`: exactly one stall, correct results |
| `pipe_branch.hex` | all six branch conditions, with signed and unsigned cases (x1 = -1, x2 = 1) |
| `pipe_jalr.hex` | `jalr` to a computed address, instructions after it are skipped |
| `pipe_jalr_return.hex` | function call with `jal` and return with `jalr` |
| `pipe_auipc.hex` | `auipc` (result 0x200C) |
| `pipe_narrow_ldst.hex` | `sb` `sh` `lb` `lbu` `lh` `lhu` `lw`, sign and zero extension |

Module tests: `alu_tb` (all ALU ops and the zero flag), `control_tb`, `imm_gen_tb`, `regfile_tb` (including x0 staying zero), `dmem_tb` (word access), `pc_tb`, `imem_tb`.

Single-cycle CPU (`tb/cpu_single_tb.v`, 13 checks): add, load/store, loop, `jal`/`lui`, and x0 staying zero.

## Limitations

- Only directed tests. There is no randomized testing, no reference model comparison, and no formal verification.
- Not verified against the official RISC-V compliance suite, so full RV32I compliance is not claimed.
- `ecall`, `ebreak`, `fence`, CSRs, interrupts and exceptions are not implemented. No operating system or privileged mode support.
- Misaligned loads and stores are not handled. Halfword and word accesses must be naturally aligned.
- No M or C extensions.
- No benchmark, CPI, timing or synthesis results.
- The single-cycle core (`cpu_single`) only supports the original small subset (no `jalr`, `auipc`, or `blt`-style branches).

## Possible future work

- Python reference model and randomized instruction regression
- Run compiled C programs (needs the toolchain and a linker script)
- Branch prediction to reduce the two-cycle branch penalty
