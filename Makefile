ASM		= nasm
BUILD	= build

all: $(BUILD)/boot.bin

$(BUILD)/boot.bin: src/boot/stage1.asm | $(BUILD)
	$(ASM) -f bin $< -o $@ -l $(BUILD)/boot.lst
	@test $$(stat -c%s $@) -eq 512 || (echo "ERROR: not 512 bytes"; exit 1)
	dd if=./data >> $@
	dd if=/dev/zero bs=512 count=1 >> $@

$(BUILD):
	mkdir -p $(BUILD)

run: all
	qemu-system-x86_64 -drive format=raw,file=$(BUILD)/boot.bin

debug: all
	qemu-system-x86_64 -drive format=raw,file=$(BUILD)/boot.bin -s -S -no-reboot -no-shutdown

gdb:
	gdb -x scripts/gdbinit

clean:
	rm -rf $(BUILD)

.PHONY: all run debug gdb clean
