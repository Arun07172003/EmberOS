ENTRY(_start)
OUTPUT_FORMAT(binary)

SECTIONS
{
    . = 1M;

    .text : 
    {
        *(.text.entry)          /* _start first, so it's at exactly 0x10000 */
        *(.text*)
    }

    .rodata : 
    { 
        *(.rodata*)
    }

    .data : 
    { 
        *(.data*)
    }

    .bss : 
    {
        __bss_start = .;
        *(COMMON)
        *(.bss*)
        __bss_end = .;
    }

    /DISCARD/ : 
    {
        *(.comment)
        *(.eh_frame)
        *(.note*)
    }
}
