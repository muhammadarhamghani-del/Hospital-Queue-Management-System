; ============================================================================
;  Project    : Hospital Queue Management System (OPTIONAL IRVINE16 REFERENCE)
;  Course     : Computer Organization and Assembly Language (CS-226L)
;  University : Air University, Islamabad
;  Instructor : Wahab Ali
;  Section    : BS-CS 3C (BSCS-3-C)
;  Assembler  : Microsoft Macro Assembler (ml.exe /c /omf) + LINK16
;  Library    : Irvine16.inc / Irvine16.lib (16-bit Real-Mode DOS)
;
;  IMPORTANT COMPATIBILITY NOTE:
;    - This file uses Irvine16 (NOT Irvine32) and requires MASM + LINK16.
;    - emu8086's integrated assembler CANNOT link external .lib files such
;      as Irvine16.lib, and 64-bit Windows cannot run 16-bit DOS .EXE files
;      directly without DOSBox or an 8086 emulator.
;    - The PRIMARY instructor-approved emu8086 source (using pure 8086 +
;      DOS INT 21h with no external libraries) is located at:
;        ../Hospital_Queue_Management.asm
;
;  Build Command (Developer Command Prompt / VS x86 tools):
;    ml /nologo /c /omf /I C:\Irvine Hospital_Queue_Management_Irvine16.asm
;    C:\Irvine\link16 /nologo Hospital_Queue_Management_Irvine16.obj,,NUL,C:\Irvine\Irvine16.lib;
; ============================================================================

INCLUDE Irvine16.inc

MAX_SIZE  EQU 10
MAX_TOKEN EQU 99

.data
    ; --- Circular Queue Arrays ---
    emerg_queue     BYTE 10 DUP(0)
    normal_queue    BYTE 10 DUP(0)

    ; --- Queue Pointers and Counters ---
    emerg_head      BYTE 0
    emerg_rear      BYTE 0
    emerg_count     BYTE 0

    normal_head     BYTE 0
    normal_rear     BYTE 0
    normal_count    BYTE 0

    ; --- Token & Statistics ---
    next_token      BYTE 1
    issued_token    BYTE 0
    total_served    BYTE 0
    temp_index      BYTE 0

    ; --- Null-Terminated UI Strings (Irvine16 WriteString) ---
    banner_top      BYTE "==================================================", 0Dh, 0Ah
                    BYTE "      AIR UNIVERSITY - HOSPITAL QUEUE SYSTEM      ", 0Dh, 0Ah
                    BYTE "     CS-226L COAL Lab | 8086 + Irvine16 Ref       ", 0Dh, 0Ah
                    BYTE "==================================================", 0Dh, 0Ah, 0

    menu_text       BYTE 0Dh, 0Ah
                    BYTE "-------------------- MAIN MENU -------------------", 0Dh, 0Ah
                    BYTE "  1. Register Patient", 0Dh, 0Ah
                    BYTE "  2. Call Next Patient", 0Dh, 0Ah
                    BYTE "  3. View Waiting Queues", 0Dh, 0Ah
                    BYTE "  4. Exit", 0Dh, 0Ah
                    BYTE "--------------------------------------------------", 0Dh, 0Ah
                    BYTE "Enter your choice (1-4): ", 0

    reg_title       BYTE 0Dh, 0Ah, "--- PATIENT REGISTRATION ---", 0Dh, 0Ah, 0
    prompt_prio     BYTE "Select Priority [E = Emergency, N = Normal]: ", 0
    msg_inv_prio    BYTE 0Dh, 0Ah, "[ERROR] Invalid priority! Please enter E or N.", 0Dh, 0Ah, 0
    msg_reg_ok      BYTE 0Dh, 0Ah, "[SUCCESS] Patient registered!", 0Dh, 0Ah, 0
    msg_tok_label   BYTE "  Token Number : ", 0
    msg_prio_emerg  BYTE "  Priority     : EMERGENCY", 0Dh, 0Ah, 0
    msg_prio_norm   BYTE "  Priority     : NORMAL", 0Dh, 0Ah, 0
    msg_qcount_lbl  BYTE "  Queue Count  : ", 0
    msg_of_ten      BYTE " / 10", 0Dh, 0Ah, 0
    msg_front_lbl   BYTE "  FRONT Index  : ", 0
    msg_rear_lbl    BYTE "   REAR Index : ", 0

    msg_emerg_full  BYTE 0Dh, 0Ah, "[FULL] Emergency queue is full (10/10)! No token added.", 0Dh, 0Ah, 0
    msg_norm_full   BYTE 0Dh, 0Ah, "[FULL] Normal queue is full (10/10)! No token added.", 0Dh, 0Ah, 0
    msg_all_full    BYTE 0Dh, 0Ah, "[FULL] Both queues are full! No unique token available.", 0Dh, 0Ah, 0

    call_title      BYTE 0Dh, 0Ah, "--- CALL NEXT PATIENT ---", 0Dh, 0Ah, 0
    msg_now_serving BYTE "[NOW SERVING] Token #", 0
    msg_tag_emerg   BYTE "  [Priority: EMERGENCY]", 0Dh, 0Ah, 0
    msg_tag_norm    BYTE "  [Priority: NORMAL]", 0Dh, 0Ah, 0
    msg_no_patients BYTE "[INFO] No patients waiting.", 0Dh, 0Ah, 0
    msg_rem_lbl     BYTE "  Remaining in queue: ", 0

    view_title      BYTE 0Dh, 0Ah, "--- WAITING QUEUES (FIFO ORDER) ---", 0Dh, 0Ah, 0
    lbl_emerg_q     BYTE "Emergency Queue (Count: ", 0
    lbl_norm_q      BYTE "Normal Queue    (Count: ", 0
    lbl_q_mid       BYTE "/10 | F:", 0
    lbl_q_rear      BYTE " R:", 0
    lbl_q_end       BYTE "): ", 0
    msg_empty       BYTE "[Empty]", 0
    msg_space       BYTE " ", 0
    lbl_served      BYTE 0Dh, 0Ah, "Total Patients Served: ", 0

    msg_inv_choice  BYTE 0Dh, 0Ah, "[ERROR] Invalid choice! Please press 1, 2, 3, or 4.", 0Dh, 0Ah, 0
    msg_exit        BYTE 0Dh, 0Ah
                    BYTE "==================================================", 0Dh, 0Ah
                    BYTE "  Thank you for using Hospital Queue System.      ", 0Dh, 0Ah
                    BYTE "  Session ended cleanly.                          ", 0Dh, 0Ah
                    BYTE "==================================================", 0Dh, 0Ah, 0

