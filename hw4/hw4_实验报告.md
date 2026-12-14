# 汇编语言课程作业 4：乘法指令和过程调用

## 1. 作业要求

- 输出九九乘法表；
- 至少实现一个过程调用，能正确使用 CALL 和 RET 调用并返回；
- 过程中需要使用主过程的寄存器资源，掌握寄存器在过程调用前后的保存和恢复；
- 复习双重循环；
- 用 C 语言实现，查看反汇编代码并加注释。

题目截图：

![作业要求](hw4_req.jpg)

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

## 3. 汇编程序设计

### 3.1 总体思路

- 外层循环控制行号，从 9 递减到 1；
- 内层循环控制列号，从 1 递增到当前行号；
- 用 `MUL CL` 计算 `BL * CL`；
- 乘积送入 `AX` 后调用 `PRINT_AX` 过程输出十进制；
- `PRINT_AX` 使用 `BX`、`CX`、`DX`，所以进入过程时 `PUSH`，返回前 `POP`；
- 主过程依赖 `BL` 保存行号、`CL` 保存列号，过程必须保证它们不被破坏。

### 3.2 源代码 `hw4.asm`

```asm
.MODEL SMALL
.STACK 100H

.DATA
    TITLE_MSG DB 'The 9mul9 table:',0DH,0AH,'$'

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    LEA DX, TITLE_MSG
    MOV AH, 09H
    INT 21H

    MOV BL, 9

OUTER:
    MOV CL, 1

INNER:
    MOV DL, BL
    ADD DL, '0'
    MOV AH, 02H
    INT 21H

    MOV DL, '*'
    MOV AH, 02H
    INT 21H

    MOV DL, CL
    ADD DL, '0'
    MOV AH, 02H
    INT 21H

    MOV DL, '='
    MOV AH, 02H
    INT 21H

    MOV AL, BL
    MUL CL
    CALL PRINT_AX

    MOV DL, 09H
    MOV AH, 02H
    INT 21H

    INC CL
    CMP CL, BL
    JBE INNER

    MOV DL, 0DH
    MOV AH, 02H
    INT 21H
    MOV DL, 0AH
    MOV AH, 02H
    INT 21H

    DEC BL
    JNZ OUTER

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

### 3.3 过程调用与寄存器保存

主过程：

- `BL` 保存行号；
- `CL` 保存列号；
- `AX` 保存乘积；
- 调用 `PRINT_AX` 输出乘积。

`PRINT_AX` 内部：

- 使用 `BX` 保存除数 10；
- 使用 `CX` 保存十进制位数；
- 使用 `DX` 做除法余数和输出字符；
- 进入时：

```asm
PUSH BX
PUSH CX
PUSH DX
```

- 返回前：

```asm
POP DX
POP CX
POP BX
RET
```

这样主过程的 `BL`、`CL` 不会被过程内部破坏。`CALL` 压入返回地址，`RET` 弹出返回地址，完成正常的过程调用和返回。

### 3.4 运行结果

```dos
masm hw4.asm;
link hw4.obj;
hw4
```

输出从 `9*1=9` 开始，最后一行是 `1*1=1`：

![九九乘法表运行结果](screenshots/02_汇编、链接与运行.png)

---

## 4. 调试过程：TITLE 与 MASM 保留字冲突

第一次汇编时出现：

```text
hw4.asm(12): error A2009: Symbol not defined: TITLE
```

原因是最初把表头字符串命名为 `TITLE`：

```asm
TITLE DB 'The 9mul9 table:',0DH,0AH,'$'
```

`TITLE` 是 MASM 的保留字，用来设置列表标题，不能作为普通数据标号。因此 `.DATA` 中并没有真正定义这个标号，后面 `LEA DX, TITLE` 就报未定义。

修改方法是把标号改名为 `TITLE_MSG`，并同步修改 `LEA DX, TITLE_MSG`：

```asm
TITLE_MSG DB 'The 9mul9 table:',0DH,0AH,'$'
...
LEA DX, TITLE_MSG
```

错误截图：

![TITLE 命名错误](screenshots/01_TITLE命名问题.png)

---

## 5. C 语言实现与反汇编

### 5.1 C 源码 `mul9.c`

```c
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
```

### 5.2 反汇编

C 反汇编截图：

![C 反汇编](screenshots/03_C反汇编.png)

完整逐行注释：

[VS反汇编_注释.txt](VS反汇编_注释.txt)

### 5.3 关键对应关系

外层循环：

```asm
mov         dword ptr [rbp+4],9
; i = 9

