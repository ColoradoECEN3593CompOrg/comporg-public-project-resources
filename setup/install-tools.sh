#!/usr/bin/env bash
# Installs the ECEN 3593 project tools at fixed versions, without sudo.
# Works on macOS 12+ (Apple Silicon or Intel) and Linux (x86-64 or ARM64),
# including Ubuntu under WSL.
#
#   bash setup/install-tools.sh              install (safe to re-run)
#   COMPORG_TOOLS=/some/dir bash setup/...   install somewhere else
#
# Everything goes in ~/comporg-tools, plus one PATH line in your shell's
# startup file. To uninstall, delete both.
set -euo pipefail

OSS_DATE=2025-10-08      # OSS CAD Suite: Icarus Verilog, Verilator, GTKWave, Surfer
GCC_VER=15.2.0-1         # xPack RISC-V GCC: as, ld, objdump, objcopy, gdb
QEMU_VER=9.2.4-1         # xPack QEMU for RISC-V

DEST="${COMPORG_TOOLS:-$HOME/comporg-tools}"
DOWNLOADS="${COMPORG_DOWNLOADS:-$DEST/downloads}"

die() { echo "ERROR: $*" >&2; exit 1; }

case "$DEST" in *[[:space:]]*) die "the install path contains a space: $DEST
Set COMPORG_TOOLS to a path without spaces and run this again." ;; esac

os=$(uname -s); cpu=$(uname -m)
# A terminal running under Rosetta reports x86_64 on an Apple Silicon Mac.
if [ "$os" = Darwin ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ]; then
  cpu=arm64
fi

case "$os/$cpu" in
  Darwin/arm64)
    platform=darwin-arm64
    oss_sha=ccb1a8d573f4c48be507f2188eb0bd8646b93c9a1f1d892fc6ab2f057dc42950
    gcc_sha=6588e8351455fad8aca37551f0e5a5543f3346bfa9a837cf03cbd3bdd4989f8f
    qemu_sha=afe4910a2ccf023fee1ce01fb3cf497563fd5e92d786b7fff08cb139da1ac281 ;;
  Darwin/x86_64)
    platform=darwin-x64
    oss_sha=399f0b04f2b3112f5aff603500520844e5e7eb32cc4537dc31b710192f260488
    gcc_sha=98e83f097b10163869dabffd58389ac8e4eb41bae0f67124569158655be593ea
    qemu_sha=138554dd3c18d0663deec33a548a3ea73387d3b46382049f03bbc397cbdfba00 ;;
  Linux/x86_64)
    platform=linux-x64
    oss_sha=40d5c6b22e011dc0315e2ce27abfbf4051998c9c009bbda2fc64311514360d08
    gcc_sha=aaaa8060c914851a3e5ee1ba82cc3d6f80972f90638a05c6e823a37557a33758
    qemu_sha=7cd69277dcf32bb024351ea225d549577713302cc5141444bad12836d5967b8c ;;
  Linux/aarch64|Linux/arm64)
    platform=linux-arm64
    oss_sha=ef92d34518708cc2495ff8daafef697e747b2cda2c6c314c1ac8203516c33e74
    gcc_sha=4e60e2a54c16385e4e2476d08240f857495d5a61609d97e1ee49f72875a6ec1e
    qemu_sha=b90f76ebff7ecfa50e77c61a750534bdd0eb41deb793c0253fb3f583002a4aed ;;
  *) die "unsupported system: $os $cpu. On Windows, run this inside Ubuntu (WSL)." ;;
esac

for c in curl tar perl hexdump; do
  command -v "$c" >/dev/null || die "'$c' is missing. On Ubuntu: sudo apt install curl tar perl bsdextrautils"
done

sha256() {
  if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1
}

