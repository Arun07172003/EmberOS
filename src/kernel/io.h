#ifndef IO_H
#define IO_H

#include <stdint.h>

/*
 * Port I/O. Some hardware (like the VGA cursor registers) isn't in
 * memory; it's reached through a separate "port" address space with
 * the IN and OUT instructions. C has no way to express those, so we
 * use inline assembly.
 */

/* write one byte to an I/O port */
static inline void outb(uint16_t port, uint8_t value)
{
    __asm__ volatile ("outb %0, %1" : : "a"(value), "Nd"(port));
}

/* read one byte from an I/O port */
static inline uint8_t inb(uint16_t port)
{
    uint8_t value;
    __asm__ volatile ("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

#endif
