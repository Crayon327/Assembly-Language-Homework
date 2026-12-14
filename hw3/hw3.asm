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