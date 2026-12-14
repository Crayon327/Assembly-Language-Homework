# 汇编语言课程作业 6：输出日历

## 1. 作业要求

- 输入年份 1900～2099 和月份 1～12；
- 输出对应月份的日历；
- 功能尽量封装为过程，过程中使用寄存器；
- 过程调用需要传递参数时，尝试使用寄存器、数据段或栈等不同方式，并比较优缺点；
- 使用至少两个代码段封装程序，注意段间跳转或调用；
- 代码量增加后，注意条件跳转或过程调用能否成功，理解短跳转、近跳转和远跳转的区别；
- 用 C 语言实现，查看反汇编并加注释。

题目截图：

![作业要求](hw6_req.png)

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

### 3.1 两个代码段

程序使用两个代码段：

| 代码段 | 内容 |
|---|---|
| `CODE1` | `MAIN`、`READ_DEC`、`PRINT_CRLF`、`PRINT_CALENDAR` |
| `CODE2` | `PRINT_NUM`、`DAYS_IN_MONTH`、`FIRST_WEEKDAY` |

`CODE1` 调用 `CODE2` 中的过程时使用：

```asm
CALL FAR PTR PRINT_NUM
CALL FAR PTR DAYS_IN_MONTH
CALL FAR PTR FIRST_WEEKDAY
```

被调用过程使用 `PROC FAR` 和 `RETF`，返回时恢复代码段。

### 3.2 参数传递

代码实际使用了三种方式：

- 寄存器：`BX` 传年份、`CX` 传月份，`AX` 返回天数或星期；
- 数据段：`YEAR`、`MONTH`、`DAYS`、`FIRST` 保存当前输入和计算结果；
- 栈：`PRINT_CALENDAR` 通过 `PUSH` 传入 `FIRST` 和 `DAYS`。

### 3.3 主要过程

- `READ_DEC`：读取一行十进制输入并转换成数值；
- `DAYS_IN_MONTH`：根据年份、月份返回天数，处理闰年；
- `FIRST_WEEKDAY`：计算本月第一天是星期几；
- `PRINT_NUM`：输出 AX 中的无符号十进制数；
- `PRINT_CALENDAR`：输出表头、前置空格和日期。

### 3.4 源码

完整源码：

[hw6.asm](hw6.asm)

核心调用：

```asm
MOV BX, [YEAR]
MOV CX, [MONTH]
CALL FAR PTR DAYS_IN_MONTH
MOV [DAYS], AX

MOV BX, [YEAR]
MOV CX, [MONTH]
CALL FAR PTR FIRST_WEEKDAY
MOV [FIRST], AX

PUSH [DAYS]
PUSH [FIRST]
CALL PRINT_CALENDAR
ADD SP, 4
```

---

## 4. 参数传递方式的比较

| 方式 | 优点 | 缺点 |
|---|---|---|
| 寄存器 | 速度快，指令短，直接参与运算 | 寄存器数量有限；过程容易改写调用者的寄存器；参数多时要先保存 |
| 数据段 | 参数位置固定，便于多个过程共享；不受寄存器数量限制 | 需要访问内存；全局变量耦合较强；递归或重入时容易互相覆盖 |
| 栈 | 参数个数灵活；支持嵌套和递归；不占用固定全局位置 | 需要压栈、取参数和清理栈；访问时要通过 BP 定位；出错时不易检查 |

本次代码中：

- 年份、月份、返回值用寄存器，适合数量少、调用频繁的过程；
- 当前年月和计算结果放在数据段，便于多个过程共享；
- `PRINT_CALENDAR` 的两个参数用栈传递，避免再占用固定数据单元。

---

## 5. 短跳转、近跳转和远跳转

- 短跳转：目标地址离当前指令很近，指令占用空间小；目标太远时汇编器会报跳转超范围。适合循环和条件分支。
- 近跳转：目标在同一代码段内，可覆盖的范围比短跳转大；不改变代码段，只改变段内执行位置。适合同一段内较远的标号。
- 远跳转：目标在另一个代码段，需要同时改变代码段和段内位置；可以跨段执行，但开销比近跳转大。

本次程序中：

- 循环内部的条件跳转多为短跳转或近跳转；
- `CODE1` 到 `CODE2` 的过程调用使用远调用，配合 `RETF` 返回；
- 当条件跳转目标变远时，汇编器可能报 A2053，需要调整代码布局或改成近跳转/无条件跳转组合。

---

## 6. 运行结果

### 6.1 2026 年 11 月

```text
2026  November
Su Mo Tu We Th Fr Sa
  1  2  3  4  5  6  7
  8  9 10 11 12 13 14
 15 16 17 18 19 20 21
 22 23 24 25 26 27 28
 29 30
```

截图：

![2026 年 11 月](screenshots/03_正确输入与输出.png)

### 6.2 2024 年 2 月

2024 年是闰年，2 月应有 29 天，没有 30 天。

![2024 年 2 月](screenshots/04_闰年2月输出.png)

---

## 7. 调试过程

### 7.1 `EXTRN`/`PUBLIC` 与同模块定义冲突

第一次汇编出现：

```text
A2023: Symbol already defined locally
A2073: Symbol is already external
A2015: Symbol already different kind: PRINT_NUM
A2000: Block nesting error
```

