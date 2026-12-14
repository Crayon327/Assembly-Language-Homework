# 汇编语言课程作业 9：重写溢出中断服务程序

## 1. 作业要求

- 理解标志寄存器中 CF 和 OF 的区别：
  - CF 用于无符号数运算；
  - OF 用于有符号数运算，OF=1 表示结果溢出；
- 理解 INTO（4 号中断）在 OF=1 时触发；
- 重写 INTO 的中断服务程序；
- C 语言中使用内联汇编解决溢出报错；
- 不使用 JO 或 JNO 指令；
- 分析除零中断和溢出中断在硬件、操作系统和语言层的处理差异。

题目截图：

![作业要求](hw9_req.png)

---

## 2. 实验环境

| 项目 | 环境 |
|---|---|
| 汇编器 | Microsoft MASM 5.00 |
| 链接器 | Microsoft Overlay Linker 3.60 |
| 运行环境 | DOSBox 0.74 |
| C 编译器 | Turbo C++ 3.0，位于 `F:\Programs\TurboCPP\TURBOC3` |
| 汇编工作目录 | `F:\myassembly` |

---

## 3. 原理说明

### 3.1 OF 与 INTO

执行：

```asm
MOV AX, 7FFFH
ADD AX, 1
```

结果为 `8000H`。作为有符号 16 位数，`8000H` 表示 -32768，而 7FFFH 是 32767，正数相加得到负数，发生有符号溢出，OF=1。

`INTO` 指令的作用是：

```text
如果 OF=1，调用 4 号中断；
如果 OF=0，不执行中断。
```

因此这里不需要 JO/JNO，直接执行 INTO 即可。

### 3.2 实模式中断向量

实模式下，中断号 n 的向量地址是：

```text
n × 4
```

4 号中断的向量位于：

```text
0000:0010
```

向量中存放 4 字节的远地址：

```text
偏移 0～1：处理程序 IP
偏移 2～3：处理程序 CS
```

CPU 执行 INTO 时，把 FLAGS、CS、IP 压栈，然后跳到该向量指向的处理程序；处理程序最后执行 IRET，恢复 FLAGS、CS、IP。

---

## 4. 汇编实现

### 4.1 源码

完整源码：

[hw9.asm](hw9.asm)

核心代码：

```asm
.MODEL SMALL
.STACK 100H

.CODE
MAIN PROC
    MOV AX, CS
    MOV DS, AX

    LEA DX, HANDLER
    MOV AX, 2504H
    INT 21H

    MOV AX, 7FFFH
    ADD AX, 1
    INTO

    MOV AX, 4C00H
    INT 21H
MAIN ENDP

HANDLER PROC FAR
    PUSH AX
    PUSH DX
    PUSH DS

    MOV AX, CS
    MOV DS, AX
    LEA DX, MSG
    MOV AH, 09H
    INT 21H

    POP DS
    POP DX
    POP AX
    IRET
HANDLER ENDP

MSG DB 0DH,0AH,'Overflow detected!',0DH,0AH,'$'

END MAIN
```

### 4.2 处理程序安装

- `MOV AX, 2504H`、`INT 21H`：调用 DOS 的 25H 功能设置中断向量；
- `AL=04H`：修改 4 号中断；
- `DS:DX`：新处理程序的地址；
- `LEA DX, HANDLER` 和 `MOV AX, CS` 保证 `DS:DX` 指向处理程序。

### 4.3 触发与返回

- `MOV AX,7FFFH`、`ADD AX,1` 产生 OF=1；
- `INTO` 自动调用 4 号中断；
- 处理程序保存 AX、DX、DS，输出提示，恢复寄存器，最后 `IRET` 返回；
- 主程序继续执行退出。

### 4.4 运行结果

```dos
masm hw9.asm;
link hw9.obj;
hw9
```

输出：

```text
Overflow detected!
```

![汇编 INT4 溢出捕获](screenshots/01_编译、链接与运行.png)

---

## 5. C 语言实现

### 5.1 C 源码

完整源码：

[hw9c.c](hw9c.c)

```c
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
```

说明：

- `getvect(4)` 保存原来的 4 号中断向量；
- `setvect(4, new_int4)` 安装新的处理程序；
- `void interrupt new_int4(void)` 是 Turbo C 的中断函数，编译器会生成保存现场并以 IRET 返回的代码；
- 中断函数只设置 `overflow_flag`，避免在中断处理中直接调用较复杂的输出函数；
- 内联汇编执行 `7FFFh + 1` 并执行 `INTO`，不使用 JO/JNO；
- 返回后恢复原中断向量，并根据标志输出提示。

