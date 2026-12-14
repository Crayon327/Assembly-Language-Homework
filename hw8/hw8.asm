; ============================================================
; HW8.ASM  ---  Salary table (Wang Shuang course design 1)
; ============================================================

STACK_SEG SEGMENT PARA STACK 'STACK'
    DW 4096 DUP(0)
STACK_SEG ENDS

DATA SEGMENT
    YEARS DB '1975','1976','1977','1978','1979','1980','1981'
          DB '1982','1983','1984','1985','1986','1987'
          DB '1988','1989','1990','1991','1992','1993'
          DB '1994','1995'

    INCOMES DD 16,22,382,1356,2390,8000,16000,24486,50065
             DD 97479,140417,197514,345980,590827,803530
             DD 1183000,1843000,2759000,3753000,4649000,5937000

    EMPLOYEES DW 3,7,9,13,28,38,130,220,476,778,1001,1442
              DW 2258,2793,4037,5635,8226,11542,14430,15257,17800

    HEADER DB 'YEAR',09H,'INCOME',09H,'EMP',09H,'PERCAP',0DH,0AH,'$'
DATA ENDS

TABLE SEGMENT
    TB DB 21 DUP('year summ ne ?? ')
TABLE ENDS

CODE SEGMENT
    ASSUME CS:CODE, DS:DATA, ES:TABLE

START:
    MOV AX, DATA
    MOV DS, AX
    MOV AX, TABLE
    MOV ES, AX

    MOV BX, 0
    MOV SI, 0
    MOV DI, 0
    MOV CX, 21

FILL_LOOP:
    MOV AX, DS:[BX]
    MOV ES:[DI], AX
    MOV AX, DS:[BX+2]
    MOV ES:[DI+2], AX

    MOV AX, DS:[BX+84]
    MOV DX, DS:[BX+86]
    MOV ES:[DI+5], AX
    MOV ES:[DI+7], DX

    MOV AX, DS:[SI+168]
    MOV ES:[DI+10], AX

    MOV AX, ES:[DI+5]
    MOV DX, ES:[DI+7]
    DIV WORD PTR ES:[DI+10]
    MOV ES:[DI+13], AX

    MOV AL, ' '
    MOV ES:[DI+4], AL
    MOV ES:[DI+9], AL
    MOV ES:[DI+12], AL
    MOV ES:[DI+15], AL

    ADD BX, 4
    ADD SI, 2
    ADD DI, 16
    LOOP FILL_LOOP

    LEA DX, HEADER
    MOV AH, 09H
    INT 21H

    MOV AX, TABLE
    MOV DS, AX

    MOV DI, 0
    MOV BP, 21

ROW_LOOP:
    MOV SI, DI
    MOV BX, 4

YEAR_CHARS:
    MOV DL, DS:[SI]
    MOV AH, 02H
    INT 21H
    INC SI
    DEC BX
    JNZ YEAR_CHARS

    MOV DL, 09H
    MOV AH, 02H
    INT 21H

    MOV AX, DS:[DI+5]
    MOV DX, DS:[DI+7]
    CALL PRINT_DWORD

    MOV DL, 09H
    MOV AH, 02H
    INT 21H

    MOV AX, DS:[DI+10]
    CALL PRINT_WORD

    MOV DL, 09H
    MOV AH, 02H
    INT 21H

    MOV AX, DS:[DI+13]
    CALL PRINT_WORD

    MOV DL, 0DH
    MOV AH, 02H
    INT 21H
    MOV DL, 0AH
    MOV AH, 02H
    INT 21H

    ADD DI, 16
    DEC BP
    JNZ ROW_LOOP

    MOV AX, 4C00H
    INT 21H

; ------------------------------------------------------------
; PRINT_DWORD
;   input : DX:AX = unsigned 32-bit number
; ------------------------------------------------------------
PRINT_DWORD PROC
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    XOR SI, SI

PD_LOOP:
    MOV CX, 10
    CALL DIVDW
    ADD CX, 30H
    PUSH CX
    INC SI

    CMP DX, 0
    JNE PD_LOOP
    CMP AX, 0
    JNE PD_LOOP

PD_OUT:
    POP DX
    MOV AH, 02H
    INT 21H
    DEC SI
    JNZ PD_OUT

    POP SI
    POP DX
    POP CX
    POP BX
    RET
PRINT_DWORD ENDP

; ------------------------------------------------------------
; PRINT_WORD
;   input : AX = unsigned 16-bit number
; ------------------------------------------------------------
PRINT_WORD PROC
    PUSH BX
    PUSH CX
    PUSH DX

    XOR CX, CX
    MOV BX, 10

PW_DIV:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE PW_DIV

PW_OUT:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP PW_OUT

    POP DX
    POP CX
    POP BX
    RET
PRINT_WORD ENDP

; ------------------------------------------------------------
; DIVDW
;   input : DX:AX = dividend, CX = divisor
;   output: DX:AX = quotient,  CX = remainder
; ------------------------------------------------------------
DIVDW PROC
    PUSH BX
    PUSH AX

    MOV AX, DX
    XOR DX, DX
    DIV CX
    MOV BX, AX

    POP AX
    DIV CX

    PUSH DX
    MOV DX, BX
    POP CX

    POP BX
    RET
DIVDW ENDP

CODE ENDS
END START