# fetch_and_unpack <name> <url> <sha256>
# Unpacks into $DEST/<name>, dropping the archive's top-level folder.
fetch_and_unpack() {
  local name=$1 url=$2 sha=$3 dir="$DEST/$1" file
  file="$DOWNLOADS/$(basename "$url")"
  if [ "$(cat "$dir/.installed" 2>/dev/null || true)" = "$sha" ]; then
    echo "== $name: already installed"; return
  fi
  if [ ! -f "$file" ]; then
    echo "== $name: downloading"
    curl -fL --retry 3 --progress-bar -o "$file.part" "$url" || die "download failed: $url"
    mv "$file.part" "$file"
  fi
  if [ "$(sha256 "$file")" != "$sha" ]; then
    rm -f "$file"
    die "checksum mismatch for $name. The download was damaged and has been removed; run this again."
  fi
  echo "== $name: unpacking (this can take a few minutes)"
  rm -rf "$dir"; mkdir -p "$dir"
  tar -xzf "$file" -C "$dir" --strip-components=1
  echo "$sha" > "$dir/.installed"
  if [ -z "${COMPORG_DOWNLOADS:-}" ]; then rm -f "$file"; fi
}

echo "Installing for $platform into $DEST"
echo "About 1 GB to download; allow 6 GB of free disk space."
mkdir -p "$DEST/bin" "$DOWNLOADS"

xpack=https://github.com/xpack-dev-tools
fetch_and_unpack oss-cad-suite \
  "https://github.com/YosysHQ/oss-cad-suite-build/releases/download/$OSS_DATE/oss-cad-suite-$platform-${OSS_DATE//-/}.tgz" "$oss_sha"
fetch_and_unpack riscv-gcc \
  "$xpack/riscv-none-elf-gcc-xpack/releases/download/v$GCC_VER/xpack-riscv-none-elf-gcc-$GCC_VER-$platform.tar.gz" "$gcc_sha"
fetch_and_unpack qemu-riscv \
  "$xpack/qemu-riscv-xpack/releases/download/v$QEMU_VER/xpack-qemu-riscv-$QEMU_VER-$platform.tar.gz" "$qemu_sha"

# Small launcher scripts, so that only the commands this course uses go on
# your PATH, under the riscv32-unknown-elf-* names used in the project repos.
launcher() {  # launcher <command> <program> [default options]
  local cmd=$1 prog=$2; shift 2
  printf '#!/bin/sh\nexec "%s"%s "$@"\n' "$prog" "${*:+ $*}" > "$DEST/bin/$cmd"
  chmod +x "$DEST/bin/$cmd"
}
for t in iverilog vvp verilator gtkwave; do
  launcher "$t" "$DEST/oss-cad-suite/bin/$t"
done
# The Linux ARM64 download does not include Surfer.
if [ -x "$DEST/oss-cad-suite/bin/surfer" ]; then
  launcher surfer "$DEST/oss-cad-suite/bin/surfer"
else
  rm -f "$DEST/bin/surfer"
fi
for t in objcopy objdump readelf nm size gdb; do
  launcher "riscv32-unknown-elf-$t" "$DEST/riscv-gcc/bin/riscv-none-elf-$t"
done
# These two default to 64-bit, so ask for 32-bit.
launcher riscv32-unknown-elf-as "$DEST/riscv-gcc/bin/riscv-none-elf-as" -march=rv32im -mabi=ilp32
launcher riscv32-unknown-elf-ld "$DEST/riscv-gcc/bin/riscv-none-elf-ld" -m elf32lriscv
launcher qemu-system-riscv32 "$DEST/qemu-riscv/bin/qemu-system-riscv32"

# Put the launchers on the PATH, once.
case "$(basename "${SHELL:-bash}")" in
  zsh)  rc="$HOME/.zshrc" ;;
  bash) if [ "$os" = Darwin ]; then rc="$HOME/.bash_profile"; else rc="$HOME/.bashrc"; fi ;;
  *)    rc="" ;;
esac
line="export PATH=\"$DEST/bin:\$PATH\"  # ECEN 3593 tools"
if [ -z "$rc" ]; then
  echo "Add $DEST/bin to your PATH in your shell's startup file."
elif ! grep -qF "$line" "$rc" 2>/dev/null; then
  printf '\n%s\n' "$line" >> "$rc"
  echo "Added $DEST/bin to your PATH in $rc"
fi

echo
echo "Done. Open a NEW terminal, then check the install with:"
echo "  bash setup/check-tools.sh"
