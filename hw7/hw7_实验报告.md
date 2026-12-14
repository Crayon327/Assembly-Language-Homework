# 汇编语言课程作业 7：多模块实现输出日历

## 1. 作业要求

1. 改写作业 6，采用多模块方式，根据逻辑功能至少分为 3 个以上源程序；在多模块下尝试过程调用和宏汇编机制。
2. 比较之前在一个代码段中、多个代码段间、多个文件间 call 指令对应的机器码有什么不同；执行时 CS、IP 的保存和恢复方式有什么不同；单步观察 CALL 和 RET 前后 CS、IP、SP 及相关寄存器和栈内容的变化。

题目截图：

![作业要求](hw7_req.png)

---

## 2. 实验环境

| 项目 | 环境 |
|---|---|
| 汇编器 | Microsoft MASM 5.00 |
| 链接器 | Microsoft Overlay Linker 3.60 |
| 运行环境 | DOSBox 0.74 |
| 工作目录 | `F:\myassembly` |

---

## 3. 多模块划分

| 文件 | 内容 |
|---|---|
| `hw7_main.asm` | 主程序、数据段、输入、日历输出、`READ_DEC`、`PRINT_CALENDAR` |
| `hw7_date.asm` | `DAYS_IN_MONTH`、`FIRST_WEEKDAY` |
| `hw7_io.asm` | `PRINT_NUM`、`PRINT_CRLF` |
| `hw7_mac.inc` | `PRINT_STR`、`NEWLINE` 宏 |

主模块通过 `EXTRN` 引用其它模块的过程：

```asm
EXTRN DAYS_IN_MONTH:FAR, FIRST_WEEKDAY:FAR
EXTRN PRINT_NUM:FAR, PRINT_CRLF:FAR
```

日期模块和 I/O 模块通过 `PUBLIC` 导出过程：

```asm
PUBLIC DAYS_IN_MONTH, FIRST_WEEKDAY
PUBLIC PRINT_NUM, PRINT_CRLF
```

---

## 4. 宏的使用

`hw7_mac.inc` 中定义了两个宏：

```asm
PRINT_STR MACRO msg
    LEA DX, msg
    MOV AH, 09H
    INT 21H
ENDM

NEWLINE MACRO
    MOV DL, 0DH
    MOV AH, 02H
    INT 21H
    MOV DL, 0AH
    MOV AH, 02H
    INT 21H
ENDM
```

主程序中这样使用：

```asm
PRINT_STR PROMPT_YEAR
...
NEWLINE
PRINT_STR HEADER
```

宏在汇编阶段展开，不产生额外的 CALL/RET 开销；适合封装重复的短指令序列。

---

## 5. 汇编与链接

分别汇编三个模块：

```dos
masm hw7_main.asm;
masm hw7_date.asm;
masm hw7_io.asm;
```

生成：

```text
HW7_MAIN.OBJ
HW7_DATE.OBJ
HW7_IO.OBJ
```

链接：

```dos
link hw7_main+hw7_date+hw7_io;
```

生成：

```text
HW7_MAIN.EXE
```

运行：

```dos
hw7_main
```

输入：

```text
2026
11
```

输出：

```text
2026  November
Su Mo Tu We Th Fr Sa
  1  2  3  4  5  6  7
  8  9 10 11 12 13 14
 15 16 17 18 19 20 21
 22 23 24 25 26 27 28
 29 30
```

![多模块正确运行](screenshots/04_正确运行.png)

---

## 6. 一个代码段、多个代码段、多个文件的 CALL 比较

### 6.1 一个代码段

所有过程都在同一个代码段内，汇编器可以使用近调用：

```asm
CALL READ_DEC
```

机器码以 `E8` 开头，只把返回 IP 压入栈，CS 不变。

### 6.2 多个代码段

过程位于不同代码段，使用远调用：

```asm
CALL FAR PTR DAYS_IN_MONTH
```

机器码以 `9A` 开头，把返回 CS 和 IP 都压入栈。返回时使用 `RETF`。

### 6.3 多个文件

多个文件是否需要远调用，不取决于文件数量，而取决于：

- 过程是否声明为 FAR；
- 过程是否位于不同的代码段；
- 链接后这些代码段是否被放到同一个物理段。

本次三个模块虽然分开汇编，但链接后代码被放到了同一个物理段 `0979`，所以远调用前后 CS 数值相同；但 `9A` 仍然是远调用，SP 仍然减少 4 字节，RETF 仍然弹出 4 字节。

这一点说明：文件数量本身不改变 CALL 的机器码，真正决定近调用/远调用的是过程的距离属性。

---

## 7. DEBUG 单步观察

### 7.1 近调用 `CALL READ_DEC`

近调用位置：

```asm
0979:0011  E8C000  CALL 00D4
```

调用前：

```text
CS=0979  IP=0011  SP=2000
```

执行 `t` 进入 `READ_DEC` 后：

```text
CS=0979  IP=00D4  SP=1FFE
```

结果：

- 机器码首字节 `E8`；
- 只压入返回 IP；
- SP 减少 2 字节；
- CS 不变。

![近调用](screenshots/07_近调用.png)

近返回 `RET` 位于 `00F9`：

```text
RET 前：CS=0979  IP=00F9  SP=1FFE
RET 后：CS=0979  IP=0014  SP=2000
```

`RET` 只弹出 IP，SP 增加 2 字节，CS 不变。

![近返回](screenshots/08_近返回.png)

### 7.2 远调用 `CALL FAR PRINT_CRLF`

远调用位置：

```asm
0979:0161  9A81027909  CALL 0979:0281
```

调用前：

```text
CS=0979  IP=0161  SP=1FEE
```

执行 `t` 后：

