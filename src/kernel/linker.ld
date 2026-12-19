/* linker.ld - lays out the kernel in memory
 *
 * Stage 2 loads kernel.bin to physical 0x10000 and jumps there,
 * so everything is linked to start at 0x10000.
 */
ENTRY(_start)
OUTPUT_FORMAT(elf32-i386)       /* ELF so gdb gets symbols; the Makefile
                                   turns it into a flat kernel.bin */

SECTIONS
{
    . = 0x10000;

    .text :
    {
        *(.text.entry)          /* _start first, at exactly 0x10000 */
        *(.text*)               /* then all other code */
    }

    .rodata :
    {
        *(.rodata*)             /* constants and string literals */
    }

    .data :
    {
        *(.data*)               /* globals with an initial value */
    }

    .bss :
    {
        __bss_start = .;
        *(COMMON)
        *(.bss*)                /* globals without an initial value */
        __bss_end = .;
    }

    /DISCARD/ :
    {
        *(.comment)
        *(.eh_frame)
        *(.note*)
    }
}
