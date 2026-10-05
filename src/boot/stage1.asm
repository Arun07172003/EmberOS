[bits 16]
[org 0x00]

; ---------------------------------------------------------
; BPB header (1.44 MB FAT12 floppy)
; ---------------------------------------------------------
    jmp short start         ; EB 3C (jumps over the BPB to offset 0x3E)
    nop                     ; 90

bpb_oem:                db "MSWIN4.1"     ; 0x03, 8 bytes
bpb_bytes_per_sector:   dw 512            ; 0x0B
bpb_sectors_per_clust:  db 1              ; 0x0D
bpb_reserved_sectors:   dw 1              ; 0x0E
bpb_fat_count:          db 2              ; 0x10
bpb_root_entries:       dw 224            ; 0x11
bpb_total_sectors:      dw 2880           ; 0x13
bpb_media:              db 0xF0           ; 0x15
bpb_sectors_per_fat:    dw 9              ; 0x16
bpb_sectors_per_track:  dw 18             ; 0x18
bpb_heads:              dw 2              ; 0x1A
bpb_hidden_sectors:     dd 0              ; 0x1C
bpb_large_sectors:      dd 0              ; 0x20

; Extended BPB (FAT12/16)
ebpb_drive_number:      db 0x00           ; 0x24
ebpb_reserved:          db 0              ; 0x25
ebpb_signature:         db 0x29           ; 0x26
ebpb_volume_id:         dd 0x12345678     ; 0x27
ebpb_volume_label:      db "MYOS       "  ; 0x2B, 11 bytes
ebpb_fs_type:           db "FAT12   "     ; 0x36, 8 bytes

; ---------------------------------------------------------
; code starts at offset 0x3E
; ---------------------------------------------------------
start:
    jmp 0x7C0:step1

interrupt_zero:
    pusha
    mov si, panic_msg
.loop:
    lodsb
    cmp al, 0
    je .done
    mov ah, 0x0E
    int 0x10
    jmp .loop
.done:
    popa
    jmp hang
    

 step1:
    cli
    mov ax, 0x7C0
    mov ds, ax              ; DS = 0x7C0
    mov es, ax              ; ES = 0x7C0
    mov ax, 0x00
    mov ss, ax              ; SS = 0
    mov sp, 0x7C00          ; stack grows down from 0x7C00
    sti
    cld                     ; lodsb counts upward

    mov [boot_drive], dl    ; save BIOS boot drive immediately

    mov word[ss:0x00], interrupt_zero
    mov word[ss:0x02], 0x7C0

    mov si, message
    call print_string
    call print_newline

    mov si, message
    call print_string
    call print_newline

    call print_num          ; prints 0x0 .. 0xF, one per line

    mov si, msg_drive
    call print_string
    call print_prefix       ; "0x"
    mov al, [boot_drive]    ; brackets = the VALUE, not the address
    call print_hex_byte     ; prints two digits, e.g. "80"
    call print_newline
    mov dx, 0xABCF
    call print_prefix
    call print_hex_2_bytes
    call print_newline
    mov ax, 0x00
    div ax
    jmp hang                ; never fall into the routines below

; ---------------------------------------------------------
hang:
    cli
    hlt
    jmp hang

; ---------------------------------------------------------
; print_string: SI = pointer to null-terminated string
; preserves all registers
print_string:
    pusha
.loop:
    lodsb
    cmp al, 0
    je .done
    mov ah, 0x0E
    int 0x10
    jmp .loop
.done:
    popa
    ret

; ---------------------------------------------------------
; print_newline: CR then LF. Preserves all registers
print_newline:
    pusha
    mov ah, 0x0E
    mov al, 0x0D
    int 0x10
    mov al, 0x0A
    int 0x10
    popa
    ret

; ---------------------------------------------------------
; print_prefix: prints "0x". Preserves all registers
print_prefix:
    pusha
    mov ah, 0x0E
    mov al, '0'
    int 0x10
    mov al, 'x'
    int 0x10
    popa
    ret

; ---------------------------------------------------------
; print_hex: AL = value 0..15, prints one hex digit
; preserves all registers
print_hex:
    pusha
    and al, 0x0F            ; safety: keep only the low nibble
    cmp al, 10
    jl .number
    add al, 'A' - 10        ; 10..15 -> 'A'..'F'
    jmp .print
.number:
    add al, '0'             ; 0..9 -> '0'..'9'
.print:
    mov ah, 0x0E
    int 0x10
    popa
    ret

; ---------------------------------------------------------
; print_hex_byte: AL = byte, prints two hex digits
; preserves all registers
print_hex_byte:
    pusha
    mov ah, al              ; keep a copy of the byte
    shr al, 4               ; high nibble
    call print_hex
    mov al, ah
    and al, 0x0F            ; low nibble
    call print_hex
    popa
    ret

;----------------------------------------------------------
;print_hex_2_bytes: DX = 2 bytes, prints 4 hex digits
;preservves all registers
print_hex_2_bytes:
    pusha
    mov ax, dx
    shr ax, 8
    call print_hex_byte
    mov ax, dx
    and ax, 0x00FF
    call print_hex_byte
    popa
    ret

; ---------------------------------------------------------
; print_num: prints 0x0 .. 0xF, one per line
; preserves all registers
print_num:
    pusha
    xor cx, cx              ; counter starts at 0
.next:
    call print_prefix
    mov al, cl
    call print_hex
    call print_newline
    inc cx
    cmp cx, 0x10
    jne .next
    popa
    ret

; ---------------------------------------------------------
; data
message:    db "Hello from bootloader", 0
msg_drive:  db "Boot drive: ", 0
boot_drive: db 0
panic_msg:  db "PANIC.................", 0x0D, 0x0A, 0
times 510 - ($ - $$) db 0
dw 0xAA55