.code
main PROC
    mov ax, @data
    mov ds, ax

MAIN_LOOP:
    call Clrscr
    mov edx, OFFSET banner_top
    call WriteString
    mov edx, OFFSET menu_text
    call WriteString

    call ReadChar               ; AL = char (no echo)
    call WriteChar              ; Echo pressed key
    call Crlf

    cmp al, '1'
    je DO_REGISTER
    cmp al, '2'
    je DO_CALL_NEXT
    cmp al, '3'
    je DO_VIEW_QUEUES
    cmp al, '4'
    je DO_EXIT

    mov edx, OFFSET msg_inv_choice
    call WriteString
    call WaitMsg
    jmp MAIN_LOOP

DO_REGISTER:
    call ADD_PATIENT
    call WaitMsg
    jmp MAIN_LOOP

DO_CALL_NEXT:
    call CALL_NEXT
    call WaitMsg
    jmp MAIN_LOOP

DO_VIEW_QUEUES:
    call SHOW_QUEUES
    call WaitMsg
    jmp MAIN_LOOP

DO_EXIT:
    mov edx, OFFSET msg_exit
    call WriteString
    exit
main ENDP

MOD_10 PROC
    push bx
    mov ah, 0
    mov bl, MAX_SIZE
    div bl
    mov al, ah
    pop bx
    ret
MOD_10 ENDP

IS_TOKEN_ACTIVE PROC
    push ax
    push cx
    push dx
    push si

    mov dl, al

    mov cl, emerg_count
    mov ch, 0
    cmp cx, 0
    je CHECK_NORM_DUP
    mov al, emerg_head
    mov temp_index, al
EMERG_DUP_LOOP:
    mov al, temp_index
    call MOD_10
    mov ah, 0
    mov si, ax
    cmp emerg_queue[si], dl
    je TOKEN_FOUND_DUP
    inc temp_index
    loop EMERG_DUP_LOOP

CHECK_NORM_DUP:
    mov cl, normal_count
    mov ch, 0
    cmp cx, 0
    je TOKEN_UNIQUE
    mov al, normal_head
    mov temp_index, al
