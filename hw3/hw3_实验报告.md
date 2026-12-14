# 汇编语言课程作业 3：求和

## 1. 作业要求

- 求 `1+2+...+100`，把结果 `5050` 输出到屏幕；
- 注意结果的数据表示范围和十进制转换；
- 尝试把结果分别放在寄存器、数据段、栈等不同位置；
- 键盘输入 1～100 的 n，计算并输出十进制结果；
- 用 C 语言实现，查看反汇编代码并加注释。

题目截图：

![作业要求](hw3_req.png)

---

## 2. 实验环境

| 项目 | 环境 |
|---|---|
| 汇编器 | Microsoft MASM 5.00 |
| 链接器 | Microsoft Overlay Linker 3.60 |
| 运行环境 | DOSBox 0.74 |
| C 编译器 | Visual Studio，Debug \| x64 |
| 工作目录 | `F:\myassembly` |

---

## 3. 固定求和：1+2+...+100

### 3.1 源代码 `hw3.asm`

```asm
.MODEL SMALL
.STACK 100H

.DATA
    SUM_DW DW 0

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    XOR AX, AX
    MOV CX, 100

SUM_LOOP:
    ADD AX, CX
    LOOP SUM_LOOP

    ; Result is now in AX (register).
    ; Copy it to the data segment.
    MOV [SUM_DW], AX

    ; Copy it through the stack.
    PUSH AX
    POP BX

    ; Print the copy that came back from the stack.
    MOV AX, BX
    CALL PRINT_AX

    MOV DL, 0DH
    MOV AH, 02H
    INT 21H
    MOV DL, 0AH
    MOV AH, 02H
    INT 21H

    MOV AX, 4C00H
    INT 21H
MAIN ENDP

PRINT_AX PROC
    PUSH BX
    PUSH CX
    PUSH DX

    XOR CX, CX
    MOV BX, 10

PRINT_DIV:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE PRINT_DIV

PRINT_OUT:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP PRINT_OUT

    POP DX
    POP CX
    POP BX
    RET
PRINT_AX ENDP

END MAIN
```

### 3.2 结果的三种存放位置

- 求和结束后，结果在 `AX` 中，这是寄存器存放；
- `MOV [SUM_DW], AX` 把结果复制到数据段；
- `PUSH AX`、`POP BX` 让结果经过栈，再放到 `BX`；
- 输出时使用从栈取回的 `BX`，所以三种位置都实际操作过。

### 3.3 汇编、链接、运行

```dos
masm hw3.asm;
link hw3.obj;
hw3
```

输出：

```text
5050
```

![固定求和运行结果](screenshots/01_汇编、链接与运行.png)

---

## 4. 键盘输入 n 的求和

### 4.1 输入功能

使用 DOS 的 21H 中断、01H 功能：

```asm
MOV AH, 01H
INT 21H
```

该功能从键盘读一个字符到 `AL`，并回显。回车键的 ASCII 是 `0DH`，读到回车就结束输入。

### 4.2 源代码 `hw3b.asm`

