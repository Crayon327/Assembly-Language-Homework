# 汇编语言课程作业 2：按要求打印 ASCII 表

## 1. 作业要求

- 输出 ASCII 表中的小写字母部分 `a`～`z`；
- 每行 13 个字符，共两行；
- 第 1 版用 `LOOP` 指令实现，并注意双重循环中 `CX` 的保存和恢复；
- 第 2 版用条件跳转指令实现；
- 第 3 部分用 C 语言实现，查看反汇编代码并加注释。

题目截图：

![作业要求](hw2_req.png)

---

## 2. 实验环境

| 项目 | 环境 |
|---|---|
| 汇编器 | Microsoft MASM 5.00 |
| 链接器 | Microsoft Overlay Linker 3.60 |
| 调试/运行 | DOSBox 0.74 |
| C 编译器 | Visual Studio，Debug \| x64 |
| 工作目录 | `F:\myassembly` |

DOSBox 中挂载：

```dos
mount f f:\myassembly
f:
```

---

## 3. 实验原理

### 3.1 ASCII 小写字母

小写字母 `a` 的 ASCII 码是 `61H`，`z` 是 `7AH`。  
所以只要从 `'a'` 开始，每输出一个字符就把字符加 1，连续输出 26 个字符即可。

按题目示例，字母之间用空格分隔；这里的“每行 13 个字符”指每行 13 个字母。

### 3.2 输出一个字符

使用 DOS 的 21H 中断、02H 功能：

```asm
MOV DL, 字符
MOV AH, 02H
INT 21H
```

- `DL` 放要输出的字符；
- `AH=02H` 表示“输出 DL 中的字符”；
- 输出空格就是 `MOV DL, ' '`；
- 输出回车换行是 `0DH`、`0AH`。

### 3.3 LOOP 指令与双重循环

`LOOP` 的执行过程是：

```text
CX = CX - 1
if CX != 0，跳到标号处
```

它固定使用 `CX` 作为计数器。  
本题是双重循环：

- 外层循环 2 行；
- 内层循环每行 13 个字符。

进入内层前，外层自己的 `CX` 必须先保存：

```asm
PUSH CX
MOV CX, 13
...
POP CX
LOOP OUTER
```

否则内层 `LOOP` 会把外层计数破坏掉。

### 3.4 条件跳转实现循环

第 2 版不使用 `LOOP`，而是：

```asm
DEC CX
JNZ INNER
```

`DEC CX` 会设置零标志位 `ZF`：

- `CX` 减到 0 时，`ZF=1`，`JNZ` 不跳转，循环结束；
- `CX` 不为 0 时，`ZF=0`，`JNZ` 跳回循环开头。

外层行数放在 `BH` 中，用 `DEC BH`、`JNZ OUTER` 控制。

---

## 4. 方案一：LOOP 指令实现

### 4.1 源代码 `hw2.asm`

```asm
.MODEL SMALL
.STACK 100H

.CODE
MAIN PROC
    MOV BL, 'a'
    MOV CX, 2

OUTER:
    PUSH CX
    MOV CX, 13

INNER:
    MOV DL, BL
    MOV AH, 02H
    INT 21H

    MOV DL, ' '
    MOV AH, 02H
    INT 21H

    INC BL
    LOOP INNER

    MOV DL, 0DH
    MOV AH, 02H
    INT 21H

    MOV DL, 0AH
    MOV AH, 02H
    INT 21H

    POP CX
    LOOP OUTER

    MOV AX, 4C00H
    INT 21H
MAIN ENDP
END MAIN
```

### 4.2 关键点

- `BL`：当前字符，初值 `'a'`；
- `CX=2`：外层两行；
- `PUSH CX`：保存外层计数；
- `CX=13`：内层每行 13 个字母；
- `LOOP INNER`：每输出一个字符，`CX` 减 1，非 0 继续；
- `POP CX`：恢复外层计数；
- `LOOP OUTER`：控制第二行。

### 4.3 汇编、链接、运行

```dos
masm hw2.asm;
link hw2.obj;
dir hw2.*
cls
hw2
```

运行结果：

```text
a b c d e f g h i j k l m
n o p q r s t u v w x y z
```

运行截图：

![LOOP 版运行结果](screenshots/03_编译、链接与运行.png)

LOOP 版源代码截图（局部，能看到 `LOOP INNER`、`POP CX`、`LOOP OUTER`）：

![LOOP 版源代码](screenshots/01_LOOP指令.png)

---

## 5. 方案二：条件跳转实现

### 5.1 源代码 `hw2b.asm`