```text
CS=0979  IP=0281  SP=1FEA
```

结果：

- 机器码首字节 `9A`；
- 压入返回 CS 和 IP，共 4 字节；
- SP 减少 4 字节；
- 目标代码也在 `0979`，所以 CS 数值没有变化。

![远调用](screenshots/05_远调用.png)

远返回 `RETF` 位于 `028D`：

```text
RETF 前：CS=0979  IP=028D  SP=1FEA
RETF 后：CS=0979  IP=0166  SP=1FEE
```

`RETF` 弹出 IP 和 CS，SP 增加 4 字节，回到远调用后的下一条指令。

![RETF 返回](screenshots/06_RETF返回.png)

---

## 8. 调用方式对比

| 项目 | 近调用 | 远调用 |
|---|---|---|
| 指令 | `CALL` | `CALL FAR` |
| 机器码首字节 | `E8` | `9A` |
| 压栈内容 | 返回 IP | 返回 CS 和 IP |
| SP 变化 | 减少 2 | 减少 4 |
| CS 变化 | 不变 | 可能改变；本次链接后仍为 0979 |
| 返回指令 | `RET` | `RETF` |
| 返回后 SP | 增加 2 | 增加 4 |

---

## 9. 调试中遇到的问题

### 9.1 只汇编了 I/O 模块

第一次链接出现：

```text
L1093: HW7_MAIN.OBJ : object not found
```

原因是只执行了 `masm hw7_io.asm;`，主模块和日期模块还没有生成 OBJ。三个模块都汇编后才允许链接。

### 9.2 宏文件名超过 8.3

`hw7_macros.inc` 在 DOS 下显示成：

```text
HW7_MA~1.INC
```

主模块写的是 `INCLUDE hw7_macros.inc`，MASM 找不到该文件。把宏文件改成 8.3 名称：

```text
hw7_mac.inc
```

并修改主模块：

```asm
INCLUDE hw7_mac.inc
```

后解决。

### 9.3 输出编号一直排到 242

第一次运行多模块程序时，日历不是 1～30，而是从 1 一直排到 242。排查后修改了两处：

- `DAYS_IN_MONTH` 不再从代码段的表中读月份天数，改为直接按月份比较返回 30 或 31；
- 压入日历参数时改成先取值再压栈：

```asm
MOV AX, [DAYS]
PUSH AX

MOV AX, [FIRST]
PUSH AX
```

修改后 2026 年 11 月恢复为 30 天。

### 9.4 `g 00FC` 停在了错误的位置

`00FC` 是 `READ_DEC` 中空输入分支的 `RET`，不是正常输入路径的返回点。正常返回在 `00F9`。在 `00F9` 处单步后才得到正确的近返回数据。

---

## 10. 截图清单

| 文件 | 内容 |
|---|---|
| `screenshots/01_编译出错.png` | 模块或宏文件错误 |
| `screenshots/02_输出出错.png` | 输出编号到 242 的错误结果 |
| `screenshots/03_编译与链接.png` | 三模块汇编、链接过程 |
| `screenshots/04_正确运行.png` | 2026 年 11 月日历 |
| `screenshots/05_远调用.png` | 远调用前后的 CS、IP、SP |
| `screenshots/06_RETF返回.png` | RETF 前后栈变化 |
| `screenshots/07_近调用.png` | 近调用前后的 CS、IP、SP |
| `screenshots/08_近返回.png` | RET 前后栈变化 |

---

## 11. 学习心得

这次最先卡住的是链接阶段。只汇编了 hw7_io.asm 就执行链接，链接器直接报 HW7_MAIN.OBJ 找不到。后来把主模块和日期模块也分别汇编，三个 OBJ 都存在后才链接成功。多模块程序不能只编译一个文件，链接前要先确认每个模块的 OBJ 都已经生成。

第二个问题是宏文件名。hw7_macros.inc 在 DOS 下变成了 HW7_MA~1.INC，而主模块仍按长文件名去 INCLUDE，MASM 就报找不到。改成 hw7_mac.inc 这种 8.3 名称后才正常。这个错误和宏内容无关，完全是文件名兼容问题。

日历输出曾经从 1 一直排到 242。检查后发现天数计算和栈参数都有问题：从代码段表中读取月份天数的方式不稳定，压入 DAYS 和 FIRST 时也容易把地址和值混淆。后来把月份天数改成直接比较，并用 MOV AX,[DAYS] 后再 PUSH AX，输出才恢复为 30 天。这个错误说明多模块下数据位置和栈参数必须逐项确认。

用 DEBUG 观察近调用时，我一开始把断点设在 000B 的 INT 21 上，结果单步进入了 BIOS。后来才确认近调用在 0011，目标 READ_DEC 在 00D4。近调用只压入 2 字节，SP 从 2000 变成 1FFE，CS 保持 0979。近返回在 00F9，RET 后 SP 回到 2000，IP 回到 0014。

远调用的 CALL FAR 在 0161，机器码以 9A 开头，目标是 0281。调用后 SP 从 1FEE 变成 1FEA，减少 4 字节；由于链接后几个代码段都在同一个物理段 0979，CS 数值没有变化，但 RETF 仍然弹出 4 字节并回到 0166。这个现象让我理解到，文件数量和物理段布局都会影响观察到的 CS，但 CALL 是近还是远，最终由过程属性和段距离决定。

## 12. 提交文件

```text
hw7_main.asm            主模块
hw7_date.asm            日期模块
hw7_io.asm              I/O 模块
hw7_mac.inc             宏定义
HW7_MAIN.EXE            多模块可执行文件
hw7_req.png             题目截图
hw7_实验报告.md          本报告
screenshots/            过程截图
```
