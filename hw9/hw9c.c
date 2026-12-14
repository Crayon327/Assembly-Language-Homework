#include <stdio.h>
#include <dos.h>

static volatile int overflow_flag = 0;

void interrupt new_int4(void)
{
    overflow_flag = 1;
}

int main(void)
{
    void interrupt (*old_int4)(void);

    old_int4 = getvect(4);
    setvect(4, new_int4);

    asm {
        mov ax, 7fffh
        add ax, 1
        into
    }

    setvect(4, old_int4);

    if (overflow_flag) {
        printf("Overflow detected!\n");
    } else {
        printf("No overflow.\n");
    }

    return 0;
}
