#include <stdint.h>
#include "vga.h"
#include "kprintf.h"
/* symbols from entry.asm and linker.ld; we only use their addresses */
extern char _start[];
extern char __bss_start[];
extern char __bss_end[];

/* uninitialised global: lives in .bss, so entry.asm zeroes it */
static uint32_t bss_test;

void kernel_main(void)
{
    vga_init();

    vga_set_color(VGA_LIGHT_GREEN, VGA_BLACK);
    vga_print("EmberOS kernel\n");

    vga_set_color(VGA_WHITE, VGA_BLACK);
    vga_print("Hello from C!\n\n");

    vga_set_color(VGA_LIGHT_GRAY, VGA_BLACK);
    vga_print("_start      at ");
    vga_print_hex((uint32_t)_start);
    vga_print("\n.bss        from ");
    vga_print_hex((uint32_t)__bss_start);
    vga_print(" to ");
    vga_print_hex((uint32_t)__bss_end);
    vga_print("\n.bss test   = ");
    vga_print_dec(bss_test);        /* must print 0 */
    vga_print("\n");
    int ret = kprintf("Hello %c%c%c%c%s from EmberOS %d != %i != %d\n", 'A', 'r', 'u', 'n', "achalam", 2147483647, -1, -9089);
    kprintf("ret = %d\n", ret);
    int r1 = kprintf("Zero: u=%u x=%x X=%X\n", 0, 0, 0);
    int r2 = kprintf("Hex: %x | %X | 0x%X\n", 255, 255, 0xDEADBEEF);
    int r3 = kprintf("Max u32: %u (0x%x)\n", 4294967295U, 4294967295U);
    int r4 = kprintf("Bit31: %u = 0x%X\n", 2147483648U, 2147483648U);
    int r5 = kprintf("Mix: %u %x %X %s %c\n", 42, 0xabc, 0xABC, "ok", '!');
    kprintf("Counts: %d %d %d %d %d\n", r1, r2, r3, r4, r5);
    int s1 = kprintf("Min i32: %d | %i\n", INT32_MIN, -2147483647);
    int s2 = kprintf("Max i32: %d | %i\n", INT32_MAX, 2147483647);
    int s3 = kprintf("Zero/Neg1: %d | %i | %d\n", 0, -0, -1);
    int s4 = kprintf("Tens: %d %i %d %i\n", -9, -10, -99, -100);
    int s5 = kprintf("Bits: %d | %i | %u | 0x%x\n", -1, -1, -1U, -1U);
    int t1 = kprintf("Pad: 0x%08x | 0x%08X\n", 0, 0x1A);
    int t2 = kprintf("Full: %04x | %03u\n", 0xDEADBEEF, 65535);
    int t3 = kprintf("Sign: %04d | %04d | %05i\n", 7, -7, -42);
    int t4 = kprintf("Edge: %008x | %x | %0d | %010u\n", 0xAB, 0xAB, 9, 123);
    int t5 = kprintf("Dangle: %08");
    kprintf("\n");
    int t6 = kprintf("INT=0x%02X ERR=0x%08x EIP=0x%08x\n", 14, 2, 0x001004A2);
    kprintf("Pad counts: %d %d %d %d %d %d\n", t1, t2, t3, t4, t5, t6);
    kprintf("Signed counts: %d %d %d %d %d\n", s1, s2, s3, s4, s5);
    kprintf("OS: %s | Mode: %c-bit\n", "EmberOS", '3');
    kprintf("Boot progress: 100%%\n");
    kprintf("Null test: %s\n", (const char *)0);
    kprintf("Unknown: %q | Trailing: %");
    /* the kernel has nothing else to do yet: sleep forever */
    for (;;)
        __asm__ volatile ("hlt");
}
