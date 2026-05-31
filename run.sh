#!/bin/bash
set -e

MAX_KERNEL_SECTORS=1024

# 1. Compile long_mode.asm into an ELF object file so Cargo can link it natively with Rust
nasm -f elf64 src/long_mode.asm -o src/long_mode.o

# 2. Build the Rust kernel (Cargo automatically links src/long_mode.o if defined in build.rs)
cargo build

mkdir -p build

# 3. Extract the unified flat binary (Assembly Second Stage + Rust Kernel combined)
objcopy_tool="llvm-objcopy"
if ! command -v "$objcopy_tool" >/dev/null 2>&1; then
    objcopy_tool="objcopy"
fi

"$objcopy_tool" -O binary target/x86_64-unknown-none/debug/osdev-rust build/kernel.bin

kernel_size=$(wc -c < build/kernel.bin)
kernel_sectors=$(((kernel_size + 511) / 512))

if [ "$kernel_sectors" -le 0 ]; then
    echo "error: computed kernel sector count is invalid: $kernel_sectors" >&2
    exit 1
fi

if [ "$kernel_sectors" -gt "$MAX_KERNEL_SECTORS" ]; then
    echo "error: kernel requires $kernel_sectors sectors, exceeds MAX_KERNEL_SECTORS=$MAX_KERNEL_SECTORS" >&2
    exit 1
fi

# 4. Build the raw 512-byte boot sector with runtime-derived sector budget
nasm -f bin -DKERNEL_SECTORS="$kernel_sectors" src/boot.asm -o build/boot.bin
echo "Bootloader will read $kernel_sectors sectors ($kernel_size bytes kernel payload)."

# 5. Concatenate boot sector + entry/kernel space into the disk image
cat build/boot.bin build/kernel.bin > build/os-image.bin

# 6. Pad to 1.44MB floppy size
truncate -s 1474560 build/os-image.bin

# 7. Launch QEMU
qemu-system-x86_64 -drive format=raw,file=build/os-image.bin \
    -device qemu-xhci,id=xhci -device usb-kbd,bus=xhci.0 -device usb-tablet,bus=xhci.0