/* ============================================================
 *  fib_rec.c  ---  Recursive Fibonacci, 128-bit result
 *
 *  Build with Visual Studio:
 *      Configuration : Debug
 *      Platform      : x86 (recommended; x64 also works)
 *
 *  F(100) = 354224848179261915075, which needs 69 bits.
 *  A 64-bit integer is therefore not enough, so this program
 *  uses a 128-bit unsigned integer made of four 32-bit words.
 *
 *  The recursion follows
 *      F(n) = F(n-1) + F(n-2),  F(0)=0, F(1)=1
 *  and a memo table prevents the exponential number of calls.
 * ============================================================ */

#define _CRT_SECURE_NO_WARNINGS
#include <stdio.h>
#include <stdint.h>
#include <string.h>

typedef struct {
    uint32_t w[4];              /* little-endian: w[0] is least significant */
} u128;

static u128 memo[101];
static unsigned char done[101];

/* r = a + b, 128-bit unsigned addition */
static __declspec(noinline) void u128_add(u128 *r, const u128 *a, const u128 *b)
{
    uint64_t carry = 0;
    int i;

    for (i = 0; i < 4; ++i) {
        uint64_t t = (uint64_t)a->w[i] + (uint64_t)b->w[i] + carry;
        r->w[i] = (uint32_t)t;
        carry = t >> 32;
    }
}

/* out = F(n), using the definition and a memo table */
static __declspec(noinline) void fib(int n, u128 *out)
{
    if (done[n]) {
        *out = memo[n];
        return;
    }

    if (n <= 1) {
        memset(out, 0, sizeof(*out));
        out->w[0] = (uint32_t)n;
    } else {
        u128 a, b;
        fib(n - 1, &a);
        fib(n - 2, &b);
        u128_add(out, &a, &b);
    }

    memo[n] = *out;
    done[n] = 1;
}

/* print a 128-bit number in decimal */
static void print_u128(const u128 *x)
{
    uint32_t t[4];
    char s[64];
    int p = 0;
    int i;

    memcpy(t, x, sizeof(t));

    do {
        uint64_t rem = 0;

        for (i = 3; i >= 0; --i) {
            uint64_t cur = (rem << 32) | t[i];
            t[i] = (uint32_t)(cur / 10);
            rem = cur % 10;
        }
        s[p++] = (char)('0' + rem);
    } while (t[0] || t[1] || t[2] || t[3]);

    while (p > 0) {
        putchar(s[--p]);
    }
}

int main(void)
{
    int n;
    u128 result;

    printf("Input n (1-100): ");
    fflush(stdout);
    if (scanf("%d", &n) != 1 || n < 1 || n > 100) {
        printf("Invalid input!\n");
        return 1;
    }

    fib(n, &result);

    printf("F(%d) = ", n);
    print_u128(&result);
    putchar('\n');
    return 0;
}