```asm
.MODEL SMALL
.STACK 100H

.DATA
    PROMPT  DB 'N (1-100): $'
    SUM_MSG DB 0DH,0AH,'SUM = $'
    ERR_MSG DB 0DH,0AH,'Invalid input!',0DH,0AH,'$'

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    LEA DX, PROMPT
    MOV AH, 09H
    INT 21H

    XOR BX, BX

READ_LOOP:
    MOV AH, 01H
    INT 21H
    CMP AL, 0DH
    JE READ_DONE
    CMP AL, '0'
    JB BAD_INPUT
    CMP AL, '9'
    JA BAD_INPUT

    SUB AL, '0'
    XOR AH, AH
    MOV CX, AX
    MOV AX, BX
    MOV DX, 10
    MUL DX
    ADD AX, CX
    MOV BX, AX

    CMP BX, 100
    JA BAD_INPUT
    JMP READ_LOOP

READ_DONE:
    CMP BX, 1
    JB BAD_INPUT
    CMP BX, 100
    JA BAD_INPUT

    XOR AX, AX
    MOV CX, BX

SUM_LOOP:
    ADD AX, CX
    LOOP SUM_LOOP

    PUSH AX

    LEA DX, SUM_MSG
    MOV AH, 09H
    INT 21H

    POP AX
    CALL PRINT_AX

    MOV DL, 0DH
    MOV AH, 02H
    INT 21H
    MOV DL, 0AH
    MOV AH, 02H
    INT 21H
    JMP EXIT

BAD_INPUT:
    LEA DX, ERR_MSG
    MOV AH, 09H
    INT 21H

EXIT:
    MOV AX, 4C00H
    INT 21H
MAIN ENDP

PRINT_AX PROC
    PUSH BX
    PUSH CX
    PUSH DX

    XOR CX, CX
    MOV BX, 10

PRINT_DIV:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE PRINT_DIV

PRINT_OUT:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP PRINT_OUT

    POP DX
    POP CX
    POP BX
    RET
PRINT_AX ENDP

END MAIN
```

### 4.3 输入处理

- 每读一个数字，执行 `n = n * 10 + digit`；
- 输入过程中如果 n 超过 100，立即转到非法输入处理；
- 读到回车后，再检查 n 是否小于 1；
- 合法时用 `1+2+...+n` 求和；
- 最后调用 `PRINT_AX` 把二进制结果转换成十进制字符。

### 4.4 正确结果

测试 n=10：

```text
N (1-100): 10

SUM = 55
```

测试 n=100：

```text
N (1-100): 100

SUM = 5050
```

![输入求和的正确结果](screenshots/04_正确输出.png)

---

## 5. 调试过程：AH 被 09H 功能覆盖

第一次运行 `hw3b.exe` 时，输入 10 和 100，得到的结果却是：

```text
n=10  → SUM = 2359
n=100 → SUM = 2490
```

这两个数并不是求和算错，而是输出前 `AX` 被改写了。

原来的顺序是：

```asm
; AX 中是求和结果
LEA DX, SUM_MSG
MOV AH, 09H
INT 21H
CALL PRINT_AX
```

DOS 的 09H 功能会改变 `AH`，而 `AX` 正是保存和的地方：

- 55 的 `AX=0037H`，执行 09H 后变成 `0937H`，十进制为 2359；
- 5050 的 `AX=13BAH`，执行 09H 后变成 `09BAH`，十进制为 2490。

修正方法是在输出字符串前保存 `AX`：

```asm
PUSH AX

LEA DX, SUM_MSG
MOV AH, 09H
INT 21H

POP AX
CALL PRINT_AX
```

错误结果截图：

![错误的求和输出](screenshots/06_输入求和_错误输出.png)

修正后输出 55 和 5050，页面见 4.4 节。

---

## 6. C 语言实现与反汇编

### 6.1 C 源码 `sum.c`

```c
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
```

### 6.2 反汇编

VS 反汇编截图：

![C 反汇编](screenshots/05_C反汇编.png)

完整逐行注释：

[VS反汇编_注释.txt](VS反汇编_注释.txt)

重点对应关系：

```asm
; scanf("%d", &n)
lea         rdx,[n]              ; 第二个参数：n 的地址
lea         rcx,[string "%d"]    ; 第一个参数：格式串
call        scanf

cmp         eax,1                ; scanf 返回值是否为 1
jne         invalid

cmp         dword ptr [n],1
jl          invalid              ; n < 1

cmp         dword ptr [n],64h    ; 64h = 100
jle         loop_start           ; n <= 100 合法

; sum += i
mov         eax,dword ptr [rbp+44h]  ; i
mov         ecx,dword ptr [sum]      ; sum
add         ecx,eax                  ; sum + i
mov         dword ptr [sum],ecx      ; 写回 sum
```

