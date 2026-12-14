STACK_SEG SEGMENT PARA STACK 'STACK'
    DW 4096 DUP(0)
STACK_TOP LABEL WORD
STACK_SEG ENDS

DATA SEGMENT PARA PUBLIC 'DATA'
    PROMPT_YEAR  DB 'Please input year (1900-2099): $'
    PROMPT_MONTH DB 'Please input month (1-12): $'
    ERR_MSG      DB 0DH,0AH,'Invalid input!',0DH,0AH,'$'
    HEADER       DB 'Su Mo Tu We Th Fr Sa',0DH,0AH,'$'

    MONTH_NAMES  DB 'January  $'
                 DB 'February $'
                 DB 'March    $'
                 DB 'April    $'
                 DB 'May      $'
                 DB 'June     $'
                 DB 'July     $'
                 DB 'August   $'
                 DB 'September$'
                 DB 'October  $'
                 DB 'November $'
                 DB 'December $'

    MONTH_DAYS   DB 31,28,31,30,31,30,31,31,30,31,30,31

    YEAR         DW 0
    MONTH        DW 0
    DAYS         DW 0
    FIRST        DW 0
    TMP          DW 0

    BUF          DB 6,0,6 DUP(0)
DATA ENDS

CODE1 SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CODE1, DS:DATA, SS:STACK_SEG

MAIN PROC
    MOV AX, DATA
    MOV DS, AX

    LEA DX, PROMPT_YEAR
    MOV AH, 09H
    INT 21H
    LEA DX, BUF
    CALL READ_DEC
    MOV [YEAR], AX
    CALL PRINT_CRLF

    LEA DX, PROMPT_MONTH
    MOV AH, 09H
    INT 21H
    LEA DX, BUF
    CALL READ_DEC
    MOV [MONTH], AX
    CALL PRINT_CRLF

    MOV AX, [YEAR]
    CMP AX, 1900
    JB BAD_INPUT
    CMP AX, 2099
    JA BAD_INPUT

    MOV AX, [MONTH]
    CMP AX, 1
    JB BAD_INPUT
    CMP AX, 12
    JA BAD_INPUT

    MOV BX, [YEAR]
    MOV CX, [MONTH]
    CALL FAR PTR DAYS_IN_MONTH
    MOV [DAYS], AX

    MOV BX, [YEAR]
    MOV CX, [MONTH]
    CALL FAR PTR FIRST_WEEKDAY
    MOV [FIRST], AX

    MOV AX, [YEAR]
    CALL FAR PTR PRINT_NUM

    MOV DL, ' '
    MOV AH, 02H
    INT 21H
    MOV DL, ' '
    MOV AH, 02H
    INT 21H

    MOV AX, [MONTH]
    DEC AX
    MOV BX, 10
    MUL BX
    LEA DX, MONTH_NAMES
    ADD DX, AX
    MOV AH, 09H
    INT 21H

    CALL PRINT_CRLF

    LEA DX, HEADER
    MOV AH, 09H
    INT 21H

    PUSH [DAYS]
    PUSH [FIRST]
    CALL PRINT_CALENDAR
    ADD SP, 4

    JMP EXIT

BAD_INPUT:
    LEA DX, ERR_MSG
    MOV AH, 09H
    INT 21H

EXIT:
    MOV AX, 4C00H
    INT 21H
MAIN ENDP

; ------------------------------------------------------------
; READ_DEC
;   input : DX -> DOS buffered input buffer
;   output: AX = decimal value
; ------------------------------------------------------------
READ_DEC PROC
    PUSH DX
    MOV AH, 0AH
    INT 21H
    POP DX

    MOV SI, DX
    MOV CL, [SI+1]
    MOV CH, 0
    JCXZ RD_ZERO

    ADD SI, 2
    XOR AX, AX

RD_LOOP:
    MOV BX, 10
    MUL BX
    MOV BL, [SI]
    SUB BL, '0'
    XOR BH, BH
    ADD AX, BX
    INC SI
    LOOP RD_LOOP
    RET

RD_ZERO:
    XOR AX, AX
    RET
READ_DEC ENDP

; ------------------------------------------------------------
; PRINT_CRLF
; ------------------------------------------------------------
PRINT_CRLF PROC
    MOV DL, 0DH
    MOV AH, 02H
    INT 21H
    MOV DL, 0AH
    MOV AH, 02H
    INT 21H
    RET
PRINT_CRLF ENDP

; ------------------------------------------------------------
; PRINT_CALENDAR
;   stack arguments:
;       [BP+4] = FIRST (0=Sunday)
;       [BP+6] = DAYS
; ------------------------------------------------------------
PRINT_CALENDAR PROC
    PUSH BP
    MOV BP, SP
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV CX, [BP+4]
    JCXZ PC_DAYS

PC_LEAD:
    MOV DL, ' '
    MOV AH, 02H
    INT 21H
    MOV DL, ' '
    INT 21H
    MOV DL, ' '
    INT 21H
    LOOP PC_LEAD

PC_DAYS:
    MOV SI, [BP+4]
    MOV BX, 1
    MOV CX, [BP+6]

PC_LOOP:
    CMP BX, 10
    JAE PC_TWO

    MOV DL, ' '
    MOV AH, 02H
    INT 21H
    MOV DL, ' '
    INT 21H
    MOV DL, BL
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    JMP PC_NEXT

PC_TWO:
    MOV DL, ' '
    MOV AH, 02H
    INT 21H
    MOV AX, BX
    CALL FAR PTR PRINT_NUM

PC_NEXT:
    INC SI
    CMP SI, 7
    JNE PC_NONL
    CALL PRINT_CRLF
    XOR SI, SI

PC_NONL:
    INC BX
    DEC CX
    JNZ PC_LOOP

    CMP SI, 0
    JE PC_DONE
    CALL PRINT_CRLF

PC_DONE:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    POP BP
    RET
PRINT_CALENDAR ENDP

CODE1 ENDS

CODE2 SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CODE2, DS:DATA, SS:STACK_SEG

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
; DAYS_IN_MONTH
;   input : BX = year, CX = month
;   output: AX = days
; ------------------------------------------------------------
DAYS_IN_MONTH PROC FAR
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    CMP CX, 2
    JE DM_FEB

    MOV SI, OFFSET MONTH_DAYS
    DEC CX
    ADD SI, CX
    MOV AL, [SI]
    XOR AH, AH
    JMP DM_DONE

DM_FEB:
    MOV WORD PTR [TMP], 28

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
    MOV WORD PTR [TMP], 29

DM_FEB_DONE:
    MOV AX, [TMP]

DM_DONE:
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
    MOV [TMP], AX

    MOV AX, SI
    XOR DX, DX
    MOV CX, 4
    DIV CX
    ADD [TMP], AX

    MOV AX, DI
    XOR DX, DX
    MOV CX, 4
    DIV CX
    ADD [TMP], AX

    MOV AX, DI
    MOV CX, 5
    MUL CX
    ADD [TMP], AX

    MOV AX, [TMP]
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
    RETF
FIRST_WEEKDAY ENDP

CODE2 ENDS

END MAIN
