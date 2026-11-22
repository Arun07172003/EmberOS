; ---------------------------------------------------------
; disk_init
; Checks for BIOS LBA extensions (INT 13h AH=41h) and reads the
; CHS geometry (INT 13h AH=08h) for the fallback path.
; preserves all registers
; ---------------------------------------------------------
disk_init:
    pusha

    ; --- LBA extensions present? ---
    mov ah, 0x41
    mov bx, 0x55AA
    mov dl, [boot_drive]
    int 0x13
    jc .geometry                ; CF set -> not supported
    cmp bx, 0xAA55
    jne .geometry               ; signature must come back swapped
    test cx, 1                  ; bit 0: AH=42h packet reads supported
    jz .geometry
    mov byte [use_lba], 1

.geometry:
    ; --- CHS geometry (only used when LBA isn't available) ---
    push es                     ; AH=08h changes ES:DI on floppies
    xor di, di
    mov ah, 0x08
    mov dl, [boot_drive]
    int 0x13
    pop es
    jc .done                    ; keep the 1.44 MB floppy defaults

    and cx, 0x003F              ; CL bits 0-5 = sectors per track
    jz .done
    mov [sectors_per_track], cx

    mov dl, dh                  ; DH = highest head number (0-based)
    xor dh, dh
    inc dx                      ; number of heads = DH + 1
    mov [heads], dx
.done:
    popa
    ret

; ---------------------------------------------------------
; read_sectors
; in:  AX = starting LBA
;      ES:BX = destination
;      CX = number of sectors
; Reads one sector at a time. ES is advanced by 0x20 (512 bytes)
; after each sector, so large loads never overflow BX.
; preserves all registers; halts with an error on failure
; ---------------------------------------------------------
read_sectors:
    pusha
    push es
.next:
    call read_one
    inc ax                      ; next LBA
    mov dx, es
    add dx, 0x20                ; next 512-byte block
    mov es, dx
    loop .next
    pop es
    popa
    ret

; ---------------------------------------------------------
; read_one
; in:  AX = LBA, ES:BX = destination
; Tries 3 times, resetting the drive between attempts.
; preserves all registers; jumps to disk_error on failure
; ---------------------------------------------------------
read_one:
    pusha
    mov di, 3                   ; attempts left

.attempt:
    push ax                     ; keep the LBA safe across the INT 13h call
    cmp byte [use_lba], 0
    je .chs

    ; --- LBA read: INT 13h AH=42h with a disk address packet ---
    mov word [dap_count], 1     ; some BIOSes overwrite this on error
    mov [dap_offset], bx
    mov [dap_segment], es
    mov [dap_lba], ax
    mov si, dap                 ; DS:SI -> packet (DS = 0)
    mov ah, 0x42
    mov dl, [boot_drive]
    int 0x13
    jmp .check

.chs:
    ; --- CHS read: convert LBA ---
    ;   sector   = (LBA % spt) + 1
    ;   head     = (LBA / spt) % heads
    ;   cylinder = (LBA / spt) / heads
    xor dx, dx
    div word [sectors_per_track] ; AX = LBA / spt, DX = LBA % spt
    mov cl, dl
    inc cl                      ; sectors are numbered from 1
    xor dx, dx
    div word [heads]            ; AX = cylinder, DX = head
    mov dh, dl                  ; DH = head
    mov ch, al                  ; CH = cylinder bits 0-7
    shl ah, 6
    or cl, ah                   ; CL bits 6-7 = cylinder bits 8-9
    mov dl, [boot_drive]
    mov ax, 0x0201              ; AH=02h read, AL=1 sector
    int 0x13

.check:
    mov [disk_status], ah       ; MOV and POP don't change CF
    pop ax                      ; restore the LBA
    jnc .ok

    ; --- failed: reset the drive and try again ---
    push ax
    xor ah, ah                  ; AH=00h reset disk system
    mov dl, [boot_drive]
    int 0x13
    pop ax
    dec di
    jnz .attempt
    jmp disk_error

.ok:
    popa
    ret

; ---------------------------------------------------------
; disk_error: prints the message and the BIOS status code, then halts
; ---------------------------------------------------------
disk_error:
    mov si, error_msg
    call print_string
    mov al, [disk_status]
    call print_hex_byte
    jmp hang

; ---------------------------------------------------------
; print_string: SI = pointer to null-terminated string
; preserves all registers
; ---------------------------------------------------------
print_string:
    pusha
.loop:
    lodsb
    cmp al, 0
    je .done
    mov ah, 0x0E
    xor bh, bh                  ; BH = video page 0
    int 0x10
    jmp .loop
.done:
    popa
    ret

; ---------------------------------------------------------
; print_hex_byte: AL = byte, prints two hex digits
; preserves all registers
; ---------------------------------------------------------
print_hex_byte:
    pusha
    mov ah, al
    shr al, 4
    call print_hex
    mov al, ah
    call print_hex
    popa
    ret

; print_hex: AL = 0..15 (high nibble ignored), prints one digit
print_hex:
    pusha
    and al, 0x0F
    cmp al, 10
    jb .number
    add al, 'A' - 10
    jmp .print
.number:
    add al, '0'
.print:
    mov ah, 0x0E
    xor bh, bh                  ; BH = video page 0
    int 0x10
    popa
    ret

; ---------------------------------------------------------
; data
; ---------------------------------------------------------

use_lba:            db 0
disk_status:        db 0
sectors_per_track:  dw 18       ; 1.44 MB floppy defaults
heads:              dw 2

; disk address packet for INT 13h AH=42h
dap:
                    db 0x10     ; packet size
                    db 0        ; reserved
dap_count:          dw 1        ; sectors to read
dap_offset:         dw 0        ; destination offset
dap_segment:        dw 0        ; destination segment
dap_lba:            dd 0        ; LBA low 32 bits
                    dd 0        ; LBA high 32 bits

error_msg:  db "Disk error 0x", 0
