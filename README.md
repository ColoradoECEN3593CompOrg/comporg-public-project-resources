# ECEN 3593 Project Resources

Everything you need to set up your computer and work through the seven project phases, where you build a pipelined RISC-V processor in SystemVerilog.

## Start here

1. **[Set up your computer](setup/README.md).** One script installs every tool on macOS, Linux, or Windows (through WSL).
2. **[Write and run RISC-V programs](guides/riscv-programs.md).** Assemble a program, step through it in a debugger, and turn it into the `init.mem` file your processor runs.
3. **[Simulate and debug hardware](guides/simulate-and-debug.md).** Compile SystemVerilog, check it for mistakes, and read waveforms.
4. **[SystemVerilog guide](guides/systemverilog.md).** The parts of the language the project uses, common mistakes, and the best tutorials.

## What helps with each phase

| Phase | You will be | Most useful sections |
|---|---|---|
| 1. Tooling | Running a program and a simulation, start to finish | [Setup](setup/README.md), all of [RISC-V programs](guides/riscv-programs.md), [Waveforms](guides/simulate-and-debug.md#look-at-waveforms) |
| 2. Decode | Pulling instructions apart into fields | [Slicing and sign extension](guides/systemverilog.md#bits-slicing-joining-and-sign-extension), [`always_comb` and `case`](guides/systemverilog.md#combinational-logic), [RISC-V references](#risc-v-references), [Writing test programs](guides/riscv-programs.md#write-good-test-programs) |
| 3. Pipeline | Splitting the design into stages | [Registers](guides/systemverilog.md#registers), [Enums and packages](guides/systemverilog.md#enums-and-packages), [Reading the log](guides/simulate-and-debug.md#read-the-log) |
| 4. `add` and `addi` | Adding control signals, an ALU, and writeback | [Modules and ports](guides/systemverilog.md#modules-and-ports), [Default values](guides/systemverilog.md#combinational-logic) |
| 5. Forwarding | Handling data hazards | [A debugging routine](guides/simulate-and-debug.md#a-debugging-routine), [Writing test programs](guides/riscv-programs.md#write-good-test-programs) |
| 6. ALU and branches | Supporting the remaining ALU operations, jumps, and branches, and writing tests that catch mistakes | [Signed and unsigned](guides/systemverilog.md#signed-and-unsigned), [Writing test programs](guides/riscv-programs.md#write-good-test-programs), [Check a program in QEMU](guides/riscv-programs.md#run-and-debug-it) |
| 7. Load and store | Adding data memory and stalls | [Slicing and sign extension](guides/systemverilog.md#bits-slicing-joining-and-sign-extension), [A debugging routine](guides/simulate-and-debug.md#a-debugging-routine) |

## Everyday commands

```bash
# Build init.mem from mytest.S, check, compile, and run, in Phases 2 to 7
./run_sim.sh mytest

# The same thing, one step at a time
./make_init_mem.sh mytest init.mem
verilator --lint-only -Wall --timing -f file_list.txt
iverilog -g2012 -o system_tb.out -c file_list.txt
vvp -n system_tb.out > out.log

# View the waveforms
gtkwave simulation_results.vcd
```

## RISC-V references

- [RISC-V reference card (PDF)](https://www.cs.sfu.ca/~ashriram/Courses/CS295/assets/notebooks/RISCV/RISCV_CARD.pdf): every RV32I instruction and its encoding on two pages. Keep it open for Phase 2.
- [Instruction encoder and decoder](https://luplab.gitlab.io/rvcodecjs/): type an instruction or its hex and see each field. Good for checking your decoder.
- [RISC-V specifications](https://docs.riscv.org/reference/isa/): the official definition, for when you need the exact rule.
- [RISC-V assembly manual](https://github.com/riscv-non-isa/riscv-asm-manual): assembler syntax and pseudo-instructions such as `li`, `j`, and `nop`.

## Working online instead

You can do the project without installing anything. Local tools are more convenient, because your editor, assembler, and simulator all work on the same files. Your code is graded with Icarus Verilog 13, so if a website uses another version, run your code with version 13 before you submit.

- [CPUlator](https://cpulator.01xz.net/?sys=rv32): assemble, run, and step through RISC-V programs.
- [EDA Playground](https://www.edaplayground.com/): run SystemVerilog with Icarus Verilog and view waveforms. Keep your own copy of your code.
- [Surfer](https://app.surfer-project.org/): open a `.vcd` waveform file in your browser.

## Using AI

See the syllabus for the AI policy.

## Found a problem?

If a step here doesn't work or you know a better tutorial, tell the course staff or [open an issue](https://github.com/ColoradoECEN3593CompOrg/comporg-public-project-resources/issues). Include your operating system and the output of `bash setup/check-tools.sh`. This repo is public, so don't post project code in an issue.
