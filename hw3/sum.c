#define _CRT_SECURE_NO_WARNINGS
#include <stdio.h>

int main(void)
{
    int n;
    int sum = 0;

    printf("N (1-100): ");
    fflush(stdout);

    if (scanf("%d", &n) != 1 || n < 1 || n > 100) {
        printf("Invalid input!\n");
        return 1;
    }

    for (int i = 1; i <= n; i++) {
        sum += i;
    }

    printf("SUM = %d\n", sum);
    return 0;
}
