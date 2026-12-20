; ============================================================================
;  Project    : Hospital Queue Management System (IRVINE32 WINDOWS CONSOLE)
;  Course     : Computer Organization and Assembly Language (CS-226L)
;  University : Air University, Islamabad
;  Instructor : Wahab Ali
;  Section    : BS-CS 3C (BSCS-3-C)
;  Assembler  : Microsoft Macro Assembler (ml.exe /c /coff) + LINK
;  Library    : Irvine32.inc / Irvine32.lib (32-bit Win32 Console)
;
;  PURPOSE OF THIS BUILD:
;    - Runs natively on 64-bit Windows using C:\Irvine\run_irvine32.bat.
;    - Implements the EXACT same circular queue logic, unique token
;      generation (1-99), Emergency priority dispatch, FIFO ordering,
;      menu interface, and error handling as Hospital_Queue_Management.asm.
;    - Used to execute real end-to-end tests T1-T8 and capture genuine
;      runtime console output screenshots.
;    - Note: For emu8086 (16-bit 8086, proposal-approved simulator), use:
;        ../Hospital_Queue_Management.asm
;
;  Build & Run:
;    C:\Irvine\run_irvine32.bat Hospital_Queue_Management_Irvine32.asm
; ============================================================================

INCLUDE Irvine32.inc

MAX_SIZE  EQU 10
MAX_TOKEN EQU 99

.data
    ; --- Circular Queue Arrays (10 bytes each) ---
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

    ; --- Input Buffer (ReadString supports both interactive & scripted runs) ---
    input_buf       BYTE 16 DUP(0)
    input_len       DWORD 0

    ; --- UI Strings (null-terminated for Irvine32 WriteString) ---
    banner_top      BYTE "==================================================", 0Dh, 0Ah
                    BYTE "      AIR UNIVERSITY - HOSPITAL QUEUE SYSTEM      ", 0Dh, 0Ah
                    BYTE "        CS-226L COAL Lab | Irvine32 Build         ", 0Dh, 0Ah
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

    msg_inv_choice  BYTE 0Dh, 0Ah, "[ERROR] Invalid choice! Please enter 1, 2, 3, or 4.", 0Dh, 0Ah, 0
    msg_exit        BYTE 0Dh, 0Ah
                    BYTE "==================================================", 0Dh, 0Ah
                    BYTE "  Thank you for using Hospital Queue System.      ", 0Dh, 0Ah
                    BYTE "  Session ended cleanly.                          ", 0Dh, 0Ah
                    BYTE "==================================================", 0Dh, 0Ah, 0

.code
; ============================================================================
;  main - Program Entry Point & Main Menu Loop (Irvine32)
; ============================================================================
main PROC
    mov edx, OFFSET banner_top
    call WriteString

MAIN_LOOP:
    mov edx, OFFSET menu_text
    call WriteString

    ; Read menu choice line via Irvine32 ReadString
    mov edx, OFFSET input_buf
    mov ecx, SIZEOF input_buf - 1
    call ReadString
    mov input_len, eax

    cmp eax, 1                  ; Must be exactly 1 character
    jne INVALID_CHOICE

    mov al, input_buf[0]
    cmp al, '1'
    je DO_REGISTER
    cmp al, '2'
    je DO_CALL_NEXT
    cmp al, '3'
    je DO_VIEW_QUEUES
    cmp al, '4'
    je DO_EXIT

INVALID_CHOICE:
    mov edx, OFFSET msg_inv_choice
    call WriteString
    jmp MAIN_LOOP

DO_REGISTER:
    call ADD_PATIENT
    jmp MAIN_LOOP

DO_CALL_NEXT:
    call CALL_NEXT
    jmp MAIN_LOOP

DO_VIEW_QUEUES:
    call SHOW_QUEUES
    jmp MAIN_LOOP

DO_EXIT:
    mov edx, OFFSET msg_exit
    call WriteString
    exit
main ENDP

; ============================================================================
;  MOD_10 - Computes AL = AL mod 10 (circular index wrap-around 0..9)
; ============================================================================
MOD_10 PROC
    push ebx
    mov ah, 0
    mov bl, MAX_SIZE
    div bl                      ; AH = remainder (0..9)
    mov al, ah
    pop ebx
    ret
MOD_10 ENDP

