; ============================================================
;  FIB_REC.ASM  ---  Recursive Fibonacci for DOS (16-bit)
;
;  Assembler : MASM 5.x / MASM 6.11
;  Linker    : LINK
;  Model     : small (one 64K code segment, one 64K data segment)
;
;  Features:
;    - keyboard input n (1..100)
;    - recursive calculation, with a memo table so that F(100)
;      does not need about 1.1e21 calls
;    - 8-word (128-bit) unsigned integer, enough for F(100)
;    - explicit stack segment of 8192 bytes (4096 words)
;
;  Build with MASM 6.11:
;      ml /c /Zi fib_rec.asm
;      link /CO fib_rec.obj;
;      fib_rec.exe
;
;  Build with MASM 5.x:
;      masm fib_rec;
;      link fib_rec;
;      fib_rec.exe
; ============================================================

.MODEL SMALL

; ------------------------------------------------------------
; 8 KB stack.  STACK_TOP is the first address above the stack.
; The loader would initialize SS:SP too, but main also does it
; explicitly so that requirement 5 is clearly demonstrated.
; ------------------------------------------------------------
STACK_SEG SEGMENT PARA STACK 'STACK'
    DW 4096 DUP(0)
STACK_TOP LABEL WORD
STACK_SEG ENDS

.DATA
    prompt      DB 'Input n (1-100): $'
    err_msg     DB 0Dh,0Ah,'Invalid input! n must be 1..100.',0Dh,0Ah,'$'
    out_msg     DB 0Dh,0Ah,'F(n) = $'
    crlf        DB 0Dh,0Ah,'$'

    ; DOS buffered keyboard input:
    ;   byte 0 = maximum characters (including CR)
    ;   byte 1 = actual characters (without CR)
    inbuf       DB 5, 0, 5 DUP(0)

    ten         DW 10
    digits      DB 32 DUP(0)

    n_value     DW 0

    ; memoization tables, one entry for each n = 0..100
    computed    DB 101 DUP(0)          ; 0 = not calculated, 1 = valid
    fibtab      DW 808 DUP(0)          ; 101 entries * 8 words (128 bits)

.CODE

; ============================================================
; main
; ============================================================
main PROC
    mov ax, @data
    mov ds, ax
    mov es, ax                      ; ES = DS, needed by STOSW

    ; Explicit stack initialization (8 KB).
    mov ax, STACK_SEG
    mov ss, ax
    mov sp, OFFSET STACK_TOP

input_again:
    lea dx, prompt
    mov ah, 09h
    int 21h

    lea dx, inbuf
    mov ah, 0Ah
    int 21h

    ; Convert the decimal string to a number in AX.
    mov cl, [inbuf+1]
    mov ch, 0
    jcxz bad_input
    cmp cx, 3                       ; at most 3 digits (100)
    ja bad_input

    lea si, [inbuf+2]
    xor ax, ax
parse_loop:
    mov bl, [si]
    cmp bl, '0'
    jb bad_input
    cmp bl, '9'
    ja bad_input
    sub bl, '0'
    xor bh, bh
    mov dx, 10
    mul dx                          ; DX:AX = AX * 10
    add ax, bx
    inc si
    loop parse_loop

    cmp ax, 1
    jb bad_input
    cmp ax, 100
    ja bad_input

    mov [n_value], ax
    call fib                        ; fib(n), result is in fibtab[n]

    lea dx, out_msg
    mov ah, 09h
    int 21h

    ; SI = &fibtab[n]
    mov bx, [n_value]
    mov cl, 4
    shl bx, cl                      ; n * 16
    lea si, [fibtab+bx]
    call print_u128

    lea dx, crlf
    mov ah, 09h
    int 21h
    jmp finish

bad_input:
    lea dx, err_msg
    mov ah, 09h
    int 21h
    jmp input_again

finish:
    mov ax, 4C00h
    int 21h
main ENDP

