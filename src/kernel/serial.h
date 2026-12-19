#ifndef SERIAL_H
#define SERIAL_H

#include <stddef.h>

#define PORT 0x3f8        // COM1

void serial_init(void);
int serial_putchar(char c);
int serial_print(const char *s);

#endif
