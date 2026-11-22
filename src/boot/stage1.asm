[bits 16]
[org 0x7C00]

STAGE2_ADDR     equ 0x7E00      ; where stage 2 is loaded
STAGE2_LBA      equ 1           ; stage 2 starts right after the boot sector
STAGE2_SECTORS  equ 4           ; 4 * 512 = 2048 bytes

; ---------------------------------------------------------
; BPB header (1.44 MB FAT12 floppy)
; ---------------------------------------------------------
    jmp short start             ; EB 3C
    nop                         ; 90
times 59 db 0

; ---------------------------------------------------------
; code starts at offset 0x3E
; ---------------------------------------------------------
start:
    jmp 0x0000:.flush           ; force CS = 0 so it matches org 0x7C00
.flush:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    sti
    cld

    mov [boot_drive], dl

    mov si, message
    call print_string

    call disk_init              ; pick LBA or CHS, read drive geometry

    mov ax, STAGE2_LBA
    mov bx, STAGE2_ADDR         ; ES:BX = 0000:7E00
    mov cx, STAGE2_SECTORS
    call read_sectors           ; halts with an error message on failure

    mov si, info
    call print_string

    mov dl, [boot_drive]        ; hand the boot drive to stage 2
    jmp 0x0000:STAGE2_ADDR

; ---------------------------------------------------------
hang:
    cli
    hlt
    jmp hang

%include "disk.asm"
; ---------------------------------------------------------
; data
; ---------------------------------------------------------
boot_drive:         db 0

message:    db "Hello from stage 1", 0x0D, 0x0A, 0
info:       db "Stage 2 loaded", 0x0D, 0x0A, 0

times 510 - ($ - $$) db 0
dw 0xAA55