```asm
.MODEL SMALL
.STACK 100H

.CODE
MAIN PROC
    MOV BL, 'a'
    MOV BH, 2

OUTER:
    MOV CX, 13

INNER:
    MOV DL, BL
    MOV AH, 02H
    INT 21H

    MOV DL, ' '
    MOV AH, 02H
    INT 21H

    INC BL
    DEC CX
    JNZ INNER

    MOV DL, 0DH
    MOV AH, 02H
    INT 21H

    MOV DL, 0AH
    MOV AH, 02H
    INT 21H

    DEC BH
    JNZ OUTER

    MOV AX, 4C00H
    INT 21H
MAIN ENDP
END MAIN
```

### 5.2 关键点

- `BH=2`：外层行数；
- `CX=13`：内层字符数；
- `DEC CX` 后使用 `JNZ INNER`，以条件跳转代替 `LOOP`；
- `DEC BH` 后使用 `JNZ OUTER`，控制两行；
- 因为外层计数不在 `CX` 中，所以这一版不需要 `PUSH/POP CX`。

### 5.3 汇编、链接、运行

```dos
masm hw2b.asm;
link hw2b.obj;
dir hw2b.*
cls
hw2b
```

运行结果：

```text
a b c d e f g h i j k l m
n o p q r s t u v w x y z
```

运行截图：

![条件跳转版运行结果](screenshots/05_编译、链接与运行.png)

条件跳转版源代码截图：

![条件跳转版源代码](screenshots/04_条件跳转指令.png)

---

## 6. 方案三：C 语言实现与反汇编

### 6.1 C 源代码 `ascii.c`

```c
#include <stdio.h>

int main() {
    char ch = 'a';
    for (int i = 0; i < 2; i++) {
        for (int j = 0; j < 13; j++) {
            printf("%c ", ch);
            ch++;
        }
        printf("\n");
    }
    return 0;
}
```

C 程序输出：

```text
a b c d e f g h i j k l m
n o p q r s t u v w x y z
```

C 程序运行截图：

![C 程序运行结果](screenshots/06_C语言运行结果.png)

### 6.2 Visual Studio 反汇编

使用 Visual Studio 打开项目：

```text
E:\EXEs\vs\Disassembly\Disassembly\Disassembly.vcxproj
```

配置选择：

```text
Debug | x64
```

在 `printf("%c ", ch);` 处设置断点，按 `F5` 启动调试，然后打开：

```text
调试 → 窗口 → 反汇编
```

反汇编与源码对照截图：

![VS 反汇编](screenshots/07_VS反汇编.png)

完整反汇编及逐行注释见：

[VS 反汇编.txt](<VS 反汇编.txt>)

### 6.3 关键反汇编注释

```asm
; int main() {
push        rbp                  ; 保存调用者的栈帧基址
push        rdi                  ; 保存 rdi
sub         rsp,148h             ; 分配局部变量空间和 shadow space
lea         rbp,[rsp+20h]        ; 建立当前函数的栈帧

; char ch = 'a';
mov         byte ptr [ch],61h    ; 61h 就是 'a'

; for (int i = 0; i < 2; i++) {
mov         dword ptr [rbp+24h],0 ; i = 0
cmp         dword ptr [rbp+24h],2 ; 比较 i 和 2
jge         ...                   ; i >= 2 时结束外层循环

; for (int j = 0; j < 13; j++) {
mov         dword ptr [rbp+44h],0 ; j = 0
cmp         dword ptr [rbp+44h],0Dh ; 0Dh = 13
jge         ...                   ; j >= 13 时结束内层循环

; printf("%c ", ch);
movsx       eax,byte ptr [ch]     ; 取 ch
mov         edx,eax               ; 第二个参数：字符
lea         rcx,[string "%c "]    ; 第一个参数：格式串
call        printf                ; 调用 printf

; ch++;
movzx       eax,byte ptr [ch]
inc         al                    ; ch++
mov         byte ptr [ch],al      ; 写回 ch

; return 0;
xor         eax,eax               ; 返回值 0
lea         rsp,[rbp+128h]        ; 恢复栈指针
pop         rdi
pop         rbp
ret
```

要点：

1. `i` 和 `j` 是栈上的局部变量，`i` 在 `[rbp+24h]`，`j` 在 `[rbp+44h]`；
2. `ch` 也是 `main` 中的字符变量，反汇编以符号 `[ch]` 显示；
3. x64 Windows 调用约定中，`printf` 的第一个参数放 `rcx`，第二个参数放 `rdx`；
4. `jge` 是条件跳转，对应 C 的 `i < 2`、`j < 13` 判断；
5. 开头 `call __CheckForDebuggerJustMyCode` 是 Debug 模式的调试检查，不是程序业务逻辑。