; ============================================================
; fib
;   input : AX = n (0..100)
;   output: fibtab[n] = F(n), computed[n] = 1
;
;   This is the ordinary definition
;       F(n) = F(n-1) + F(n-2)
;   but a memo table avoids recalculating the same value.
;   Without the table, F(100) would require about 1.1e21 calls.
; ============================================================
fib PROC
    push bp
    mov bp, sp
    sub sp, 2                       ; [bp-2] = saved n
    mov [bp-2], ax

    push bx
    push cx
    push si
    push di

    ; Make sure ES = DS (STOSW and [DI] use ES:DI).
    push ax
    mov ax, ds
    mov es, ax
    pop ax

    mov si, ax
    cmp byte ptr [computed+si], 0
    jne fib_done                    ; already calculated -> return

    cmp ax, 1
    ja fib_recur

    ; ---- base cases: n = 0 or n = 1 ----
    mov bx, ax
    mov cl, 4
    shl bx, cl                      ; n * 16
    lea di, [fibtab+bx]
    xor ax, ax
    mov cx, 8
    cld
    rep stosw                       ; clear 8 words (128 bits)

    mov bx, [bp-2]
    cmp bx, 1
    jne fib_base_flag
    mov cl, 4
    shl bx, cl
    mov word ptr [fibtab+bx], 1     ; F(1) = 1
fib_base_flag:
    mov bx, [bp-2]
    mov byte ptr [computed+bx], 1
    jmp fib_done

    ; ---- recursive case: n >= 2 ----
fib_recur:
    mov ax, [bp-2]
    dec ax
    call fib                        ; F(n-1)

    mov ax, [bp-2]
    sub ax, 2
    call fib                        ; F(n-2)

    ; DI = &fibtab[n]
    mov bx, [bp-2]
    mov cl, 4
    shl bx, cl
    lea di, [fibtab+bx]

    ; SI = &fibtab[n-1]
    mov bx, [bp-2]
    dec bx
    mov cl, 4
    shl bx, cl
    lea si, [fibtab+bx]

    ; BX = &fibtab[n-2]
    mov bx, [bp-2]
    sub bx, 2
    mov cl, 4
    shl bx, cl
    lea bx, [fibtab+bx]

    ; 128-bit addition: [DI] = [SI] + [BX]
    ; LEA does not affect CF, so the carry propagates through
    ; all eight words.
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

    mov bx, [bp-2]
    mov byte ptr [computed+bx], 1

fib_done:
    pop di
    pop si
    pop cx
    pop bx
    mov sp, bp
    pop bp
    ret
fib ENDP

; ============================================================
; print_u128
;   input : SI -> 8-word little-endian unsigned number
;   output: decimal text on screen
;
;   The number is destroyed (it is repeatedly divided by 10).
;   Each division produces one decimal digit, which is pushed on
;   the stack; the digits are popped in reverse order.
; ============================================================
print_u128 PROC
    mov ax, ds
    mov es, ax                      ; STOS/ [DI] use ES:DI
    mov di, OFFSET digits
    xor cx, cx                      ; CX = number of digits

p_div_loop:
    xor dx, dx                      ; remainder = 0
    mov bx, 14                      ; byte offset of the most significant word
p_div_word:
    mov ax, [si+bx]
    div word ptr [ten]              ; DX:AX / 10
    mov [si+bx], ax                 ; store quotient word
    sub bx, 2
    jns p_div_word                  ; repeat for words 7..0

    add dl, '0'
    push dx                         ; save this digit
    inc cx

    ; Is the quotient zero now?
    mov bx, 14
p_test:
    cmp word ptr [si+bx], 0
    jne p_div_loop
    sub bx, 2
    jns p_test

    ; Pop digits: most significant digit comes out first.
p_pop:
    pop ax
    mov [di], al
    inc di
    loop p_pop
    mov byte ptr [di], '$'

    lea dx, digits
    mov ah, 09h
    int 21h
    ret
print_u128 ENDP

END main
