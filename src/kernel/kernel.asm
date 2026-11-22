#include <stdint.h>
#include <stddef.h>

#define VGA_WIDTH  80
#define VGA_HEIGHT 25
#define VGA_MEMORY ((volatile uint16_t *)0xB8000)

/* Default color: White (0x0F) on Black (0x00) -> 0x0F */
static const uint8_t default_color = 0x0F;

static size_t cursor_row = 0;
static size_t cursor_col = 0;

/* Step 2: Build a 16-bit VGA character cell (low byte = char, high byte = color) */
static inline uint16_t vga_entry(unsigned char c, uint8_t color) {
    return (uint16_t)c | ((uint16_t)color << 8);
}

/* Step 7: Fill all 80x25 cells with spaces and reset cursor to (0, 0) */
void clear_screen(void) {
    uint16_t blank = vga_entry(' ', default_color);

    for (size_t i = 0; i < VGA_WIDTH * VGA_HEIGHT; i++) {
        VGA_MEMORY[i] = blank;
    }

    cursor_row = 0;
    cursor_col = 0;
}

/* Step 4 & 5: Write a single character and advance/wrap the cursor */
void putchar(char c) {
    if (c == '\n') {
        cursor_col = 0;
        cursor_row++;
    } else {
        /* Step 3: Index is row * 80 + col (pointer arithmetic handles 2-byte stride) */
        size_t index = cursor_row * VGA_WIDTH + cursor_col;
        VGA_MEMORY[index] = vga_entry((unsigned char)c, default_color);

        cursor_col++;
        if (cursor_col >= VGA_WIDTH) {
            cursor_col = 0;
            cursor_row++;
        }
    }

    /* Simple wrap-around if output reaches the bottom of the 25-row screen */
    if (cursor_row >= VGA_HEIGHT) {
        cursor_row = 0;
    }
}

/* Step 6: Print a null-terminated string */
void print(const char *s) {
    for (size_t i = 0; s[i] != '\0'; i++) {
        putchar(s[i]);
    }
}

void kernel_main(void) {
    clear_screen();
    print("Welcome to EmberOS!\n");
    print("VGA text driver initialized in 32-bit protected mode.\n");
}
