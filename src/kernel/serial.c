#include <stdint.h>
#include "io.h"
#include "serial.h"

void serial_init(void)
{
    outb(PORT + 1, 0x00);    // Disable all interrupts
    outb(PORT + 3, 0x80);    // Enable DLAB (set baud rate divisor)
    outb(PORT + 0, 0x03);    // Set divisor to 3 (lo byte) 38400 baud
    outb(PORT + 1, 0x00);    //                  (hi byte)
    outb(PORT + 3, 0x03);    // 8 bits, no parity, one stop bit
    outb(PORT + 2, 0xC7);    // Enable FIFO, clear them, with 14-byte threshold
    outb(PORT + 4, 0x0F);
}

int serial_putchar(char c)
{
    // Wait until Transmit Holding Register Empty (bit 5 of COM1 + 5) is set
    do {
        // spin
    } while ((inb(0x3F8 + 5) & 0x20) == 0);
    if(c == '\n')
        outb(PORT, '\r');

    outb(PORT, c);
    return 1;
}

int serial_print(const char *s)
{
    int count = 0;
    while(*s)
        count += serial_putchar(*s++);
    return count;
}
