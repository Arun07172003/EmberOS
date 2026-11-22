[bits 16]
[org 0x7E00]

CODE_SEG equ gdt_code - gdt_start
DATA_SEG equ gdt_data - gdt_start

STAGE3_SEG      equ 0x1000      ; segment: 0x1000 * 16 = 0x10000
STAGE3_OFF      equ 0x0000      ; offset within that segment
STAGE3_LBA      equ 5           ; stage 3 starts right after the stage 2
STAGE3_SECTORS  equ 1           ; 1 * 512 = 512 bytes
; ---------------------------------------------------------
; entry: stage 1 jumps here with DL = boot drive
; ---------------------------------------------------------
stage2:
    ; don't trust what stage 1 left behind; set everything ourselves
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00              ; same stack area as stage 1
    sti
    cld

    mov [boot_drive], dl        ; needed later to load the kernel

    mov si, logo
    call print_string           ; BIOS printing, must be before protected mode

    call enable_a20             ; halts with a message if it fails

    ; (kernel loading goes here, while BIOS disk calls still work)
    
    call disk_init              ; pick LBA or CHS, read drive geometry

    mov ax, STAGE3_SEG
    mov es, ax                  ; can't move a number straight into ES
    mov bx, STAGE3_OFF          ; ES:BX = 1000:0000 = physical 0x10000
    mov ax, STAGE3_LBA
    mov cx, STAGE3_SECTORS

    call read_sectors           ; halts with an error message on failure
    or ax, ax
    mov es, ax                  ; put ES back to 0

    ; --- print it ---
    mov ax, STAGE3_SEG
    mov ds, ax
    mov si, STAGE3_OFF          ; DS:SI = 1000:0000
    call print_string

    xor ax, ax
    mov ds, ax                  ; DS back to 0
    mov es, ax                  ; ES back to 0

    ; --- switch to protected mode ---
    cli                         ; no interrupts until the kernel has an IDT
    mov al, 0xFF
    out 0xA1, al                ; mask every IRQ on the slave PIC
    out 0x21, al                ; mask every IRQ on the master PIC

    lgdt [gdt_descriptor]
    mov eax, cr0
    or eax, 1                   ; set PE (protection enable)
    mov cr0, eax
    jmp CODE_SEG:pmode          ; far jump loads CS and flushes the pipeline

%include "disk.asm"

; ---------------------------------------------------------
; enable_a20
; Tries three methods, from safest to most hardware-specific,
; and re-tests after each one. Halts if all fail.
; preserves all registers
; ---------------------------------------------------------
enable_a20:
    pusha

    call test_a20               ; already on? (QEMU and most BIOSes do this)
    test ax, ax
    jnz .done

    ; --- method 1: ask the BIOS ---
    mov ax, 0x2401
    int 0x15
    call a20_wait
    jnz .done

    ; --- method 2: keyboard controller ---
    call a20_kbc
    call a20_wait
    jnz .done

    ; --- method 3: fast A20 (port 0x92) ---
    in al, 0x92
    test al, 2
    jnz .after_92               ; bit already set: writing again won't help
    or al, 2                    ; bit 1 = A20 on
    and al, 0xFE                ; bit 0 = fast reset; never write 1 here
    out 0x92, al
.after_92:
    call a20_wait
    jnz .done

    mov si, a20_fail_msg
    call print_string
.fail:
    cli
    hlt
    jmp .fail

.done:
    popa
    ret

; ---------------------------------------------------------
; a20_wait: re-tests A20 many times, because some chipsets
; take a moment to switch it on
; out: ZF = 0 if A20 is on, ZF = 1 if still off
; changes AX, CX
; ---------------------------------------------------------
a20_wait:
    mov cx, 0x1000
.again:
    call test_a20
    test ax, ax                 ; ZF = 0 if AX = 1 (on)
    jnz .out
    loop .again                 ; LOOP doesn't change flags, so ZF = 1 on exit
.out:
    ret

; ---------------------------------------------------------
; a20_kbc: enables A20 through the 8042 keyboard controller
; (port 0x64 = command/status, port 0x60 = data)
; changes AX, CX
; ---------------------------------------------------------
a20_kbc:
    cli                         ; keep the keyboard IRQ out of the way

    call kbc_wait_write
    mov al, 0xAD                ; disable the keyboard
    out 0x64, al

    call kbc_wait_write
    mov al, 0xD0                ; "read output port"
    out 0x64, al
    call kbc_wait_read
    in al, 0x60                 ; AL = current output port value
    push ax

    call kbc_wait_write
    mov al, 0xD1                ; "write output port"
    out 0x64, al
    call kbc_wait_write
    pop ax
    or al, 2                    ; bit 1 = A20 gate
    out 0x60, al

    call kbc_wait_write
    mov al, 0xAE                ; re-enable the keyboard
    out 0x64, al
    call kbc_wait_write

    sti
    ret

