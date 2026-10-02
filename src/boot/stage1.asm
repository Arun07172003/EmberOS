[bits 16]
[org 0x7C00]

start:
    cli

    xor cx, cx
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    sti

    mov [boot_drive], dl
    mov bx, 0x1234
    cld
    mov si, message
    call print_string
    call print_newline
    mov si, message
    call print_string
    call print_newline
    call print_hex
    jmp hang

print_string:
    pusha
print:
    lodsb
    cmp al, 0
    je done
    
    mov ah, 0x0E
    int 0x10
    jmp print

done:
    mov bx, 0x1707
    popa
    ret

print_newline:
    mov al, 0x0A
    mov ah, 0x0E
    int 0x10

    mov al, 0x0D
    mov ah, 0x0E
    int 0x10
    ret

print_hex:
    call print_prefix
    mov al, cl
    cmp al, 10
    jl .number
    add al, 55
    jmp .print
.number:
    add al, '0'
.print:
    mov ah, 0x0E
    int 0x10
    call print_newline
    inc cx
    cmp cx, 0x10
    jne print_hex
    ret

hang:
    cli
    hlt
    jmp hang

print_prefix:
    mov al, '0'
    mov ah, 0x0E
    int 0x10

    mov al, 'x'
    mov ah, 0x0E
    int 0x10


    mov al, '0'
    mov ah, 0x0E
    int 0x10
    ret

message db "Hello from bootloader", 0

boot_drive db 0

times 510-($-$$) db 0
dw 0xAA55
