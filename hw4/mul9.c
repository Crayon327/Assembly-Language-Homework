#include <stdio.h>

int main(void)
{
    printf("The 9mul9 table:\n");

    for (int i = 9; i >= 1; i--) {
        for (int j = 1; j <= i; j++) {
            printf("%d*%d=%d\t", i, j, i * j);
        }
        printf("\n");
    }

    return 0;
}
