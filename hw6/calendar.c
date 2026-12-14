#include <stdio.h>

static int is_leap(int year)
{
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
}

static int days_in_month(int year, int month)
{
    static const int days[12] = {
        31, 28, 31, 30, 31, 30,
        31, 31, 30, 31, 30, 31
    };

    if (month == 2 && is_leap(year)) {
        return 29;
    }
    return days[month - 1];
}

/* 0 = Sunday, 1 = Monday, ... 6 = Saturday */
static int first_weekday(int year, int month)
{
    int y = year;
    int m = month;

    if (m < 3) {
        m += 12;
        y--;
    }

    int k = y % 100;
    int j = y / 100;
    int h = (1 + 13 * (m + 1) / 5 + k + k / 4 + j / 4 + 5 * j) % 7;

    return (h + 6) % 7;
}

int main(void)
{
    static const char* month_names[12] = {
        "January", "February", "March", "April",
        "May", "June", "July", "August",
        "September", "October", "November", "December"
    };

    int year, month;
    int days, first, day, column;

    printf("Please input year (1900-2099): ");
    if (scanf_s("%d", &year) != 1 || year < 1900 || year > 2099) {
        printf("Invalid input!\n");
        return 1;
    }

    printf("Please input month (1-12): ");
    if (scanf_s("%d", &month) != 1 || month < 1 || month > 12) {
        printf("Invalid input!\n");
        return 1;
    }

    days = days_in_month(year, month);
    first = first_weekday(year, month);

    printf("%d  %s\n", year, month_names[month - 1]);
    printf("Su Mo Tu We Th Fr Sa\n");

    for (column = 0; column < first; column++) {
        printf("   ");
    }

    for (day = 1; day <= days; day++) {
        printf("%3d", day);
        column++;
        if (column == 7) {
            printf("\n");
            column = 0;
        }
    }

    if (column != 0) {
        printf("\n");
    }

    return 0;
}
