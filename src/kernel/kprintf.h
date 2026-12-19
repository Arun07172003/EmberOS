#ifndef KPRINTF_H
#define KPRINTF_H

#include <stddef.h>
#define HEX 16
int print_char(const char c);
int print_str(const char *s);
int print_decimal(int n);
int print_unsigned(unsigned int num, int base, int is_lower);
int kprintf(const char *format, ...);
#endif