---

## 7. 调试过程与问题记录

### 7.1 标签前多了空格

第一次汇编时出现：

```text
error A2105: Expected: instruction or directive
error A2009: Symbol not defined: INNER
error A2009: Symbol not defined: OUTER
```

原因是 `OUTER:`、`INNER:` 前面有空格，MASM 没有把它们识别成标号。  
把两个标号改成顶格写，并确认冒号是英文 `:` 后解决。

错误截图：

![标签缩进错误](screenshots/02_错误.png)

### 7.2 链接时误把 `.asm` 当成 `.obj`

曾经执行：

```dos
link hw2.asm
```

链接器报：

```text
fatal error L1101: invalid object module
```

正确命令是：

```dos
link hw2.obj;
```

即：汇编产生 `.OBJ`，链接器接收 `.OBJ`，不是 `.ASM`。

错误截图：

![链接时误用 asm](screenshots/08_链接报错_误用asm.png)

### 7.3 命令末尾漏写分号

```dos
masm hw2.asm
link hw2.obj
```

会逐项询问：

```text
Object filename [hw2.OBJ]:
Run File [HW2.EXE]:
List File [NUL.MAP]:
Libraries [.LIB]:
```

加上分号后：

```dos
masm hw2.asm;
link hw2.obj;
```

全部使用默认值，不再逐项询问。

---

## 8. 截图清单

| 文件 | 内容 |
|---|---|
| `screenshots/01_LOOP指令.png` | LOOP 版源代码局部 |
| `screenshots/02_错误.png` | 标签缩进导致的 A2105/A2009 |
| `screenshots/03_编译、链接与运行.png` | LOOP 版汇编、链接、运行 |
| `screenshots/04_条件跳转指令.png` | 条件跳转版源代码局部 |
| `screenshots/05_编译、链接与运行.png` | 条件跳转版汇编、链接、运行 |
| `screenshots/06_C语言运行结果.png` | C 程序两行输出 |
| `screenshots/07_VS反汇编.png` | VS 源码与反汇编对照 |
| `screenshots/08_链接报错_误用asm.png` | 把 `.asm` 传给 LINK 的错误 |

---

## 9. 学习心得

第一次汇编 hw2.asm 时出现 A2105 和 A2009，最初以为是 LOOP 或 CX 的用法有问题，实际原因是 OUTER 和 INNER 两个标号前面多了空格，MASM 没有把它们识别成标号。把标号移到第一列并确认冒号是英文冒号后，错误就消失了。这让我意识到，汇编报错指向的行不一定是逻辑错误所在，格式问题也会产生看起来很像语法错误的提示。

第二次错误发生在链接阶段。当时输入 link hw2.asm，链接器报 L1101 invalid object module。原因是 LINK 需要 OBJ 文件，ASM 只是汇编器的输入。改成 link hw2.obj 后才正常生成 EXE。这个错误和代码本身无关，但不熟悉工具链时很容易把源文件直接交给链接器。

命令末尾的分号也是实际操作中才注意到的问题。masm hw2.asm 和 link hw2.obj 不加分号时，会连续询问对象文件名、列表文件、运行文件、库文件等默认值。一路回车虽然也能完成，但屏幕上提示很多，容易看漏。加上分号后输出简洁，复查时也更清楚。

写条件跳转版时，我一开始仍习惯用 LOOP，后来才改成 DEC CX 加 JNZ。改完后发现，循环的本质就是减计数并判断零标志位，LOOP 只是把这两步合在一起。这个理解不是在题目要求里直接给出的，而是在把两个版本并排比较时才逐渐明确。

C 反汇编里还出现了一个容易误判的地方：main 开头调用了一个 JustMyCode 调试检查，第一眼看上去像是程序逻辑的一部分，实际只是 Debug 模式插入的检查。另外，字符变量 ch 在反汇编中显示成 [ch]，和局部变量 i、j 的 [rbp+24h]、[rbp+44h] 形式不同，说明反汇编显示符号的方式并不完全统一，读代码时要结合源码看。

这次作业的主要问题不是算法，而是标号格式、链接文件类型、命令分号和调试器显示方式。遇到错误时先检查源码格式和命令参数，再怀疑循环逻辑，排查效率会高很多。

## 10. 提交文件

```text
hw2.asm                        LOOP 版汇编源码
hw2b.asm                       条件跳转版汇编源码
HW2.EXE                        LOOP 版可执行文件
HW2B.EXE                       条件跳转版可执行文件
ascii.c                        C 语言源码
VS 反汇编.txt                  带注释的反汇编
hw2_实验报告.md                本报告
screenshots/                   过程截图
```
