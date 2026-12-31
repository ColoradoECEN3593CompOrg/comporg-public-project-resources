#!/usr/bin/env bash
# Checks the ECEN 3593 tools by using each one the way the project does.
# Needs no display, so it does not open the waveform viewers.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); qemu_pid=
cleanup() { if [ -n "$qemu_pid" ]; then kill "$qemu_pid" 2>/dev/null; fi; rm -rf "$work"; }
trap cleanup EXIT
fails=0

check() {  # check <description> <command...>
  local what=$1; shift
  if "$@" > "$work/log" 2>&1; then echo "  ok    $what"
  else echo "  FAIL  $what"; sed 's/^/          /' "$work/log" | head -15; fails=$((fails + 1)); fi
}

echo "System: $(uname -sm)"
echo "Commands:"
for c in riscv32-unknown-elf-as riscv32-unknown-elf-ld riscv32-unknown-elf-objdump \
         riscv32-unknown-elf-objcopy riscv32-unknown-elf-gdb qemu-system-riscv32 \
         iverilog vvp verilator gtkwave hexdump git; do
  if p=$(command -v "$c"); then echo "  ok    $c ($p)"
  else echo "  FAIL  $c is not on your PATH"; fails=$((fails + 1)); fi
done
if p=$(command -v surfer); then echo "  ok    surfer ($p)"
else echo "  note  surfer is not installed. Use gtkwave, or https://app.surfer-project.org"; fi

cp "$here"/examples/riscv/hello.S "$here"/examples/counter/* "$work"
cd "$work" || exit 1

to_hex() { riscv32-unknown-elf-objcopy -O binary hello.elf hello.bin &&
           hexdump -v -e '1/4 "%08x\n"' hello.bin > hello.mem; }
hex_ok() { printf '02a00513\n00150513\nffdff06f\n' | diff - hello.mem; }
run_in_qemu() {
  # Use a port based on our process ID so a QEMU you left open does not interfere.
  local port=$((20000 + $$ % 20000)) i
  qemu-system-riscv32 -display none -machine virt -bios none -kernel hello.elf \
    -S -gdb "tcp:127.0.0.1:$port" < /dev/null > qemu.log 2>&1 &
  qemu_pid=$!
  for i in 1 2 3 4 5 6 7 8 9 10; do
    sleep 1
    riscv32-unknown-elf-gdb -nx -batch -ex "target remote 127.0.0.1:$port" \
      -ex 'break *loop' -ex continue -ex 'info registers x10' hello.elf > gdb.log 2>&1 || true
    if grep -Eq '^(a0|x10) +0x2a' gdb.log; then return 0; fi
    kill -0 "$qemu_pid" 2>/dev/null || break
  done
  cat qemu.log gdb.log; return 1
}
sim_ok() { vvp -n counter_tb.out > sim.log && cat sim.log && grep -q 'PASS' sim.log && test -s counter_tb.vcd; }

echo "RISC-V programs:"
check "assemble"                 riscv32-unknown-elf-as -march=rv32im -o hello.o hello.S
check "link"                     riscv32-unknown-elf-ld -Ttext=0x80000000 -o hello.elf hello.o
check "convert to hex"           to_hex
check "machine code is correct"  hex_ok
check "run in QEMU with gdb"     run_in_qemu
echo "SystemVerilog:"
check "lint (verilator)"         verilator --lint-only -Wall --timing -f file_list.txt
check "compile (iverilog)"       iverilog -g2012 -o counter_tb.out -c file_list.txt
check "simulate"                 sim_ok

echo
if [ "$fails" -eq 0 ]; then echo "All checks passed."
else echo "$fails check(s) failed. See the troubleshooting section of setup/README.md."; exit 1; fi
