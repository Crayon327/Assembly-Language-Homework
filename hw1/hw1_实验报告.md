# 汇编语言课程作业 1：Hello World

## 1. 作业要求

1. **传统方式**：源代码 → 汇编 → 链接，并用 `debug -u` 反汇编查看机器码和源代码之间的关系，提交源代码和 `.EXE` 文件。
2. **另类方式**：直接用 `debug -e` 把代码和数据写入内存并执行，提交实验文档。

题目截图：

![作业要求](hw1_req.jpg)

---

## 2. 实验环境

| 项目 | 环境 |
|---|---|
| 汇编器 | Microsoft MASM 5.00 |
| 链接器 | Microsoft Overlay Linker 3.60 |
| 调试器 | DOS `DEBUG.EXE` |
| 运行环境 | DOSBox 0.74 |
| 工作目录 | `F:\myassembly` |

```dos
mount f f:\myassembly
f:
```

![DOSBox 工作目录与 MASM](screenshots/01_myassembly目录与MASM.png)

---

## 3. 方式一：源代码 → 汇编 → 链接 → 运行

### 3.1 源代码 `hello.asm`

```asm
.MODEL SMALL
.STACK 100H

.DATA
    MSG DB 'Hello, World!', 0DH, 0AH, '$'

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    LEA DX, MSG
    MOV AH, 09H
    INT 21H

    MOV AX, 4C00H
    INT 21H
MAIN ENDP
END MAIN
```

`MSG` 末尾的 `$` 是 DOS 09H 功能的结束标志；`0DH, 0AH` 是回车换行。

![hello.asm 源代码](screenshots/02_编写hello.asm.png)

### 3.2 汇编

```dos
masm hello.asm;
```

结果：

```text
0 Warning Errors
0 Severe Errors
```

生成 `HELLO.OBJ`。

### 3.3 链接

```dos
link hello.obj;
```

生成 `HELLO.EXE`。

![汇编与链接](screenshots/03_汇编与链接.png)

### 3.4 运行

```dos
dir hello.*
hello
```

输出：

```text
Hello, World!
```

![运行结果](screenshots/04_结果.png)

---

## 4. 用 `debug -u` 查看机器码与源代码的关系

```dos
debug hello.exe
```

在 `-` 提示符下输入：

```text
u
```

![debug -u 反汇编](screenshots/05_debug-u反汇编.png)

反汇编结果：

```asm
076A:0000  B86B07      MOV AX,076B
076A:0003  8ED8        MOV DS,AX
076A:0005  8D160200    LEA DX,[0002]
076A:0009  B409        MOV AH,09
076A:000B  CD21        INT 21
076A:000D  B8004C      MOV AX,4C00
076A:0010  CD21        INT 21
```

对应关系：

| 源代码 | 机器码 | 反汇编 | 说明 |
|---|---|---|---|
| `MOV AX, @DATA` | `B8 6B 07` | `MOV AX,076B` | 链接后 `@DATA` 解析为段地址 `076B` |
| `MOV DS, AX` | `8E D8` | `MOV DS,AX` | 初始化数据段 |
| `LEA DX, MSG` | `8D 16 02 00` | `LEA DX,[0002]` | `MSG` 在数据段内偏移为 `0002` |
| `MOV AH, 09H` | `B4 09` | `MOV AH,09` | DOS 字符串输出功能 |
| `INT 21H` | `CD 21` | `INT 21` | 调用 DOS |
| `MOV AX, 4C00H` | `B8 00 4C` | `MOV AX,4C00` | 退出功能号 |
| `INT 21H` | `CD 21` | `INT 21` | 返回 DOS |

观察要点：

- `@DATA` 是汇编/链接阶段才确定的段地址，`.EXE` 中已经变成 `076B`；
- `MSG` 的偏移在链接后确定为 `0002`；
- `B8` 是 `MOV AX, imm16` 的操作码，后面两个字节是立即数；
- `CD 21` 是 `INT 21H`；
- 从 `0012` 开始，DEBUG 把 `Hello, World!$` 的字节当成指令继续反汇编，出现 `DEC AX`、`DB 65` 等“假指令”。DEBUG 只按地址解码，不知道代码和数据的边界。

---

## 5. 方式二：用 `debug -e` 直接写入内存并执行

这种方式不生成 `.ASM`、`.OBJ`、`.EXE`，而是直接向内存写机器码和数据。

### 5.1 启动 DEBUG

```dos
debug
```

进入 `-` 提示符。

### 5.2 写入代码

```text
e 0100 0E 1F B4 09 BA 20 01 CD 21 B8 00 4C CD 21
```

| 地址 | 机器码 | 汇编 |
|---|---|---|
| `0100` | `0E` | `PUSH CS` |
| `0101` | `1F` | `POP DS` |
| `0102` | `B4 09` | `MOV AH,09` |
| `0104` | `BA 20 01` | `MOV DX,0120` |
| `0107` | `CD 21` | `INT 21` |
| `0109` | `B8 00 4C` | `MOV AX,4C00` |
| `010C` | `CD 21` | `INT 21` |

### 5.3 写入数据

```text
e 0120 48 65 6C 6C 6F 2C 20 57 6F 72 6C 64 21 24
```

