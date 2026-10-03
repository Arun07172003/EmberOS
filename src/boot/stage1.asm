[bits 16]
[org 0x7C00]

start:
    cli
    xor ax, ax
    mov ds, ax              ; DS = 0
    mov es, ax              ; ES = 0
    mov ss, ax              ; SS = 0
    mov sp, 0x7C00          ; stack grows down from 0x7C00
    sti
    cld                     ; lodsb counts upward

    mov [boot_drive], dl    ; save BIOS boot drive immediately
    mov bx, 0x1234          ; test value: must survive every routine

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

times 510 - ($ - $$) db 0
dw 0xAA55
