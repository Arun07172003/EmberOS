ASM		= nasm
BUILD	= build

all: $(BUILD)/boot.bin

$(BUILD)/boot.bin: src/boot/stage1.asm src/boot/stage2.asm src/boot/disk.asm $(BUILD)/data.bin | $(BUILD)
	$(ASM) -f bin -I src/boot $< -o $(BUILD)/stage1.bin -l $(BUILD)/boot1.lst
	$(ASM) -f bin -I src/boot $(word 2,$^) -o $(BUILD)/stage2.bin -l $(BUILD)/boot2.lst
	@test $$(stat -c%s $(BUILD)/stage1.bin) -eq 512 || (echo "ERROR: stage1 not 512 bytes"; exit 1)
	@test $$(stat -c%s $(BUILD)/stage2.bin) -eq 2048 || (echo "ERROR: stage2 not 2048 bytes"; exit 1)
	cat $(BUILD)/stage1.bin $(BUILD)/stage2.bin $(BUILD)/data.bin > $@

$(BUILD)/data.bin: data | $(BUILD)
	sed 's/$$/\r/' data > $@
	truncate -s 512 $@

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
