# Write and Run RISC-V Programs

In this guide you'll assemble a small program, step through it, and turn it into a memory file for your own processor. It assumes you've [installed the tools](../setup/README.md). To work in your browser instead, use [CPUlator](https://cpulator.01xz.net/?sys=rv32).

The example is [`examples/riscv/hello.S`](../examples/riscv/hello.S):

```asm
    .section .text
    .globl _start

_start:
    li x10, 42          # load a value
loop:
    addi x10, x10, 1    # increment
    j loop              # infinite loop
```

## Build it

```bash
cd examples/riscv
riscv32-unknown-elf-as -march=rv32im -o hello.o hello.S
riscv32-unknown-elf-ld -Ttext=0x80000000 -o hello.elf hello.o
```

- `as`, the assembler, turns your source into an object file. `-march=rv32im` selects 32-bit RISC-V with multiply and divide.
- `ld`, the linker, turns object files into an executable. `-Ttext=0x80000000` places the program where the emulator's memory begins.

## See the machine code

```bash
riscv32-unknown-elf-objdump -d hello.elf
```

```
80000000 <_start>:
80000000:	02a00513          	li	a0,42

80000004 <loop>:
80000004:	00150513          	addi	a0,a0,1
80000008:	ffdff06f          	j	80000004 <loop>
```

The columns are the address, the machine code, and the instruction.

The registers have two sets of names: `a0` is another name for `x10`. To see the `x` names and the real instructions behind pseudo-instructions such as `li` and `j`, add `-M no-aliases,numeric`.

## Run and debug it

Your laptop's processor can't run RISC-V code, so QEMU emulates one that can. You'll control it from the debugger, gdb.

**In one terminal, start QEMU:**

```bash
qemu-system-riscv32 -nographic -machine virt -bios none -kernel hello.elf -S -s
```

It prints nothing and appears to hang. That's correct: `-S` makes it wait, and `-s` lets gdb connect on port 1234. **To quit QEMU, press Ctrl-A, let go, then press X.**

**In a second terminal, start gdb in the same folder:**

```bash
riscv32-unknown-elf-gdb hello.elf
```

Then, at the `(gdb)` prompt:

```
(gdb) target remote :1234
0x00001000 in ?? ()
(gdb) break *_start
Breakpoint 1 at 0x80000000
(gdb) continue
Breakpoint 1, 0x80000000 in _start ()
(gdb) stepi
0x80000004 in loop ()
(gdb) info registers x10
x10            0x2a                42
```

The program has loaded 42 into `x10`.

> **Keep the `*` in `break *_start`.** Without it, gdb treats the label as a C function and may put the breakpoint several instructions later, or even past the end of a short program. Then `continue` never stops. If that happens, press Ctrl-C.

> **Stop at the end of your program.** If it doesn't end in a loop, the processor carries on into whatever is in memory next. Use `stepi` once per instruction, or end your program with `done: j done`. If the address becomes `0x00000000`, you've gone too far: restart QEMU and gdb.

### Useful gdb commands

| Command | What it does |
|---|---|
| `stepi` | Run one instruction |
| `stepi 5` | Run five instructions |
| `break *loop` | Stop at the label `loop` |
| `break *0x80000008` | Stop at an address |
| `continue` | Run until the next breakpoint |
| `info registers` | Show all registers |
| `info registers x10 x11` | Show particular registers |
| `x/i $pc` | Show the next instruction |
| `x/5i $pc-8` | Show five instructions, starting two before the current one |
| `x/4xw 0x80001000` | Show four words of memory in hex |
| `quit` | Leave gdb |

### Make gdb show more

Put this in a file called `.gdbinit` in your home folder. gdb reads it at startup.

```
set disassemble-next-line on

define xregs
  info registers x0 x1 x2 x3 x4 x5 x6 x7 x8 x9 \
                 x10 x11 x12 x13 x14 x15 x16 x17 x18 x19 \
                 x20 x21 x22 x23 x24 x25 x26 x27 x28 x29 x30 x31
end
```

The first line shows the next instruction each time you stop. The rest adds an `xregs` command, which lists every register by its `x` name.

### Why it starts at `0x00001000`

The emulated machine starts in a small built-in ROM at `0x00001000`. Six instructions there do some setup and then jump to `0x80000000`, where main memory begins. That's why the linker places the program at that address, and why some registers aren't zero when it starts.

## Make a memory file for your processor

In simulation, your processor reads its program from a text file with one 32-bit instruction per line in hex. From Phase 2 on, a script in your project repo makes it. Give the program's name without `.S`:

```bash
./make_init_mem.sh mytest init.mem
```

In Phase 1 you do it by hand. `objcopy` extracts the raw machine code, and `hexdump` writes it as text:

```bash
riscv32-unknown-elf-objcopy -O binary hello.elf hello.bin
hexdump -v -e '1/4 "%08x\n"' hello.bin > init.mem
cat init.mem
```

```
02a00513
00150513
ffdff06f
```

Check it against the machine code from `objdump`.

If the script reports `Permission denied`, run `chmod +x make_init_mem.sh run_sim.sh`. If your simulation behaves strangely, look inside `init.mem`: when the script fails, the file is left over from an earlier program.

Your processor starts at address 0, not `0x80000000`, so the script links your program there. Labels, branches and jumps all work. Values you put in a `.data` section don't: your processor's data memory is separate and starts out as all zeros, so store a value before you load it.

## Write good test programs

- **Work out the expected result first,** and put it in a comment beside the instruction. Otherwise it's easy to talk yourself into a wrong answer.
- **Test one thing at a time,** and use a different destination register for each case so the log is easy to read.
- **Choose values that expose mistakes.** Include negative numbers, zero, and the largest and smallest immediates (2047 and -2048). Avoid operands that give the same answer for two operations: `2 + 2` and `2 * 2` look alike.
- **Try `x0` as a destination.** It must always read as zero.
- **Check yourself with QEMU.** Compare its registers with your processor's. This is most useful once your processor handles hazards.
- **Run for enough clock cycles.** The testbench stops after a fixed number, so a long program can be cut off.

`nop` is a real instruction, `addi x0, x0, 0`, so it appears in your memory file as `00000013`.
