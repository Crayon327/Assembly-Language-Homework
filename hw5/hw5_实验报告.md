# 汇编语言课程作业 5：递归调用

## 1. 作业要求

- 求斐波那契数列 `F(n)=F(n-1)+F(n-2)`，且 `F(0)=0`、`F(1)=1`；
- 从键盘输入 `n`，范围 1～100；
- 输出第 n 个斐波那契数；
- 必须用递归实现；
- 过程中使用寄存器；
- 初始化栈空间，分析栈大小，避免 Stack Overflow；
- 用 DEBUG 单步跟踪，观察每次调用或返回时栈空间的变化；
- 用 C 语言实现，查看反汇编并加注释。

题目截图：

![作业要求](hw5_req.png)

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

## 3. 关键问题：F(100) 超出 64 位

`F(100)` 为：

```text
354224848179261915075
```

需要 69 个二进制位，16 位、32 位、64 位都存不下。程序使用 8 个 16 位字，共 128 位保存一个结果。

另一个问题是纯递归的调用次数。直接按定义计算 F(100)，调用次数约为：

```text
2 × F(101) - 1 ≈ 1.15 × 10^21
```

实际无法在有限时间内完成。因此程序保留递归形式，同时增加记忆化表：

- 仍然调用 `fib(n-1)` 和 `fib(n-2)`；
- 已经算过的 `F(k)` 直接返回缓存；
- 每个 F(k) 只计算一次。

---

## 4. 汇编程序结构

完整源码：

[fib_rec.asm](fib_rec.asm)

### 4.1 数据区

```asm
computed    DB 101 DUP(0)
fibtab      DW 808 DUP(0)
```

- `computed[n]` 标记 F(n) 是否已经计算；
- `fibtab` 每个元素 16 字节，即 8 个 16 位字，保存 128 位结果。

### 4.2 递归函数

核心逻辑：

```asm
fib PROC
    ...
    mov si, ax
    cmp byte ptr [computed+si], 0
    je fib_new
    jmp fib_done

fib_new:
    cmp ax, 1
    ja fib_recur

    ; n=0 或 n=1，清零后写入 0/1
    ...
    jmp fib_done

fib_recur:
    mov ax, [bp-2]
    dec ax
    call fib

    mov ax, [bp-2]
    sub ax, 2
    call fib

    ; 128 位加法
    mov cx, 8
    clc
fib_add:
    mov ax, [si]
    adc ax, [bx]
    mov [di], ax
    lea si, [si+2]
    lea bx, [bx+2]
    lea di, [di+2]
    loop fib_add
    ...
fib_done:
    pop di
    pop si
    pop cx
    pop bx
    mov sp, bp
    pop bp
    ret
fib ENDP
```

关键点：

- `AX` 传入口参数 n；
- `SI`、`DI` 用作缓存表指针；
- `BX` 用作第二个加数指针；
- `CX` 用于 8 个字的循环；
- `CF` 用于 128 位加法的进位；
- 递归仍然通过 `call fib` 完成。

### 4.3 栈帧大小

`fib` 的栈帧：

```text
[bp+2]   返回地址       2 B
[bp]     调用者的 BP    2 B
[bp-2]   本层的 n       2 B
[bp-4]   保存的 BX      2 B
[bp-6]   保存的 CX      2 B
[bp-8]   保存的 SI      2 B
[bp-10]  保存的 DI      2 B
```

每递归一层，`BP` 减少 14 字节。最大深度为 101 层：

```text
101 × 14 = 1414 B
```

程序使用 8192 字节栈空间：

```asm
STACK_SEG SEGMENT PARA STACK 'STACK'
    DW 4096 DUP(0)
STACK_TOP LABEL WORD
STACK_SEG ENDS
```

8192 字节远大于 1414 字节，不会 Stack Overflow。

---

## 5. 运行验证

汇编、链接：

```dos
masm fib_rec.asm;
link fib_rec.obj;
```

运行：

```dos
fib_rec
```

测试结果：

| n | 输出 |
|---:|---|
| 10 | 55 |
| 50 | 12586269025 |
| 100 | 354224848179261915075 |

![运行结果](screenshots/02_运行结果.png)

`n=50` 已经超过 32 位，`n=100` 超过 64 位，结果仍然正确，说明 128 位加法有效。