反汇编中还有：

- `__CheckForDebuggerJustMyCode`：Debug 调试检查；
- `__security_cookie`、`__security_check_cookie`：GS 栈保护；
- `_RTC_CheckStackVars`：Debug 运行库的栈变量检查。

这些都不是 `sum.c` 的业务逻辑。

本次反汇编文件的起点没有完全对齐到 `main` 的函数开头，开头几条指令看起来像无效指令；正式逻辑从安全 Cookie 之后开始。注释版中已标明这一点。

---

## 7. 截图清单

| 文件 | 内容 |
|---|---|
| `screenshots/01_汇编、链接与运行.png` | 固定求和 1～100，输出 5050 |
| `screenshots/02_尝试0-100出错.png` | 输入版编译链接过程 |
| `screenshots/03_修正.png` | 修正后的编译链接过程 |
| `screenshots/04_正确输出.png` | 输入 100 和 10，输出 5050、55 |
| `screenshots/05_C反汇编.png` | C 程序反汇编窗口 |
| `screenshots/06_输入求和_错误输出.png` | AH 被覆盖时的错误输出 |

---

## 8. 学习心得

这次最典型的问题不是求和算法，而是输出前没有保护 AX。hw3b 中求和结果本来在 AX 里，55 对应 0037H，5050 对应 13BAH。输出 SUM = 时执行了 MOV AH,09H 和 INT 21H，DOS 的 09H 功能把 AH 改成了 09H，于是 AX 分别变成 0937H 和 09BAH，屏幕上的 55 和 5050 就变成了 2359 和 2490。这个问题很容易被误判成求和循环写错，实际检查循环和 PRINT_AX 都没有问题，最后是把 AX 在输出字符串前后用 PUSH 和 POP 保存，才恢复正常。

另一个实际体会是输入功能的细节。INT 21H 的 01H 功能只负责把字符读进 AL，不会自动变成数值，也不会自动处理多位数。需要自己判断回车 0DH，自己减 30H，再用 n 乘 10 加当前数字的方法累加。输入过程中还要在每一位之后检查是否超过 100，否则继续读下去可能把非法输入拼成一个看似合法的数。

C 反汇编的阅读也和第二次作业不同。sum.c 中多了 scanf，第一个参数放在 rcx，第二个参数即变量地址放在 rdx；输入范围检查对应 scanf 返回值、n 小于 1、n 大于 100 三个条件，其中 100 在反汇编里显示为 64H。循环部分反而和第二次作业的双重循环类似，都是初始化、比较、条件跳转、自增、跳回，所以这次没有逐行重复注释。

反汇编文件开头还出现了几条看起来没有意义的指令，一开始容易以为程序编译坏了。对照地址和后面的安全 Cookie 代码后才判断，反汇编起点没有完全对齐到 main 的开头，前面显示的不是完整函数序言。Debug 版本还插入了 JustMyCode 检查、GS Cookie 校验和栈变量检查，这些代码增加了阅读量，但不属于 C 源程序的业务逻辑。

这次作业让我更注意寄存器在调用前后的变化。汇编里没有高级语言的临时变量保护，AX、AH 这些寄存器可能被下一条指令或 DOS 中断直接改写；看起来只是输出一行提示，实际上会破坏后面的计算结果。调试时把错误输出和正确结果放在一起对照，比只看代码更容易发现这种高位被改写的问题。

## 9. 提交文件

```text
hw3.asm                 固定 1～100 求和
hw3b.asm                键盘输入 n 求和
HW3.EXE                 固定求和可执行文件
HW3B.EXE                输入求和可执行文件
sum.c                   C 语言求和程序
VS反汇编.txt            原始反汇编
VS反汇编_注释.txt       带注释的反汇编
hw3_req.png             题目截图
hw3_实验报告.md          本报告
screenshots/            过程截图
```
