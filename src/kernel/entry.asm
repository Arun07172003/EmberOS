; ---------------------------------------------------------
; entry.asm - the first kernel code that runs
;
; Stage 2 jumps to 0x10000 in 32-bit protected mode. The linker
; script puts .text.entry first, so _start is always at exactly
; 0x10000, no matter how the C code grows.
;
; Job: zero .bss, set up the kernel's own stack, call kernel_main.
; ---------------------------------------------------------
[bits 32]

global _start                   ; visible to the linker (ENTRY(_start))
extern kernel_main              ; defined in kernel.c
extern __bss_start              ; defined in linker.ld
extern __bss_end

section .text.entry progbits alloc exec nowrite align=16
_start:
    cld                         ; string instructions count upward

    ; --- zero .bss: C expects uninitialised globals to start at 0 ---
    ; .bss isn't stored in kernel.bin, so its memory holds whatever
    ; was there before. rep stosb writes AL to [EDI], ECX times.
    ; No stack is used here, so it's fine that our stack lives in .bss.
    mov edi, __bss_start
    mov ecx, __bss_end
    sub ecx, edi                ; ECX = size of .bss in bytes
    xor eax, eax                ; AL = 0, the byte to write
    rep stosb

    ; --- switch to the kernel's own stack ---
    mov esp, stack_top          ; the stack grows down from the top
    xor ebp, ebp                ; EBP = 0 marks the end of the call chain
                                ; (debuggers stop walking the stack here)

    call kernel_main

    ; --- kernel_main should never return; if it does, stop here ---
.hang:
    cli
    hlt
    jmp .hang

; ---------------------------------------------------------
; the kernel stack: 16 KB, reserved in .bss (takes no space in
; kernel.bin, and gets zeroed above along with the rest of .bss)
; ---------------------------------------------------------
section .bss
align 16
stack_bottom:
    resb 16384
stack_top:

; tells the linker this code doesn't need an executable stack
; (silences a linker warning; the section itself is discarded)
section .note.GNU-stack noalloc noexec nowrite progbits