---

## 6. 调试过程

### 6.1 第一次汇编错误：短跳转超范围

第一次汇编出现：

```text
fib_rec.asm(169): error A2053: Jump out of range by 7 byte(s)
```

第 169 行是：

```asm
jne fib_done
```

`fib_done` 距离这里超过了短跳转的范围。改成：

```asm
je fib_new
jmp fib_done

fib_new:
```

未计算时跳到附近的 `fib_new`，已计算时用近跳转 `JMP fib_done` 返回。这样解决 A2053。

### 6.2 搜索函数地址出现两个结果

在 DEBUG 中搜索 `fib` 入口机器码时出现：

```text
076A:008E
076A:AC5C
```

用 `u 008E` 和 `u AC5C` 分别反汇编，确认 `008E` 才是真正的入口，`AC5C` 是误匹配。

搜索 `fib_done` 的收尾机器码也出现两个结果：

```text
076A:0133
076A:AD01
```

`0133` 才是真正的 `fib_done`。

### 6.3 `d` 命令写法问题

在 DEBUG 中使用：

```text
d ss:sp
d ss:sp L4
```

都报 `Error`。后来改用显式段地址和偏移：

```text
d 07F4:1FFE
d 07F4:1FF2
```

才能正常查看栈。DEBUG 的显示行首可能按 16 字节边界标成 `1FF0`，但实际从 `SP` 开始读即可。

### 6.4 栈变化记录

使用 `n=5` 跟踪，入口 `SP` 和函数体 `SP` 如下：

| 层 | 入口 SP | 函数体 SP |
|---|---:|---:|
| fib(5) | 1FFE | 1FF2 |
| fib(4) | 1FF0 | 1FE4 |
| fib(3) | 1FE2 | 1FD6 |
| fib(2) | 1FD4 | 1FC8 |
| fib(1) | 1FC6 | 1FBA |
| fib(0) | 1FC6 | 1FBA |

每进入一层，入口 `SP` 减少 14 字节；每返回一层，`SP` 增加 14 字节。`fib(1)` 和 `fib(0)` 的入口 `SP` 相同，说明它们是同一递归深度。

相关截图：

![fib(5) 入口](screenshots/04_fib5入口.png)

![fib(5) 栈帧](screenshots/07_最后两帧.png)

![fib(4) 入口](screenshots/08_fib4的入口.png)

![fib(4) 栈帧](screenshots/09_fib4栈帧.png)

![fib(1) 入口](screenshots/10_fib1入口.png)

![fib(1) 栈帧](screenshots/11_fib1栈帧.png)

![fib(1) 返回](screenshots/12_fib1返回.png)

![fib(0) 入口与结束](screenshots/13_fib0返回.png)

---

## 7. C 语言实现与反汇编

### 7.1 C 源码

完整源码：

[fib_rec.c](fib_rec.c)

核心部分：

```c
typedef struct {
    uint32_t w[4];
} u128;

static u128 memo[101];
static unsigned char done[101];

static __declspec(noinline) void fib(int n, u128 *out)
{
    if (done[n]) {
        *out = memo[n];
        return;
    }

    if (n <= 1) {
        memset(out, 0, sizeof(*out));
        out->w[0] = (uint32_t)n;
    } else {
        u128 a, b;
        fib(n - 1, &a);
        fib(n - 2, &b);
        u128_add(out, &a, &b);
    }

    memo[n] = *out;
    done[n] = 1;
}
```

### 7.2 反汇编

C 反汇编截图：

![C 反汇编](screenshots/14_C反汇编.png)

完整注释：

[VS反汇编_注释.txt](VS反汇编_注释.txt)

关键对应关系：

```asm
; fib(n - 1, &a)
mov         eax,dword ptr [n]
dec         eax
lea         rdx,[rbp+8]
mov         ecx,eax
call        fib

; fib(n - 2, &b)
mov         eax,dword ptr [n]
sub         eax,2
lea         rdx,[rbp+38h]
mov         ecx,eax
call        fib

; u128_add(out, &a, &b)
lea         r8,[rbp+38h]
lea         rdx,[rbp+8]
mov         rcx,qword ptr [out]
call        u128_add
```

要点：

