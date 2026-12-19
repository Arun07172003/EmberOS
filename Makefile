# ---------------------------------------------------------
# EmberOS build
#
# Disk image layout (512-byte sectors):
#   LBA 0      stage1.bin   boot sector, loads stage 2
#   LBA 1-4    stage2.bin   A20, loads kernel, protected mode
#   LBA 5..    kernel.bin   linked to run at 0x10000
# ---------------------------------------------------------

ASM     = nasm
CC      = i686-elf-gcc
OBJCOPY = i686-elf-objcopy
BUILD   = build

# C flags:
#   -ffreestanding   no hosted C library; only freestanding headers
#   -fno-pie         plain absolute addresses (no position-independent code)
#   -fno-stack-protector   that feature needs C library support
#   -fno-tree-loop-distribute-patterns
#                    stop GCC turning our own loops (even inside memset)
#                    into calls to memset/memcpy
#   -g               debug info, so gdb can show C source lines
#   -MMD -MP         write .d files so header changes trigger rebuilds
CFLAGS  = -std=gnu11 -ffreestanding -O2 -g -Wall -Wextra \
          -fno-pie -fno-stack-protector -fno-tree-loop-distribute-patterns \
          -MMD -MP
LDFLAGS = -T src/kernel/linker.ld -ffreestanding -nostdlib
LIBS    = -lgcc                 # GCC helper routines (e.g. 64-bit division)

C_SRCS    = $(wildcard src/kernel/*.c)
C_OBJS    = $(patsubst src/kernel/%.c,$(BUILD)/%.o,$(C_SRCS))
ENTRY_OBJ = $(BUILD)/entry.o    # must be linked first

all: $(BUILD)/boot.bin

# ---------------------------------------------------------
# disk image
# ---------------------------------------------------------
$(BUILD)/boot.bin: $(BUILD)/stage1.bin $(BUILD)/stage2.bin $(BUILD)/kernel.bin
	cat $^ > $@

# ---------------------------------------------------------
# bootloader
# ---------------------------------------------------------
$(BUILD)/stage1.bin: src/boot/stage1.asm src/boot/disk.asm | $(BUILD)
	$(ASM) -f bin -I src/boot/ $< -o $@ -l $(BUILD)/stage1.lst
	@test $$(stat -c%s $@) -eq 512 || (echo "ERROR: stage1 is not 512 bytes"; rm -f $@; exit 1)

# stage 2 is assembled after the kernel is built, so it can be told
# how many sectors the kernel takes
$(BUILD)/stage2.bin: src/boot/stage2.asm src/boot/disk.asm $(BUILD)/kernel.bin | $(BUILD)
	$(ASM) -f bin -I src/boot/ \
	    -DKERNEL_SECTORS=$$(( $$(stat -c%s $(BUILD)/kernel.bin) / 512 )) \
	    $< -o $@ -l $(BUILD)/stage2.lst
	@test $$(stat -c%s $@) -eq 2048 || (echo "ERROR: stage2 is not 2048 bytes"; rm -f $@; exit 1)

# ---------------------------------------------------------
# kernel
# ---------------------------------------------------------
$(BUILD)/entry.o: src/kernel/entry.asm | $(BUILD)
	$(ASM) -f elf32 -g -F dwarf $< -o $@

$(BUILD)/%.o: src/kernel/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

# link: entry.o first, then the C objects -> ELF with symbols (for gdb)
$(BUILD)/kernel.elf: $(ENTRY_OBJ) $(C_OBJS) src/kernel/linker.ld
	$(CC) $(LDFLAGS) $(ENTRY_OBJ) $(C_OBJS) -o $@ $(LIBS)

# strip the ELF down to raw bytes, padded to whole sectors
$(BUILD)/kernel.bin: $(BUILD)/kernel.elf
	$(OBJCOPY) -O binary $< $@
	truncate -s %512 $@

$(BUILD):
	mkdir -p $(BUILD)

# ---------------------------------------------------------
# running and debugging
# ---------------------------------------------------------
QEMU = qemu-system-i386 -drive format=raw,file=$(BUILD)/boot.bin -no-reboot -serial stdio

run: all
	$(QEMU)

# stops on a crash and prints why (CPU reset / exception info)
run-log: all
	$(QEMU) -d int,cpu_reset -no-shutdown

debug: all
	$(QEMU) -s -S -no-shutdown

gdb:
	gdb -x scripts/gdbinit

clean:
	rm -rf $(BUILD)

# header dependencies written by -MMD
-include $(C_OBJS:.o=.d)

.PHONY: all run run-log debug gdb clean