; kbc_wait_write: wait until the controller can accept a byte
; (status bit 1 = 0). Gives up after 65535 tries, so a machine
; without a keyboard controller can't hang here forever.
kbc_wait_write:
    push cx
    mov cx, 0xFFFF
.poll:
    in al, 0x64
    test al, 2
    loopnz .poll                ; repeat while busy and CX != 0
    pop cx
    ret

; kbc_wait_read: wait until the controller has a byte for us
; (status bit 0 = 1), with the same timeout
kbc_wait_read:
    push cx
    mov cx, 0xFFFF
.poll:
    in al, 0x64
    test al, 1
    loopz .poll                 ; repeat while empty and CX != 0
    pop cx
    ret

; ---------------------------------------------------------
; test_a20
; returns: AX = 1 if A20 is ON, AX = 0 if OFF
; preserves all other registers
; ---------------------------------------------------------
test_a20:
    pushf
    push ds
    push es
    push si
    push di

    xor ax, ax
    mov ds, ax                  ; DS = 0x0000
    mov si, 0x0500              ; DS:SI = 0000:0500 = physical 0x000500

    mov ax, 0xFFFF
    mov es, ax                  ; ES = 0xFFFF
    mov di, 0x0510              ; ES:DI = FFFF:0510 = physical 0x100500

    ; save the original bytes so we leave memory untouched
    mov al, [ds:si]
    push ax
    mov al, [es:di]
    push ax

    mov byte [ds:si], 0x00      ; write 0x00 at low address
    mov byte [es:di], 0xFF      ; write 0xFF at high address

    cmp byte [ds:si], 0xFF      ; did the low byte change?
    ; NOTE: nothing between this CMP and the JE below may change
    ; the flags. MOV and POP don't, so this is safe.

    ; restore the originals (pop in reverse order)
    pop ax
    mov [es:di], al
    pop ax
    mov [ds:si], al

    mov ax, 0                   ; assume OFF (wrapped); MOV keeps flags
    je .done                    ; equal to 0xFF -> wrapped -> A20 off
    mov ax, 1                   ; different -> A20 on
.done:
    pop di
    pop si
    pop es
    pop ds
    popf
    ret

; ---------------------------------------------------------
; data
; ---------------------------------------------------------
boot_drive:   db 0
a20_fail_msg: db "ERROR: could not enable A20", 0x0D, 0x0A, 0
logo:
    db 0x0D, 0x0A, 0x0A
    db " ______             ______   ______  ____        _____   _____", 0x0D, 0x0A
    db "|       |\      /| |      | |       |    |      |     | |", 0x0D, 0x0A
    db "|______ | \    / | |______| |______ |____|      |     | |_____", 0x0D, 0x0A
    db "|       |  \  /  | |      | |       |   \       |     |       |", 0x0D, 0x0A
    db "|______ |   \/   | |______| |______ |    \      |_____|  _____|", 0x0D, 0x0A, 0

; ---------------------------------------------------------
; GDT: null, 4 GB code, 4 GB data (flat model)
; ---------------------------------------------------------
align 8                         ; the CPU reads an aligned GDT faster
gdt_start:

gdt_null:
    dd 0x0
    dd 0x0

gdt_code:
    dw 0xFFFF                   ; limit bits 0-15
    dw 0x0                      ; base bits 0-15
    db 0x0                      ; base bits 16-23
    db 10011010b                ; present, ring 0, code, readable
    db 11001111b                ; 4 KB granularity, 32-bit, limit bits 16-19
    db 0x0                      ; base bits 24-31

gdt_data:
    dw 0xFFFF
    dw 0x0
    db 0x0
    db 10010010b                ; present, ring 0, data, writable
    db 11001111b
    db 0x0

gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1  ; size of the GDT minus 1
    dd gdt_start                ; linear address of the GDT

; ---------------------------------------------------------
[bits 32]
pmode:
    mov ax, DATA_SEG
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov esp, 0x90000

    VIDEO_MEM equ 0xB8000
    ROW       equ 19
    COL       equ 0

    mov dword [VIDEO_MEM + (ROW * 80 + COL) * 2], 0x0F4B0F4F    ; "OK"

hang:
    hlt
    jmp hang

times 2048 - ($ - $$) db 0