- x64 下第一个参数 n 放在 `ecx`，第二个参数 out 放在 `rdx`；
- 两次 `call fib` 对应两行递归调用；
- 一个 128 位结果占 16 字节，所以 `memo[n] = *out` 使用 `rep movs` 复制 16 字节；
- `done[n]` 是递归出口的一部分，避免重复计算；
- `__CheckForDebuggerJustMyCode`、`__security_cookie`、`_RTC_CheckStackVars` 都是 Debug/运行库插入的检查。

---

## 8. 截图清单

| 文件 | 内容 |
|---|---|
| `screenshots/01_汇编与链接.png` | 汇编、链接成功 |
| `screenshots/02_运行结果.png` | F(10)、F(50)、F(100) 运行结果 |
| `screenshots/03_搜索入口机器码.png` | DEBUG 搜索 fib 入口 |
| `screenshots/04_fib5入口.png` | fib(5) 入口寄存器和栈 |
| `screenshots/05_前五帧栈.png` | fib(5) 序言单步 |
| `screenshots/06_中间五帧栈.png` | fib(5) 序言后半段 |
| `screenshots/07_最后两帧.png` | fib(5) 函数体栈帧 |
| `screenshots/08_fib4的入口.png` | fib(4) 入口 |
| `screenshots/09_fib4栈帧.png` | fib(4) 函数体栈帧 |
| `screenshots/10_fib1入口.png` | fib(1) 入口 |
| `screenshots/11_fib1栈帧.png` | fib(1) 函数体栈帧 |
| `screenshots/12_fib1返回.png` | fib(1) 返回，SP 增加 14 |
| `screenshots/13_fib0返回.png` | fib(0) 入口和 fib_done |
| `screenshots/14_C反汇编.png` | C 递归函数反汇编 |

---

## 9. 学习心得

这次最直接的问题是 A2053 Jump out of range。最初看到跳转目标只是 fib_done，以为距离不算远，实际汇编后短跳转只有有限范围，fib_done 已经超出。后来把条件跳转改成 JE 到一个很近的 fib_new，再用 JMP 跳到 fib_done，才通过汇编。这个问题说明汇编代码不是写完就能运行，跳转距离和指令布局也会影响结果。

在 DEBUG 里搜索 fib 入口时出现两个地址 008E 和 AC5C，搜索 fib_done 也出现 0133 和 AD01。起初不知道选哪个，后来用 u 分别反汇编，发现 008E 才是完整的函数序言，0133 才是收尾代码，另外两个只是字节碰巧相同。DEBUG 的 s 命令只按字节匹配，不会判断函数边界，所以搜索结果必须再确认。

查看栈时还遇到 d 命令报错。d ss:sp 和 d ss:sp L4 在这个 DEBUG 版本里都不能用，改成 d 07F4:1FFE 这样的显式段地址和偏移后才正常。显示行首有时标成 1FF0，但实际数据从 SP 指向的 1FF2 开始，读栈时要结合寄存器里的 SP 和 BP，不能只看行首地址。

栈数据本身验证了每层 14 字节的结论。fib(5) 入口是 1FFE，fib(4) 是 1FF0，fib(3) 是 1FE2，fib(2) 是 1FD4，fib(1) 是 1FC6，每次正好减少 14。fib(1) 返回后 SP 从 1FC6 回到 1FC8，说明 RET 后栈帧被正确释放。fib(0) 和 fib(1) 的入口 SP 相同，也符合它们处在同一递归深度。

C 反汇编让我看到递归在机器层的实现。两次 call fib 分别对应 fib(n-1) 和 fib(n-2)，参数 n 放在 ecx，out 指针放在 rdx，128 位结果用 rep movs 复制 16 字节。Debug 版本还插入了 JustMyCode、GS Cookie 和栈检查代码，阅读时必须把业务逻辑和调试代码分开。

## 10. 提交文件

```text
fib_rec.asm             递归斐波那契汇编源码
fib_rec.c               C 语言 128 位递归版本
FIB_REC.EXE             汇编可执行文件
VS反汇编.txt            原始反汇编
VS反汇编_注释.txt       带注释的反汇编
hw5_req.png             题目截图
hw5_实验报告.md         本报告
screenshots/            过程截图
```
