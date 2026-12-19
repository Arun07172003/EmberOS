#include <stdarg.h>
#include <stddef.h>
#include <stdint.h>
#include "vga.h"
#include "serial.h"
#include "kprintf.h"

int width;
int is_zero_pad;

int print_char(char c)
{
    vga_putchar(c);
    serial_putchar(c);
    return 1;
}

int print_str(const char *s)
{
    if (!s) {
        s = "(null)";
    }
    vga_print(s);
    int count = serial_print(s);
    return count;
}

int print_decimal(int n)
{
    int count = 0;
    uint32_t num = 0;
    if (n < 0) {
        count += print_char('-');
        num = -(uint32_t)n;
        if(is_zero_pad)
            width--;
    }
    else {
        num = n;
    }
    count = print_unsigned(num, 10, 0);    
    return count;
}
static char *uppercase_digits = "0123456789ABCDEF";
static char *lowercase_digits = "0123456789abcdef";
int print_unsigned(unsigned int num, int base, int is_lower)
{
    int count = 0, index = 0;
    char *digits = (is_lower && base == HEX) ? lowercase_digits : uppercase_digits;
    char buffer[15];
    do {
        buffer[index] = num % base;
        num /= base;
        index++;
    }while(num > 0);
    width = width - index;
    if (is_zero_pad && width >= 0) {
        for (int i = 0; i < width; i++) {
            count += print_char('0');
        }
    }
    for (int i = index - 1; i >= 0; i--) {
        count += print_char(digits[(int)buffer[i]]);
    }
    return count;
}

int kprintf(const char *format, ...)
{
    if (!format) {
        return -1;
    }
    int count = 0;
    va_list args;
    va_start(args, format);

    for (size_t i = 0; format[i] != '\0'; i++) {
        if (format[i] != '%') {
            count += print_char(format[i]);
            continue;
        }

        if (format[i + 1] == '\0') {
            count += print_char('%');
            break;
        }

        i++;
        width = 0;
        if (format[i] == '0') {
            i++;
            while(format[i] >= '0' && format[i] <= '9') {
                is_zero_pad = 1;
                width = width * 10 + format[i] - '0';
                i++;
            }
            if (format[i] == '\0')
                break;
        } else {
            width = 0;
            is_zero_pad = 0;
        }
        switch (format[i]) {
            case 'c': {
                char c = (char)va_arg(args, int);
                count += print_char(c);
                break;
            }
            case 's': {
                const char *s = va_arg(args, const char *);
                count += print_str(s);
                break;
            }
            case 'd':
            case 'i': {
                int n = va_arg(args, int);
                count += print_decimal(n);
                break;
            }
            case 'u': {
                unsigned int n = va_arg(args, unsigned int);
                count += print_unsigned(n, 10, 0);
                break;
            }
            case 'X': {
                unsigned int n = va_arg(args, unsigned int);
                count += print_unsigned(n, 16, 0);
                break;
            }
            case 'x': {
                unsigned int n = va_arg(args, unsigned int);
                count += print_unsigned(n, 16, 1);
                break;
            }
            case '%':
                count += print_char('%');
                break;
            default:
                count += print_char('%');
                count += print_char(format[i]);
                break;
        }
    }

    va_end(args);
    return count;
}