; ============================================================================
;  IS_TOKEN_ACTIVE - Checks if candidate token in AL is waiting in either queue
;  Output: CF = 1 if duplicate, CF = 0 if unique
; ============================================================================
IS_TOKEN_ACTIVE PROC
    push eax
    push ecx
    push edx
    push esi

    mov dl, al

    ; Check Emergency Queue
    movzx ecx, emerg_count
    cmp ecx, 0
    je CHECK_NORM_DUP
    mov al, emerg_head
    mov temp_index, al
EMERG_DUP_LOOP:
    mov al, temp_index
    call MOD_10
    movzx esi, al
    cmp emerg_queue[esi], dl
    je TOKEN_FOUND_DUP
    inc temp_index
    loop EMERG_DUP_LOOP

CHECK_NORM_DUP:
    movzx ecx, normal_count
    cmp ecx, 0
    je TOKEN_UNIQUE
    mov al, normal_head
    mov temp_index, al
NORM_DUP_LOOP:
    mov al, temp_index
    call MOD_10
    movzx esi, al
    cmp normal_queue[esi], dl
    je TOKEN_FOUND_DUP
    inc temp_index
    loop NORM_DUP_LOOP

TOKEN_UNIQUE:
    clc
    jmp DUP_DONE
TOKEN_FOUND_DUP:
    stc
DUP_DONE:
    pop esi
    pop edx
    pop ecx
    pop eax
    ret
IS_TOKEN_ACTIVE ENDP

; ============================================================================
;  GET_NEXT_TOKEN - Generates unique token in 1..99
;  Output: AL = token, CF = 1 if none available
; ============================================================================
GET_NEXT_TOKEN PROC
    push ebx
    push ecx

    mov ecx, MAX_TOKEN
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
    pop ecx
    pop ebx
    ret
GET_NEXT_TOKEN ENDP

; ============================================================================
;  ADD_PATIENT - Registers patient in Emergency or Normal circular queue
; ============================================================================
ADD_PATIENT PROC
    push eax
    push ecx
    push edx
    push esi

    mov edx, OFFSET reg_title
    call WriteString

ASK_PRIORITY:
    mov edx, OFFSET prompt_prio
    call WriteString
    mov edx, OFFSET input_buf
    mov ecx, SIZEOF input_buf - 1
    call ReadString
    cmp eax, 1
    jne BAD_PRIORITY

    mov al, input_buf[0]
    cmp al, 'E'
    je REG_EMERGENCY
    cmp al, 'e'
    je REG_EMERGENCY
    cmp al, 'N'
    je REG_NORMAL
    cmp al, 'n'
    je REG_NORMAL

BAD_PRIORITY:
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
    movzx esi, al
    mov al, issued_token
    mov emerg_queue[esi], al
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
    movzx esi, al
    mov al, issued_token
    mov normal_queue[esi], al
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
    pop esi
    pop edx
    pop ecx
    pop eax
    ret
ADD_PATIENT ENDP

; ============================================================================
;  CALL_NEXT - Emergency Priority Dispatch -> Normal FIFO -> Empty Check
; ============================================================================
CALL_NEXT PROC
    push eax
    push ebx
    push edx
    push esi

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
    movzx esi, emerg_head
    mov bl, emerg_queue[esi]
    mov emerg_queue[esi], 0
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
    movzx esi, normal_head
    mov bl, normal_queue[esi]
    mov normal_queue[esi], 0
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
    pop esi
    pop edx
    pop ebx
    pop eax
    ret
CALL_NEXT ENDP

; ============================================================================
;  SHOW_QUEUES - Displays both queues in FIFO order with counts & F/R indices
; ============================================================================
SHOW_QUEUES PROC
    push eax
    push ecx
    push edx
    push esi

    mov edx, OFFSET view_title
    call WriteString

    ; --- Emergency Queue ---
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

    movzx ecx, emerg_count
    cmp ecx, 0
    je EMERG_EMPTY
    mov al, emerg_head
    mov temp_index, al
PRINT_E_LOOP:
    mov al, temp_index
    call MOD_10
    movzx esi, al
    movzx eax, emerg_queue[esi]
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

    movzx ecx, normal_count
    cmp ecx, 0
    je NORM_EMPTY
    mov al, normal_head
    mov temp_index, al
PRINT_N_LOOP:
    mov al, temp_index
    call MOD_10
    movzx esi, al
    movzx eax, normal_queue[esi]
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

    pop esi
    pop ecx
    pop edx
    pop eax
    ret
SHOW_QUEUES ENDP

END main
