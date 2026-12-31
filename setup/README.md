# Set Up Your Computer

One script installs every tool the project uses, at the same versions for everyone. It doesn't need `sudo`, and it keeps everything in one folder, `~/comporg-tools`.

You need about 6 GB of free disk space and a good connection: the download is about 1 GB.

## 1. Get your system ready

<details open>
<summary><b>macOS</b> (macOS 12 or newer, Apple Silicon or Intel)</summary>

Open the Terminal app and install Apple's command line tools, which include `git`:

```bash
xcode-select --install
```

If it says they are already installed, carry on. You don't need Homebrew.
</details>

<details>
<summary><b>Windows</b> (through WSL)</summary>

The tools run in Ubuntu, inside Windows Subsystem for Linux (WSL).

1. Open PowerShell as administrator and run:
   ```powershell
   wsl --install -d Ubuntu-24.04
   ```
2. Restart if asked, then open **Ubuntu 24.04** from the Start menu and choose a username and password.
3. Follow the Ubuntu steps below, inside that Ubuntu window.

Keep your project in your Linux home folder (`~`), not under `/mnt/c`, where file access is much slower. If you use VS Code, install its **WSL** extension, then run `code .` from your project folder in Ubuntu.
</details>

<details>
<summary><b>Ubuntu 24.04</b> (including WSL)</summary>

```bash
sudo apt update
sudo apt install git curl perl bsdextrautils libxkbcommon-x11-0
```
</details>

## 2. Install the tools

```bash
cd ~
git clone https://github.com/ColoradoECEN3593CompOrg/comporg-public-project-resources.git
cd comporg-public-project-resources
bash setup/install-tools.sh
```

If it is interrupted, run the last command again. It skips the tools it has already installed.

## 3. Check that everything works

Open a **new** terminal, so that it picks up the new commands:

```bash
cd ~/comporg-public-project-resources
bash setup/check-tools.sh
```

This assembles a program, runs it in an emulator, and simulates a small circuit. It should end with `All checks passed.`

Then check that the waveform viewer opens a window:

```bash
cd examples/counter
iverilog -g2012 -o counter_tb.out -c file_list.txt
vvp -n counter_tb.out
gtkwave counter_tb.vcd
```

The simulation prints `PASS`, and GTKWave opens. The first launch can take a little while. You're ready for [your first RISC-V program](../guides/riscv-programs.md).

## What was installed

| Tool | Version | Used for |
|---|---|---|
| `riscv32-unknown-elf-as`, `-ld`, `-objdump`, `-objcopy`, `-gdb` | [xPack RISC-V GCC](https://github.com/xpack-dev-tools/riscv-none-elf-gcc-xpack) 15.2.0-1 | Building and debugging RISC-V programs |
| `qemu-system-riscv32` | [xPack QEMU](https://github.com/xpack-dev-tools/qemu-riscv-xpack) 9.2.4-1 | Running RISC-V programs |
| `iverilog`, `vvp` | Icarus Verilog 13 development build, from [OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build) 2025-10-08 | Simulating SystemVerilog |
| `verilator` | 5.041 development build, from OSS CAD Suite | Finding mistakes in SystemVerilog |
| `gtkwave`, `surfer` | GTKWave 3.4.0 and Surfer 0.4.0, from OSS CAD Suite (no Surfer on Linux ARM) | Viewing waveforms |

## Troubleshooting

**`command not found` after installing.** Open a new terminal. If that doesn't help, run `export PATH="$HOME/comporg-tools/bin:$PATH"` and add that line to `~/.zshrc` (macOS) or `~/.bashrc` (Ubuntu).

**`checksum mismatch`.** The download was damaged, and the script has already removed it. Run the script again.

**macOS says a tool "cannot be opened" or "is damaged".** macOS blocks some programs that were downloaded with a web browser. The script's own downloads shouldn't be affected, but if you see this, run:

```bash
xattr -dr com.apple.quarantine ~/comporg-tools
```

**GTKWave doesn't open on Windows.** Run `wsl --update` in PowerShell, then `wsl --shutdown`, and reopen Ubuntu. Windows 10 needs to be fully up to date for WSL to show windows.

**GTKWave still doesn't open.** Run `surfer yourfile.vcd` (not installed on Linux ARM), or open the file at [app.surfer-project.org](https://app.surfer-project.org/).

**A different version runs.** `which iverilog` should print a path inside `comporg-tools`. If it doesn't, another copy comes first on your PATH.

**Remove everything.** Delete the `~/comporg-tools` folder and the line ending in `# ECEN 3593 tools` in your shell's startup file.

## Installing the tools another way

The script is the setup we test. If you would rather use a package manager, your versions will differ from everyone else's. Your code is graded with Icarus Verilog 13, and the project's `run_sim.sh` stops if it finds another version.

<details>
<summary>Ubuntu 24.04 packages</summary>

```bash
sudo apt install iverilog verilator gtkwave qemu-system-misc gdb-multiarch bsdextrautils

sudo mkdir -p /opt/riscv
wget https://github.com/stnolting/riscv-gcc-prebuilt/releases/download/rv32i-131023/riscv32-unknown-elf.gcc-13.2.0.tar.gz
sudo tar -xzf riscv32-unknown-elf.gcc-13.2.0.tar.gz -C /opt/riscv
echo 'export PATH=/opt/riscv/bin:$PATH' >> ~/.bashrc
```

Differences to know about:

- This compiler download is for x86-64 only.
- Use `gdb-multiarch` where the guides use `riscv32-unknown-elf-gdb`.
- Ubuntu's Icarus Verilog is version 12, which accepts some code that version 13 rejects, such as assigning a plain number to an enum. To use it anyway, run `ANY_ICARUS=1 ./run_sim.sh mytest`, and check your code with version 13 before you submit.
</details>

<details>
<summary>macOS with Homebrew</summary>

```bash
brew install icarus-verilog verilator surfer qemu riscv64-elf-binutils riscv64-elf-gdb
```

Differences to know about:

- Homebrew no longer has GTKWave, so use `surfer`.
- Homebrew installs whatever version is newest. Check that `iverilog -V` says 13.
- The RISC-V commands start with `riscv64-elf-`. The project's scripts find them, but in the guides' commands you need to change the name.
- The linker defaults to 64-bit. When you run `ld` yourself, add `-m elf32lriscv`.
</details>
