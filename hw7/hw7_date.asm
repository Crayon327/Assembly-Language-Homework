DATE_CODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:DATE_CODE

    PUBLIC DAYS_IN_MONTH, FIRST_WEEKDAY

; ------------------------------------------------------------
; DAYS_IN_MONTH
;   input : BX = year, CX = month
;   output: AX = days
; ------------------------------------------------------------
DAYS_IN_MONTH PROC FAR
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    CMP CX, 2
    JE DM_FEB

    CMP CX, 4
    JE DM_30
    CMP CX, 6
    JE DM_30
    CMP CX, 9
    JE DM_30
    CMP CX, 11
    JE DM_30

    MOV AX, 31
    JMP DM_DONE

DM_30:
    MOV AX, 30
    JMP DM_DONE

DM_FEB:
    MOV DI, 28

    MOV AX, BX
    XOR DX, DX
    MOV SI, 4
    DIV SI
    CMP DX, 0
    JNE DM_FEB_DONE

    MOV AX, BX
    XOR DX, DX
    MOV SI, 100
    DIV SI
    CMP DX, 0
    JNE DM_LEAP

    MOV AX, BX
    XOR DX, DX
    MOV SI, 400
    DIV SI
    CMP DX, 0
    JNE DM_FEB_DONE

DM_LEAP:
    MOV DI, 29

DM_FEB_DONE:
    MOV AX, DI

DM_DONE:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    RETF
DAYS_IN_MONTH ENDP

; ------------------------------------------------------------
; FIRST_WEEKDAY
;   input : BX = year, CX = month
;   output: AX = weekday, 0=Sunday ... 6=Saturday
;
;   Zeller's congruence, day = 1.
; ------------------------------------------------------------
FIRST_WEEKDAY PROC FAR
    PUSH BP
    MOV BP, SP
    SUB SP, 2

    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV AX, CX
    CMP AX, 3
    JGE FW_MONTH_OK
    ADD CX, 12
    DEC BX

FW_MONTH_OK:
    MOV AX, BX
    XOR DX, DX
    MOV BX, 100
    DIV BX
    MOV DI, AX
    MOV SI, DX

    MOV AX, CX
    INC AX
    MOV DX, 13
    MUL DX
    XOR DX, DX
    MOV BX, 5
    DIV BX
    MOV BX, AX

    MOV AX, 1
    ADD AX, BX
    ADD AX, SI
    MOV [BP-2], AX

    MOV AX, SI
    XOR DX, DX
    MOV CX, 4
    DIV CX
    ADD [BP-2], AX

    MOV AX, DI
    XOR DX, DX
    MOV CX, 4
    DIV CX
    ADD [BP-2], AX

    MOV AX, DI
    MOV CX, 5
    MUL CX
    ADD [BP-2], AX

    MOV AX, [BP-2]
    XOR DX, DX
    MOV CX, 7
    DIV CX
    MOV AX, DX

    ADD AX, 6
    XOR DX, DX
    MOV CX, 7
    DIV CX
    MOV AX, DX

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX

    MOV SP, BP
    POP BP
    RETF
FIRST_WEEKDAY ENDP

DATE_CODE ENDS
END