### 5.2 Turbo C 编译环境

在 DOSBox 中挂载：

```dos
mount c f:\Programs\TurboCPP
mount d f:\myassembly
d:
path c:\turboc3\bin;%PATH%
```

编译：

```dos
tcc hw9c.c
```

生成：

```text
HW9C.OBJ
HW9C.EXE
```

运行：

```dos
hw9c
```

输出：

```text
Overflow detected!
```

![Turbo C 编译与运行](screenshots/03_默认参数成功运行.png)

---

## 6. 调试过程

### 6.1 Turbo C 选项大小写

第一次编译使用了小写：

```dos
tcc -ic:\turboc3\include -lc:\turboc3\lib hw9c.c
```

Turbo C 报：

```text
Error: Incorrect command line option: -ic:\turboc3\include
```

Turbo C 的命令行选项区分大小写，`-I` 和 `-L` 必须大写。后来直接利用 `TURBOC.CFG` 中已经配置好的路径：

```dos
tcc hw9c.c
```

编译成功。

错误截图：

![Turbo C 命令选项错误](screenshots/02_挂载但命令错误.png)

### 6.2 CapsLock 状态不同步

在 DOSBox 中使用 CapsLock 时，有时无法让字母变为大写。需要输入大写选项时，使用 Shift 加字母，例如 Shift+I、Shift+L，而不是依赖 CapsLock。

### 6.3 汇编处理程序与 C 处理程序

- 汇编版本在中断处理程序内部直接输出提示；
- C 版本的处理程序只设置标志，主程序恢复旧向量后再输出提示，避免在中断处理程序中调用 `printf` 带来的重入风险。

---

## 7. 异常处理层次比较

### 7.1 除零中断

- 硬件层：执行除法时除数为 0，CPU 产生 0 号中断；
- 操作系统层：DOS 通常只提供默认中断处理，没有像现代系统那样给出进程级错误；
- 语言层：C、Java、Python 等语言对除零有各自的异常或错误机制，C 的整数除零属于未定义行为或运行时错误，Java、Python 会抛出异常。

### 7.2 溢出中断

- 硬件层：有符号运算结果超出范围时 OF=1，只有执行 INTO 才触发 4 号中断；
- 操作系统层：DOS 的默认 INTO 处理程序基本没有实际恢复逻辑；
- 语言层：C 对整数溢出通常不报错，属于未定义行为或按补码回绕；Java、Python 等语言有各自行为，Python 整数不会溢出，Java 会回绕。

本程序通过重写 4 号中断，把硬件层面的 OF 状态转换成程序可观察的溢出提示。

---

## 8. 截图清单

| 文件 | 内容 |
|---|---|
| `screenshots/01_编译、链接与运行.png` | 汇编程序安装 INT4 并捕获溢出 |
| `screenshots/02_挂载但命令错误.png` | Turbo C 小写选项错误 |
| `screenshots/03_默认参数成功运行.png` | Turbo C 编译并运行，输出 Overflow detected |

---

## 9. 学习心得

这次真正理解了 CF 和 OF 不是同一个东西。无符号加法进位看 CF，有符号加法溢出看 OF。7FFFH 加 1 得到 8000H，作为无符号数只是普通加法，作为有符号数却从正数变成负数，所以 OF=1。使用 INTO 后不需要 JO 或 JNO 判断，CPU 会在 OF=1 时直接调用 4 号中断。

安装中断向量时，DS:DX 的地址必须正确。汇编版把 DS 设为 CS 后用 INT 21H 的 25H 功能设置向量，处理程序内部又保存和恢复了 AX、DX、DS，最后用 IRET 返回。中断处理程序不能破坏调用者现场，否则返回后主程序的状态会乱。

C 版本用 Turbo C 的 interrupt 函数配合 getvect 和 setvect，处理程序只设置标志，复杂输出放在中断返回之后，减少中断中调用库函数的风险。内联汇编只负责产生溢出并执行 INTO，没有使用 JO/JNO。

调试中还遇到 Turbo C 选项大小写问题，-I 和 -L 必须大写，小写会被拒绝。DOSBox 的 CapsLock 状态也不可靠，需要输入大写时应当使用 Shift。这些和中断原理无关，但会直接影响实验能否继续。

## 10. 提交文件

```text
hw9.asm                 汇编版 INT4 处理程序
HW9.EXE                 汇编可执行文件
hw9c.c                  C 内联汇编版
HW9C.EXE                Turbo C 可执行文件
hw9_req.png             题目截图
hw9_实验报告.md          本报告
screenshots/            过程截图
```
