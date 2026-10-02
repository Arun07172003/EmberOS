[bits 16]
[org 0x7C00]

start:
    cli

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

hang:
    cli
    hlt
    jmp hang

message db "Hello from bootloader", 0

boot_drive db 0

times 510-($-$$) db 0
dw 0xAA55
