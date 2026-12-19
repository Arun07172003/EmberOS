#include "string.h"

/* fill count bytes at dest with value */
void *memset(void *dest, int value, size_t count)
{
    unsigned char *d = dest;
    while (count--)
        *d++ = (unsigned char)value;
    return dest;
}

/* copy count bytes; the two areas must not overlap */
void *memcpy(void *dest, const void *src, size_t count)
{
    unsigned char *d = dest;
    const unsigned char *s = src;
    while (count--)
        *d++ = *s++;
    return dest;
}

/* copy count bytes; works even if the two areas overlap */
void *memmove(void *dest, const void *src, size_t count)
{
    unsigned char *d = dest;
    const unsigned char *s = src;

    if (d < s) {
        while (count--)             /* copy forward */
            *d++ = *s++;
    } else if (d > s) {
        d += count;                 /* copy backward, so we don't */
        s += count;                 /* overwrite bytes not yet copied */
        while (count--)
            *--d = *--s;
    }
    return dest;
}

/* compare count bytes: <0, 0 or >0, like the standard memcmp */
int memcmp(const void *a, const void *b, size_t count)
{
    const unsigned char *x = a;
    const unsigned char *y = b;
    for (size_t i = 0; i < count; i++) {
        if (x[i] != y[i])
            return x[i] - y[i];
    }
    return 0;
}

/* length of a null-terminated string, not counting the 0 */
size_t strlen(const char *s)
{
    size_t len = 0;
    while (s[len])
        len++;
    return len;
}