原因是在同一个源文件里既写了：

```asm
EXTRN PRINT_NUM:FAR, DAYS_IN_MONTH:FAR, FIRST_WEEKDAY:FAR
```

又在后面定义了同名过程，并写了：

```asm
PUBLIC PRINT_NUM, DAYS_IN_MONTH, FIRST_WEEKDAY
```

`EXTRN` 和 `PUBLIC` 主要用于多个独立目标模块。同一个模块内跨段调用时，直接使用 `CALL FAR PTR` 即可，不需要这两个声明。删除后汇编通过。

### 7.2 输入后不换行

使用 `INT 21H` 的 `AH=0AH` 输入功能时，按回车后不会自动换到下一行，月份提示会覆盖在年份输入行上。

在读取年份和月份后分别加入：

```asm
CALL PRINT_CRLF
```

换行后输入和日历标题的显示恢复正常。

### 7.3 反汇编起点错位

第一次保存的反汇编从 `printf("Invalid input!\n");` 附近开始，出现了：

```text
add al,ch
push rsp
?? ??????
```

这些不是正常的函数指令，而是起点没有对齐。重新从 `main` 开头截取后，`VS反汇编.txt` 中的指令恢复完整。

---

## 8. C 语言实现与反汇编

### 8.1 C 源码

完整源码：

[calendar.c](calendar.c)

主要函数：

- `is_leap`：判断闰年；
- `days_in_month`：返回月份天数；
- `first_weekday`：用 Zeller 公式计算本月第一天；
- `main`：输入年月、输出日历。

### 8.2 反汇编

原始反汇编：

[VS反汇编.txt](VS反汇编.txt)

带注释版：

[VS反汇编_注释.txt](VS反汇编_注释.txt)

关键对应关系：

```asm
; days = days_in_month(year, month);
mov         edx,dword ptr [month]
mov         ecx,dword ptr [year]
call        days_in_month

; first = first_weekday(year, month);
mov         edx,dword ptr [month]
mov         ecx,dword ptr [year]
call        first_weekday

; printf("%3d", day);
mov         edx,dword ptr [day]
lea         rcx,[string "%3d"]
call        printf
```

注释重点：

- 年份范围 1900～2099 对应反汇编中的 `76Ch`～`833h`；
- 月份范围 1～12 对应 `1`～`0Ch`；
- `days_in_month` 和 `first_weekday` 都用 `ecx`、`edx` 传参；
- 月份名称数组每个元素是 8 字节指针；
- 日历输出先打印 `first` 个三空格单元，再逐日打印 `%3d`；
- `column == 7` 时换行，最后不足 7 天时补换行。

---

## 9. 截图清单

| 文件 | 内容 |
|---|---|
| `screenshots/01_汇编、链接与运行.png` | 汇编、链接成功 |
| `screenshots/02_未换行输入.png` | 输入不换行时的异常界面 |
| `screenshots/03_正确输入与输出.png` | 2026 年 11 月日历 |
| `screenshots/04_闰年2月输出.png` | 2024 年 2 月日历 |

---

## 10. 学习心得

这次最耗时的问题不是日历算法，而是同一模块中的符号声明。看到 A2023、A2073、A2015 时，一开始以为 PRINT_NUM 等过程写错了，实际是 EXTRN 把符号声明成外部符号，后面又在同一个源文件里定义同名过程。删除 EXTRN 和 PUBLIC，直接用 CALL FAR PTR 调用后，汇编才通过。多个独立 ASM 文件才需要 EXTRN/PUBLIC，同一模块跨段调用不需要。

第二个问题是输入后没有换行。INT 21H 的 0AH 功能只负责读入一行，按回车后光标回到行首，不会自动下移，所以月份提示覆盖了年份那一行。加入 PRINT_CRLF 后显示才正常。这个现象在屏幕上很明显，但看代码时容易忽略，因为输入内容本身已经正确读入。

调试反汇编时还遇到起点错位。第一次保存的文本从 Invalid input 附近开始，出现 add al,ch、push rsp 和大量问号，完全无法对应 C 源码。重新从 main 开头截取后，指令才完整。反汇编窗口的起点很重要，不能随便在某个断点位置直接复制。

日历逻辑本身让我重新练习了双重输出控制。外层控制日期递增，内层用 column 记录当前列，满 7 列换行；前置空格由 first 决定。C 反汇编中可以看到 first 对应循环条件，day 对应 %3d 输出，column 对应是否换行的判断。这个结构和汇编版的 PRINT_CALENDAR 基本一致。

这次还体会到远调用的作用。CODE1 和 CODE2 分开后，普通近调用不能跨越代码段，必须使用 FAR 过程和 RETF 返回。短跳转、近跳转、远跳转的差别在报告中单独说明，没有在代码里展开机器码。

## 11. 提交文件

```text
hw6.asm                 汇编日历源码
HW6.EXE                 汇编可执行文件
calendar.c              C 语言日历源码
VS反汇编.txt            原始反汇编
VS反汇编_注释.txt        带注释的反汇编
hw6_req.png             题目截图
hw6_实验报告.md          本报告
screenshots/            过程截图
```
