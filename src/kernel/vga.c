#include "vga.h"
#include "io.h"
#include <stddef.h>

/*
 * VGA text mode: the screen is 80 x 25 character cells, stored in
 * memory at 0xB8000. Each cell is 2 bytes:
 *   low byte  = ASCII character
 *   high byte = color (background << 4 | foreground)
 * Writing to this memory changes the screen immediately.
 */
#define VGA_WIDTH   80
#define VGA_HEIGHT  25

/* volatile: every write really happens (the compiler can't see that
   this memory is the screen, so it might otherwise drop the writes) */
static volatile uint16_t *const vga_buffer = (volatile uint16_t *)0xB8000;

static size_t  cursor_row;              /* where the next char goes */
static size_t  cursor_col;
static uint8_t current_color;

/* combine a character and a color into one 16-bit cell */
static inline uint16_t vga_entry(char c, uint8_t color)
{
    /* cast to unsigned char first so chars above 127 aren't negative */
    return (uint16_t)(unsigned char)c | ((uint16_t)color << 8);
}

/*
 * Move the blinking hardware cursor. It lives in the VGA controller,
 * reached through ports: 0x3D4 selects a register, 0x3D5 holds its
 * value. Registers 0x0F and 0x0E are the low and high bytes of the
 * cursor position (row * 80 + col).
 */
static void update_hw_cursor(void)
{
    uint16_t pos = (uint16_t)(cursor_row * VGA_WIDTH + cursor_col);

    outb(0x3D4, 0x0F);
    outb(0x3D5, (uint8_t)(pos & 0xFF));
    outb(0x3D4, 0x0E);
    outb(0x3D5, (uint8_t)(pos >> 8));
}

void vga_set_color(enum vga_color fg, enum vga_color bg)
{
    current_color = (uint8_t)(fg | (bg << 4));
}

void vga_clear(void)
{
    for (size_t i = 0; i < VGA_WIDTH * VGA_HEIGHT; i++)
        vga_buffer[i] = vga_entry(' ', current_color);

    cursor_row = 0;
    cursor_col = 0;
    update_hw_cursor();
}

void vga_init(void)
{
    vga_set_color(VGA_LIGHT_GRAY, VGA_BLACK);
    vga_clear();
}

/* move every line up by one and blank the bottom line */
static void scroll(void)
{
    for (size_t row = 1; row < VGA_HEIGHT; row++)
        for (size_t col = 0; col < VGA_WIDTH; col++)
            vga_buffer[(row - 1) * VGA_WIDTH + col] =
                vga_buffer[row * VGA_WIDTH + col];

    for (size_t col = 0; col < VGA_WIDTH; col++)
        vga_buffer[(VGA_HEIGHT - 1) * VGA_WIDTH + col] =
            vga_entry(' ', current_color);

    cursor_row = VGA_HEIGHT - 1;
}

static void newline(void)
{
    cursor_col = 0;
    cursor_row++;
    if (cursor_row == VGA_HEIGHT)
        scroll();
}

void vga_putchar(char c)
{
    switch (c) {
    case '\n':                      /* new line: down one, back to col 0 */
        newline();
        break;

    case '\r':                      /* carriage return: back to col 0 */
        cursor_col = 0;
        break;

    case '\t':                      /* tab: jump to next multiple of 4 */
        cursor_col = (cursor_col + 4) & ~(size_t)3;
        if (cursor_col >= VGA_WIDTH)
            newline();
        break;

    case '\b':                      /* backspace: step back one cell */
        if (cursor_col > 0)
            cursor_col--;
        break;

    default:                        /* normal character */
        vga_buffer[cursor_row * VGA_WIDTH + cursor_col] =
            vga_entry(c, current_color);
        cursor_col++;
        if (cursor_col == VGA_WIDTH)  /* wrap at the right edge */
            newline();
        break;
    }

    update_hw_cursor();
}

void vga_print(const char *s)
{
    while (*s)
        vga_putchar(*s++);
}

void vga_print_hex(uint32_t value)
{
    static const char digits[] = "0123456789ABCDEF";

    vga_print("0x");
    /* 8 hex digits, from the highest nibble (bits 28-31) down */
    for (int shift = 28; shift >= 0; shift -= 4)
        vga_putchar(digits[(value >> shift) & 0xF]);
}

void vga_print_dec(uint32_t value)
{
    char buf[10];                   /* 4294967295 has 10 digits */
    int  i = 0;

    if (value == 0) {
        vga_putchar('0');
        return;
    }

    /* digits come out last-first, so store them, then print backward */
    while (value > 0) {
        buf[i++] = (char)('0' + value % 10);
        value /= 10;
    }
    while (i > 0)
        vga_putchar(buf[--i]);
}
