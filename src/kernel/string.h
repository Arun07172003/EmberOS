#ifndef STRING_H
#define STRING_H

#include <stddef.h>

/*
 * Our own versions of the standard memory functions. There's no C
 * library in the kernel, but GCC may still call these on its own
 * (for example to copy a struct), so they must exist.
 */
void  *memset(void *dest, int value, size_t count);
void  *memcpy(void *dest, const void *src, size_t count);
void  *memmove(void *dest, const void *src, size_t count);
int    memcmp(const void *a, const void *b, size_t count);
size_t strlen(const char *s);

#endif
