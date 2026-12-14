INCLUDE hw7_mac.inc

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

    YEAR         DW 0
    MONTH        DW 0
    DAYS         DW 0
    FIRST        DW 0

    BUF          DB 6,0,6 DUP(0)
DATA ENDS

MAIN_CODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:MAIN_CODE, DS:DATA, SS:STACK_SEG

    EXTRN DAYS_IN_MONTH:FAR, FIRST_WEEKDAY:FAR
    EXTRN PRINT_NUM:FAR, PRINT_CRLF:FAR

MAIN PROC
    MOV AX, DATA
    MOV DS, AX

    PRINT_STR PROMPT_YEAR
    LEA DX, BUF
    CALL READ_DEC
    MOV [YEAR], AX
    NEWLINE

    PRINT_STR PROMPT_MONTH
    LEA DX, BUF
    CALL READ_DEC
    MOV [MONTH], AX
    NEWLINE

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

    NEWLINE
    PRINT_STR HEADER

    MOV AX, [DAYS]
    PUSH AX

    MOV AX, [FIRST]
    PUSH AX

    CALL PRINT_CALENDAR
    ADD SP, 4

    JMP EXIT

BAD_INPUT:
    PRINT_STR ERR_MSG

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
; PRINT_CALENDAR
;   stack arguments:
;       [BP+4] = FIRST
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
    CALL FAR PTR PRINT_CRLF
    XOR SI, SI

PC_NONL:
    INC BX
    DEC CX
    JNZ PC_LOOP

    CMP SI, 0
    JE PC_DONE
    CALL FAR PTR PRINT_CRLF

PC_DONE:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    POP BP
    RET
PRINT_CALENDAR ENDP

MAIN_CODE ENDS
END MAIN