NORM_DUP_LOOP:
    mov al, temp_index
    call MOD_10
    mov ah, 0
    mov si, ax
    cmp normal_queue[si], dl
    je TOKEN_FOUND_DUP
    inc temp_index
    loop NORM_DUP_LOOP

TOKEN_UNIQUE:
    clc
    jmp DUP_DONE
TOKEN_FOUND_DUP:
    stc
DUP_DONE:
    pop si
    pop dx
    pop cx
    pop ax
    ret
IS_TOKEN_ACTIVE ENDP

GET_NEXT_TOKEN PROC
    push bx
    push cx
    mov cx, MAX_TOKEN
TRY_TOKEN:
    mov al, next_token
    mov bl, al
    inc bl
    cmp bl, MAX_TOKEN + 1
    jbe SAVE_NEXT_TOK
    mov bl, 1
SAVE_NEXT_TOK:
    mov next_token, bl
    call IS_TOKEN_ACTIVE
    jnc GOT_UNIQUE
    loop TRY_TOKEN
    stc
    jmp TOK_EXIT
GOT_UNIQUE:
    clc
TOK_EXIT:
    pop cx
    pop bx
    ret
GET_NEXT_TOKEN ENDP

ADD_PATIENT PROC
    push ax
    push dx
    push si

    mov edx, OFFSET reg_title
    call WriteString
ASK_PRIORITY:
    mov edx, OFFSET prompt_prio
    call WriteString
    call ReadChar
    call WriteChar
    call Crlf

    cmp al, 'E'
    je REG_EMERGENCY
    cmp al, 'e'
    je REG_EMERGENCY
    cmp al, 'N'
    je REG_NORMAL
    cmp al, 'n'
    je REG_NORMAL

    mov edx, OFFSET msg_inv_prio
    call WriteString
    jmp ASK_PRIORITY

REG_EMERGENCY:
    cmp emerg_count, MAX_SIZE
    jb INSERT_EMERG
    mov edx, OFFSET msg_emerg_full
    call WriteString
    jmp ADD_DONE
INSERT_EMERG:
    call GET_NEXT_TOKEN
    jc NO_TOK
    mov issued_token, al
    mov al, emerg_head
    add al, emerg_count
    call MOD_10
    mov emerg_rear, al
    mov ah, 0
    mov si, ax
    mov al, issued_token
    mov emerg_queue[si], al
    inc emerg_count

    mov edx, OFFSET msg_reg_ok
    call WriteString
    mov edx, OFFSET msg_tok_label
    call WriteString
    movzx eax, issued_token
    call WriteDec
    call Crlf
    mov edx, OFFSET msg_prio_emerg
    call WriteString
    mov edx, OFFSET msg_qcount_lbl
    call WriteString
    movzx eax, emerg_count
    call WriteDec
    mov edx, OFFSET msg_of_ten
    call WriteString
    mov edx, OFFSET msg_front_lbl
    call WriteString
    movzx eax, emerg_head
    call WriteDec
    mov edx, OFFSET msg_rear_lbl
    call WriteString
    movzx eax, emerg_rear
    call WriteDec
    call Crlf
    jmp ADD_DONE

REG_NORMAL:
    cmp normal_count, MAX_SIZE
    jb INSERT_NORMAL
    mov edx, OFFSET msg_norm_full
    call WriteString
    jmp ADD_DONE
INSERT_NORMAL:
    call GET_NEXT_TOKEN
    jc NO_TOK
    mov issued_token, al
    mov al, normal_head
    add al, normal_count
    call MOD_10
    mov normal_rear, al
    mov ah, 0
    mov si, ax
    mov al, issued_token
    mov normal_queue[si], al
    inc normal_count

    mov edx, OFFSET msg_reg_ok
    call WriteString
    mov edx, OFFSET msg_tok_label
    call WriteString
    movzx eax, issued_token
    call WriteDec
    call Crlf
    mov edx, OFFSET msg_prio_norm
    call WriteString
    mov edx, OFFSET msg_qcount_lbl
    call WriteString
    movzx eax, normal_count
    call WriteDec
    mov edx, OFFSET msg_of_ten
    call WriteString
    mov edx, OFFSET msg_front_lbl
    call WriteString
    movzx eax, normal_head
    call WriteDec
    mov edx, OFFSET msg_rear_lbl
    call WriteString
    movzx eax, normal_rear
    call WriteDec
    call Crlf
    jmp ADD_DONE

NO_TOK:
    mov edx, OFFSET msg_all_full
    call WriteString
ADD_DONE:
    pop si
    pop dx
    pop ax
    ret
