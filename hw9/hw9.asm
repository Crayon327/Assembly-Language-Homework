; ============================================================
; HW9.ASM  ---  Rewrite INTO (INT 4) overflow handler
;
; Install a custom INT 4 vector, trigger signed overflow with
; 7FFFH + 1, then execute INTO.  No JO/JNO is used.
; ============================================================

.MODEL SMALL
.STACK 100H

.CODE
MAIN PROC
    MOV AX, CS
    MOV DS, AX

    ; Install handler at INT 4 vector using INT 21H AH=25H
    LEA DX, HANDLER
    MOV AX, 2504H
    INT 21H

    ; 7FFFH + 1 = 8000H: signed overflow, OF=1
    MOV AX, 7FFFH
    ADD AX, 1

    ; Trigger INT 4 without JO/JNO logic
    INTO

    MOV AX, 4C00H
    INT 21H
MAIN ENDP

HANDLER PROC FAR
    PUSH AX
    PUSH DX
    PUSH DS

    MOV AX, CS
    MOV DS, AX
    LEA DX, MSG
    MOV AH, 09H
    INT 21H

    POP DS
    POP DX
    POP AX
    IRET
HANDLER ENDP

MSG DB 0DH,0AH,'Overflow detected!',0DH,0AH,'$'

END MAIN
