IO_CODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:IO_CODE

    PUBLIC PRINT_NUM, PRINT_CRLF

; ------------------------------------------------------------
; PRINT_NUM
;   input : AX = unsigned number
; ------------------------------------------------------------
PRINT_NUM PROC FAR
    PUSH BX
    PUSH CX
    PUSH DX

    XOR CX, CX
    MOV BX, 10

PN_DIV:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE PN_DIV

PN_OUT:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP PN_OUT

    POP DX
    POP CX
    POP BX
    RETF
PRINT_NUM ENDP

; ------------------------------------------------------------
; PRINT_CRLF
; ------------------------------------------------------------
PRINT_CRLF PROC FAR
    MOV DL, 0DH
    MOV AH, 02H
    INT 21H
    MOV DL, 0AH
    MOV AH, 02H
    INT 21H
    RETF
PRINT_CRLF ENDP

IO_CODE ENDS
END