对应：

```text
48 65 6C 6C 6F 2C 20 57 6F 72 6C 64 21 24
H  e  l  l  o  ,     W  o  r  l  d  !  $
```

### 5.4 检查

```text
u 0100 010D
```

```asm
073F:0100  0E          PUSH CS
073F:0101  1F          POP DS
073F:0102  B409        MOV AH,09
073F:0104  BA2001      MOV DX,0120
073F:0107  CD21        INT 21
073F:0109  B8004C      MOV AX,4C00
073F:010C  CD21        INT 21
```

查看数据：

```text
d 0120 012D
```

右侧 ASCII 区域显示：

```text
Hello, World!$
```

### 5.5 执行

```text
g=0100
```

输出：

```text
Hello, World!
```

完整过程截图：

![debug -e 写入并运行](screenshots/06_debug-e写入与运行.png)

### 5.6 关键点

- `PUSH CS`、`POP DS`：把代码段地址送入 `DS`，这样 `DS:DX` 能访问同一段内的字符串；
- `MOV DX,0120`：字符串在 `0120`；
- `$` 的 ASCII 码是 `24H`，DOS 09H 功能遇到 `$` 停止；
- `g=0100`：从 `CS:0100` 开始执行；
- 代码放在 `0100`，数据放在 `0120`，两者不重叠。

---

## 6. 调试过程记录

### 6.1 初始挂载

```dos
mount f f:\myassembly
f:
```

参考课程文件给出的建议工作目录，后续过程均在此路径下进行。

![初始挂载](screenshots/00_初始挂载.png)

### 6.2 MASM/LINK 的默认提示

第一次执行：

```dos
masm hello.asm
link hello.obj
```

命令末尾没有分号，MASM 和 LINK 会逐项询问：

```text
Object filename [hello.OBJ]:
Run File [HELLO.EXE]:
List File [NUL.MAP]:
Libraries [.LIB]:
```

加上分号后：

```dos
masm hello.asm;
link hello.obj;
```

全部使用默认值，不再询问。

### 6.3 `debug -u` 中数据被当成代码

`u` 从入口地址开始反汇编，代码执行到 `0010` 的 `INT 21` 后就结束了，但 `u` 会继续显示：

```asm
076A:0012  48          DEC AX
076A:0013  65          DB 65
...
```

这些不是程序指令，而是 `MSG` 字符串的字节。  
DEBUG 只按地址反汇编，不知道哪里是数据；看反汇编时要结合源程序和入口地址判断代码范围。

### 6.4 `debug -e` 的地址安排

- 代码从 `0100` 开始，占 14 字节，到 `010D` 结束；
- 数据从 `0120` 开始，避免覆盖代码；
- `g=0100` 从代码起点执行。

---

## 7. 截图清单

| 文件 | 内容 |
|---|---|
| `screenshots/00_初始挂载.png` | 初始挂载过程 |
| `screenshots/01_myassembly目录与MASM.png` | 工作目录与 MASM/LINK 工具 |
| `screenshots/02_编写hello.asm.png` | `hello.asm` 源代码 |
| `screenshots/03_汇编与链接.png` | MASM 汇编、LINK 链接 |
| `screenshots/04_结果.png` | 运行输出 `Hello, World!` |
| `screenshots/05_debug-u反汇编.png` | `debug -u` 反汇编，机器码与源码对照 |
| `screenshots/06_debug-e写入与运行.png` | `debug -e` 写代码、数据、验证并运行 |

---

## 8. 学习心得

第一次操作时，我在 MASM 和 LINK 第一次执行时没有在命令末尾加分号，结果连续出现 Object filename、Run File、List File、Libraries 等提示。虽然一路回车也能完成，但过程容易看漏默认值。加上分号后命令一次完成，输出也更干净。

使用 debug -u 时，我原本以为反汇编会只显示代码，实际从 0012 开始把 Hello, World! 的字节也解释成了 DEC AX、DB 65 等指令。这说明 DEBUG 只按地址逐字节解码，不会自动识别代码和数据的分界；看反汇编时必须结合入口地址和源程序判断范围。

debug -e 方式中最容易出错的是地址安排。代码从 0100 开始，数据必须放到不重叠的 0120；第一次如果不先确认代码长度，很容易把字符串写到指令上。用 PUSH CS 和 POP DS 让 DS 指向当前段，也是实际调试时才体会到的细节，否则 DX=0120 可能指向错误位置。

在 DEBUG 中执行时，g=0100 和 g 0100 的写法需要区分；前者同时设置 IP 再运行，后者只是设置临时断点。这个差别在课堂上不一定展开，但实际操作时如果写错，程序不会从预期位置开始。

这次实验没有出现复杂的逻辑错误，主要问题都集中在目录、命令格式、地址安排和 DEBUG 用法上。出现报错时先看错误码和行号，再检查当前目录、文件名和命令参数，比反复改代码更有效。

## 9. 提交文件

```text
hello.asm                 传统方式源代码
HELLO.EXE                 传统方式可执行文件
hw1_req.jpg               题目截图
hw1_实验报告.md            本报告
screenshots/              过程截图
```