ADD_PATIENT ENDP

CALL_NEXT PROC
    push ax
    push bx
    push dx
    push si

    mov edx, OFFSET call_title
    call WriteString

    cmp emerg_count, 0
    ja SERVE_EMERG
    cmp normal_count, 0
    ja SERVE_NORM
    mov edx, OFFSET msg_no_patients
    call WriteString
    jmp CALL_DONE

SERVE_EMERG:
    mov al, emerg_head
    mov ah, 0
    mov si, ax
    mov bl, emerg_queue[si]
    mov emerg_queue[si], 0
    mov al, emerg_head
    inc al
    call MOD_10
    mov emerg_head, al
    dec emerg_count
    inc total_served

    mov edx, OFFSET msg_now_serving
    call WriteString
    movzx eax, bl
    call WriteDec
    mov edx, OFFSET msg_tag_emerg
    call WriteString
    mov edx, OFFSET msg_rem_lbl
    call WriteString
    movzx eax, emerg_count
    call WriteDec
    mov edx, OFFSET msg_of_ten
    call WriteString
    jmp CALL_DONE

SERVE_NORM:
    mov al, normal_head
    mov ah, 0
    mov si, ax
    mov bl, normal_queue[si]
    mov normal_queue[si], 0
    mov al, normal_head
    inc al
    call MOD_10
    mov normal_head, al
    dec normal_count
    inc total_served

    mov edx, OFFSET msg_now_serving
    call WriteString
    movzx eax, bl
    call WriteDec
    mov edx, OFFSET msg_tag_norm
    call WriteString
    mov edx, OFFSET msg_rem_lbl
    call WriteString
    movzx eax, normal_count
    call WriteDec
    mov edx, OFFSET msg_of_ten
    call WriteString

CALL_DONE:
    pop si
    pop dx
    pop bx
    pop ax
    ret
CALL_NEXT ENDP

SHOW_QUEUES PROC
    push ax
    push cx
    push dx
    push si

    mov edx, OFFSET view_title
    call WriteString

    ; Emergency Queue
    mov edx, OFFSET lbl_emerg_q
    call WriteString
    movzx eax, emerg_count
    call WriteDec
    mov edx, OFFSET lbl_q_mid
    call WriteString
    movzx eax, emerg_head
    call WriteDec
    mov edx, OFFSET lbl_q_rear
    call WriteString
    movzx eax, emerg_rear
    call WriteDec
    mov edx, OFFSET lbl_q_end
    call WriteString

    mov cl, emerg_count
    mov ch, 0
    cmp cx, 0
    je EMERG_EMPTY
    mov al, emerg_head
    mov temp_index, al
PRINT_E_LOOP:
    mov al, temp_index
    call MOD_10
    mov ah, 0
    mov si, ax
    movzx eax, emerg_queue[si]
    call WriteDec
    mov edx, OFFSET msg_space
    call WriteString
    inc temp_index
    loop PRINT_E_LOOP
    call Crlf
    jmp SHOW_NORM
EMERG_EMPTY:
    mov edx, OFFSET msg_empty
    call WriteString
    call Crlf

SHOW_NORM:
    mov edx, OFFSET lbl_norm_q
    call WriteString
    movzx eax, normal_count
    call WriteDec
    mov edx, OFFSET lbl_q_mid
    call WriteString
    movzx eax, normal_head
    call WriteDec
    mov edx, OFFSET lbl_q_rear
    call WriteString
    movzx eax, normal_rear
    call WriteDec
    mov edx, OFFSET lbl_q_end
    call WriteString

    mov cl, normal_count
    mov ch, 0
    cmp cx, 0
    je NORM_EMPTY
    mov al, normal_head
    mov temp_index, al
PRINT_N_LOOP:
    mov al, temp_index
    call MOD_10
    mov ah, 0
    mov si, ax
    movzx eax, normal_queue[si]
    call WriteDec
    mov edx, OFFSET msg_space
    call WriteString
    inc temp_index
    loop PRINT_N_LOOP
    call Crlf
    jmp SHOW_SUM
NORM_EMPTY:
    mov edx, OFFSET msg_empty
    call WriteString
    call Crlf

SHOW_SUM:
    mov edx, OFFSET lbl_served
    call WriteString
    movzx eax, total_served
    call WriteDec
    call Crlf

    pop si
    pop cx
    pop dx
    pop ax
    ret
SHOW_QUEUES ENDP

END main