mov         eax,dword ptr [rbp+4]
dec         eax
mov         dword ptr [rbp+4],eax
; i--

cmp         dword ptr [rbp+4],1
jl          ...
; i < 1 时结束外层循环
```

内层循环：

```asm
mov         dword ptr [rbp+24h],1
; j = 1

mov         eax,dword ptr [rbp+24h]
inc         eax
mov         dword ptr [rbp+24h],eax
; j++

mov         eax,dword ptr [rbp+4]
cmp         dword ptr [rbp+24h],eax
jg          ...
; j > i 时结束内层循环
```

乘法与 printf：

```asm
mov         eax,dword ptr [rbp+4]
imul        eax,dword ptr [rbp+24h]
; eax = i * j

mov         r9d,eax
; 第 4 个参数：乘积

mov         r8d,dword ptr [rbp+24h]
; 第 3 个参数：j

mov         edx,dword ptr [rbp+4]
; 第 2 个参数：i

lea         rcx,[string "%d*%d=%d\t"]
; 第 1 个参数：格式串

call        printf
```

要点：

- 外层行号 `i` 在 `[rbp+4]`，从 9 递减到 1；
- 内层列号 `j` 在 `[rbp+24h]`，从 1 递增到 `i`；
- 乘法使用 `imul`；
- x64 下 `printf` 的四个参数依次放入 `rcx`、`edx`、`r8d`、`r9d`；
- 每输出一项后 `j++`，一行结束后输出换行，再回到外层 `i--`。

---

## 6. 截图清单

| 文件 | 内容 |
|---|---|
| `screenshots/01_TITLE命名问题.png` | TITLE 与 MASM 保留字冲突 |
| `screenshots/02_汇编、链接与运行.png` | 九九乘法表运行结果 |
| `screenshots/03_C反汇编.png` | C 程序反汇编窗口 |

---

## 7. 学习心得

这次最先遇到的不是循环或乘法问题，而是标号命名。把表头字符串命名为 TITLE 后，汇编报 A2009 Symbol not defined TITLE，最初还以为是 LEA 写错。查清后才知道 TITLE 是 MASM 的保留字，用来设置列表标题，不能当作普通数据标号。改名为 TITLE_MSG 并同步修改 LEA 后，错误立即消失。这提醒我在汇编里不能随意使用像 TITLE、END、SEG 这样的名字。

过程调用部分让我真正体会到寄存器保存的意义。主过程用 BL 保存行号、CL 保存列号，而 PRINT_AX 内部又要用 BX 做除数、CX 做位数、DX 做余数。如果过程不先 PUSH 这些寄存器，返回后主过程的行号和列号就会被破坏，外层循环和内层循环都会出错。把 PUSH 和 POP 成对写好之后，主过程的循环变量才能保持不变。

双重循环的控制也比第二次作业更容易混淆。外层用 BL 从 9 递减，内层用 CL 从 1 递增到 BL；每次内层结束后输出回车换行，再执行 DEC BL。实际调试时要注意比较的是 CL 和 BL，而不是把两个循环计数器都放在 CX 里。由于 PRINT_AX 会保存和恢复 CX，内层用 CL 计数才不会受过程影响。

C 反汇编里，乘法对应的是 imul，而不是汇编版的 MUL CL；printf 的四个参数分别放在 rcx、edx、r8d、r9d，其中乘积放在 r9d。这个参数顺序在第二次作业中没有出现，是这次新看到的。反汇编的循环结构和汇编版基本对应，所以重复的跳转和函数收尾没有再逐行注释。

这次作业的主要教训是，汇编里的保留字和寄存器保护都不能靠想当然。标号命名要避开 MASM 关键字，过程用到主过程的寄存器时必须在入口保存、出口恢复，否则错误往往不会立刻出现在过程内部，而是过一段时间才在循环变量上表现出来。

## 8. 提交文件

```text
hw4.asm                 九九乘法表汇编源码
HW4.EXE                 可执行文件
mul9.c                  C 语言九九乘法表
VS反汇编.txt            原始反汇编
VS反汇编_注释.txt       带注释的反汇编
hw4_req.jpg             题目截图
hw4_实验报告.md          本报告
screenshots/            过程截图
```
