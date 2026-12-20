; ============================================================================
;  Project    : Hospital Queue Management System
;  Course     : Computer Organization and Assembly Language (CS-226L)
;  University : Air University, Islamabad
;  Instructor : Wahab Ali
;  Section    : BS-CS 3C (BSCS-3-C)
;  Simulator  : emu8086 v4.08 (16-bit 8086, DOS Interrupts INT 21h)
;  Language   : 8086 Assembly Language
;
;  Team Members:
;    1. Muhammad Arham Ghani  (2501270) - Queue logic & priority (CALL_NEXT)
;    2. Mubeen Amjad          (2501261) - Registration & validation (ADD_PATIENT)
;    3. Sharjeel Ahmed        (2501234) - Menu & display (MAIN, PRINT_STR, PRINT_NUM)
;    4. Aymal Khan Niazi      (2501231) - Errors, SHOW_QUEUES, circular indexing, testing
;
;  NOTE ON IRVINE LIBRARY COMPATIBILITY:
;    Irvine32 (Win32) is incompatible with 16-bit 8086 / emu8086.
;    Irvine16 requires MASM + LINK16 external .lib linking, which emu8086's
;    integrated assembler does not support. Per the approved proposal
;    (Section 6: "no external libraries", DOS interrupts INT 21h), this
;    primary source uses pure 8086 + INT 21h procedures modeled cleanly
;    for direct assembly and execution inside emu8086.
;    An optional Irvine16 MASM reference version is provided separately in:
;      01_Source_Code/Optional_Irvine16_Reference/
; ============================================================================

.MODEL SMALL
.STACK 100h

.DATA
    ; --- Constants ---
    MAX_SIZE        EQU 10          ; Maximum patients per circular queue
    MAX_TOKEN       EQU 99          ; Token numbers wrap from 99 back to 1

    ; --- Circular Queue Arrays (10 bytes each) ---
    emerg_queue     DB 10 DUP(0)    ; Waiting Emergency patient tokens
    normal_queue    DB 10 DUP(0)    ; Waiting Normal patient tokens

    ; --- Circular Queue Pointers and Counters ---
    emerg_head      DB 0            ; FRONT index of Emergency queue (0-9)
    emerg_rear      DB 0            ; REAR index (next insert pos, 0-9)
    emerg_count     DB 0            ; Active Emergency patient count (0-10)

    normal_head     DB 0            ; FRONT index of Normal queue (0-9)
    normal_rear     DB 0            ; REAR index (next insert pos, 0-9)
    normal_count    DB 0            ; Active Normal patient count (0-10)

    ; --- Token & Statistics ---
    next_token      DB 1            ; Next candidate token number (1-99)
    issued_token    DB 0            ; Most recently issued token
    total_served    DB 0            ; Total patients called/served
    temp_count      DB 0            ; Scratch variable for loop iteration
    temp_index      DB 0            ; Scratch variable for circular index

    ; --- Formatting / UI Strings ($-terminated for INT 21h, AH=09h) ---
    newline         DB 0Dh, 0Ah, '$'

    banner_top      DB '==================================================', 0Dh, 0Ah
                    DB '      AIR UNIVERSITY - HOSPITAL QUEUE SYSTEM      ', 0Dh, 0Ah
                    DB '           CS-226L COAL Lab | 8086 ASM            ', 0Dh, 0Ah
                    DB '==================================================', 0Dh, 0Ah, '$'

    menu_text       DB 0Dh, 0Ah
                    DB '-------------------- MAIN MENU -------------------', 0Dh, 0Ah
                    DB '  1. Register Patient', 0Dh, 0Ah
                    DB '  2. Call Next Patient', 0Dh, 0Ah
                    DB '  3. View Waiting Queues', 0Dh, 0Ah
                    DB '  4. Exit', 0Dh, 0Ah
                    DB '--------------------------------------------------', 0Dh, 0Ah
                    DB 'Enter your choice (1-4): $'

    ; --- Registration Strings ---
    reg_title       DB 0Dh, 0Ah, '--- PATIENT REGISTRATION ---', 0Dh, 0Ah, '$'
    prompt_prio     DB 'Select Priority [E = Emergency, N = Normal]: $'
    msg_inv_prio    DB 0Dh, 0Ah, '[ERROR] Invalid priority! Please enter E or N.', 0Dh, 0Ah, '$'
    msg_reg_ok      DB 0Dh, 0Ah, '[SUCCESS] Patient registered!', 0Dh, 0Ah, '$'
    msg_tok_label   DB '  Token Number : $'
    msg_prio_emerg  DB '  Priority     : EMERGENCY', 0Dh, 0Ah, '$'
    msg_prio_norm   DB '  Priority     : NORMAL', 0Dh, 0Ah, '$'
    msg_qcount_lbl  DB '  Queue Count  : $'
    msg_of_ten      DB ' / 10', 0Dh, 0Ah, '$'
    msg_front_lbl   DB '  FRONT Index  : $'
    msg_rear_lbl    DB '   REAR Index : $'

    msg_emerg_full  DB 0Dh, 0Ah, '[FULL] Emergency queue is full (10/10)! No token added.', 0Dh, 0Ah, '$'
    msg_norm_full   DB 0Dh, 0Ah, '[FULL] Normal queue is full (10/10)! No token added.', 0Dh, 0Ah, '$'
    msg_all_full    DB 0Dh, 0Ah, '[FULL] Both queues are full! No unique token available.', 0Dh, 0Ah, '$'

    ; --- Call Next Strings ---
    call_title      DB 0Dh, 0Ah, '--- CALL NEXT PATIENT ---', 0Dh, 0Ah, '$'
    msg_now_serving DB '[NOW SERVING] Token #$'
    msg_tag_emerg   DB '  [Priority: EMERGENCY]', 0Dh, 0Ah, '$'
    msg_tag_norm    DB '  [Priority: NORMAL]', 0Dh, 0Ah, '$'
    msg_no_patients DB '[INFO] No patients waiting.', 0Dh, 0Ah, '$'
    msg_rem_lbl     DB '  Remaining in queue: $'

    ; --- View Queues Strings ---
    view_title      DB 0Dh, 0Ah, '--- WAITING QUEUES (FIFO ORDER) ---', 0Dh, 0Ah, '$'
    lbl_emerg_q     DB 'Emergency Queue (Count: $'
    lbl_norm_q      DB 'Normal Queue    (Count: $'
    lbl_q_mid       DB '/10 | F:$'
    lbl_q_rear      DB ' R:$'
    lbl_q_end       DB '): $'
    msg_empty       DB '[Empty]$'
    msg_space       DB ' $'
    lbl_served      DB 0Dh, 0Ah, 'Total Patients Served: $'

    ; --- General Error / Prompt / Exit Strings ---
    msg_inv_choice  DB 0Dh, 0Ah, '[ERROR] Invalid choice! Please press 1, 2, 3, or 4.', 0Dh, 0Ah, '$'
    msg_press_key   DB 0Dh, 0Ah, 'Press any key to return to Main Menu...$'
    msg_exit        DB 0Dh, 0Ah
                    DB '==================================================', 0Dh, 0Ah
                    DB '  Thank you for using Hospital Queue System.      ', 0Dh, 0Ah
                    DB '  Session ended cleanly.                          ', 0Dh, 0Ah
                    DB '==================================================', 0Dh, 0Ah, '$'

.CODE
; ============================================================================
;  MAIN PROCEDURE - Program Entry Point & Main Menu Loop
; ============================================================================
MAIN PROC
    MOV AX, @DATA               ; Load data segment address into AX
    MOV DS, AX                  ; Initialize DS register

MAIN_LOOP:
    CALL CLEAR_SCREEN           ; Clear screen for a clean menu frame
    CALL PRINT_HEADER           ; Display university/project banner
    CALL PRINT_MENU             ; Display options 1-4 and prompt

    CALL READ_CHAR              ; Read single keystroke into AL
    PUSH AX                     ; Save choice character
    CALL PRINT_NEWLINE          ; Move to next line after echo
    POP AX                      ; Restore choice character

    CMP AL, '1'                 ; Option 1: Register Patient
    JE DO_REGISTER
    CMP AL, '2'                 ; Option 2: Call Next Patient
    JE DO_CALL_NEXT
    CMP AL, '3'                 ; Option 3: View Waiting Queues
    JE DO_VIEW_QUEUES
    CMP AL, '4'                 ; Option 4: Exit Program
    JE DO_EXIT

    ; Any other key -> Invalid menu choice
    LEA DX, msg_inv_choice
    CALL PRINT_STR
    CALL WAIT_KEY
    JMP MAIN_LOOP

DO_REGISTER:
    CALL ADD_PATIENT
    CALL WAIT_KEY
    JMP MAIN_LOOP

DO_CALL_NEXT:
    CALL CALL_NEXT
    CALL WAIT_KEY
    JMP MAIN_LOOP

DO_VIEW_QUEUES:
    CALL SHOW_QUEUES
    CALL WAIT_KEY
    JMP MAIN_LOOP

DO_EXIT:
    LEA DX, msg_exit
    CALL PRINT_STR

    MOV AH, 4Ch                 ; DOS terminate program function
    MOV AL, 00h                 ; Return exit code 0
    INT 21h
MAIN ENDP

; ============================================================================
;  CLEAR_SCREEN - Clears the 80x25 text console using BIOS INT 10h
; ============================================================================
CLEAR_SCREEN PROC
    PUSH AX
    MOV AX, 0003h               ; AH=00h Set Video Mode, AL=03h 80x25 color text
    INT 10h
    POP AX
    RET
CLEAR_SCREEN ENDP

; ============================================================================
;  PRINT_STR - Prints a "$"-terminated string pointed to by DX
;  Uses: DOS INT 21h, AH=09h
; ============================================================================
PRINT_STR PROC
    PUSH AX
    MOV AH, 09h
    INT 21h
    POP AX
    RET
PRINT_STR ENDP

; ============================================================================
;  PRINT_NEWLINE - Prints Carriage Return + Line Feed (0Dh, 0Ah)
; ============================================================================
PRINT_NEWLINE PROC
    PUSH DX
    LEA DX, newline
    CALL PRINT_STR
    POP DX
    RET
PRINT_NEWLINE ENDP

; ============================================================================
;  READ_CHAR - Reads one character with echo from keyboard
;  Uses: DOS INT 21h, AH=01h | Output: AL = ASCII character
; ============================================================================
READ_CHAR PROC
    MOV AH, 01h
    INT 21h
    RET
READ_CHAR ENDP

; ============================================================================
;  WAIT_KEY - Pauses execution until user presses any key (no echo)
;  Uses: DOS INT 21h, AH=07h
; ============================================================================
WAIT_KEY PROC
    PUSH AX
    PUSH DX
    LEA DX, msg_press_key
    CALL PRINT_STR
    MOV AH, 07h                 ; Read char without echo
    INT 21h
    POP DX
    POP AX
    RET
WAIT_KEY ENDP

; ============================================================================
;  PRINT_NUM - Converts unsigned 8-bit number in AL (0-99) to decimal digits
;  Uses: DIV by 10, DOS INT 21h, AH=02h
; ============================================================================
PRINT_NUM PROC
    PUSH AX
    PUSH BX
    PUSH DX

    MOV AH, 0                   ; Clear high byte so AX = AL
    MOV BL, 10                  ; Divisor = 10
    DIV BL                      ; AL = quotient (tens), AH = remainder (ones)

    MOV BH, AH                  ; Save ones digit in BH
    CMP AL, 0                   ; Skip leading zero if number < 10
    JE PRINT_ONES

    ADD AL, '0'                 ; Convert tens digit to ASCII
    MOV DL, AL
    MOV AH, 02h
    INT 21h

PRINT_ONES:
    MOV AL, BH                  ; Restore ones digit
    ADD AL, '0'                 ; Convert ones digit to ASCII
    MOV DL, AL
    MOV AH, 02h
    INT 21h

    POP DX
    POP BX
    POP AX
    RET
PRINT_NUM ENDP

; ============================================================================
;  PRINT_HEADER - Prints project title banner
; ============================================================================
PRINT_HEADER PROC
    PUSH DX
    LEA DX, banner_top
    CALL PRINT_STR
    POP DX
    RET
PRINT_HEADER ENDP

; ============================================================================
;  PRINT_MENU - Prints the 4-option main menu
; ============================================================================
PRINT_MENU PROC
    PUSH DX
    LEA DX, menu_text
    CALL PRINT_STR
    POP DX
    RET
PRINT_MENU ENDP

; ============================================================================
;  MOD_10 - Computes AL = AL mod 10 (keeps circular queue indices in 0-9)
; ============================================================================
MOD_10 PROC
    PUSH BX
    MOV AH, 0
    MOV BL, MAX_SIZE            ; BL = 10
    DIV BL                      ; AH = remainder (0..9)
    MOV AL, AH                  ; Return remainder in AL
    POP BX
    RET
MOD_10 ENDP

; ============================================================================
;  IS_TOKEN_ACTIVE - Checks if token in AL is already waiting in either queue
;  Output: CF = 1 if duplicate (already waiting), CF = 0 if unique
; ============================================================================
IS_TOKEN_ACTIVE PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV DL, AL                  ; DL = candidate token to check

    ; --- Check Emergency Queue ---
    MOV CL, emerg_count
    MOV CH, 0
    CMP CX, 0
    JE CHECK_NORM_DUP

    MOV AL, emerg_head
    MOV temp_index, AL
EMERG_DUP_LOOP:
    MOV AL, temp_index
    CALL MOD_10
    MOV AH, 0
    MOV SI, AX
    CMP emerg_queue[SI], DL     ; Compare queue item with candidate token
    JE TOKEN_FOUND_DUP

    INC temp_index
    LOOP EMERG_DUP_LOOP

CHECK_NORM_DUP:
    MOV CL, normal_count
    MOV CH, 0
    CMP CX, 0
    JE TOKEN_UNIQUE

    MOV AL, normal_head
    MOV temp_index, AL
NORM_DUP_LOOP:
    MOV AL, temp_index
    CALL MOD_10
    MOV AH, 0
    MOV SI, AX
    CMP normal_queue[SI], DL
    JE TOKEN_FOUND_DUP

    INC temp_index
    LOOP NORM_DUP_LOOP

TOKEN_UNIQUE:
    CLC                         ; Clear carry flag (unique)
    JMP DUP_DONE

TOKEN_FOUND_DUP:
    STC                         ; Set carry flag (duplicate)

DUP_DONE:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
IS_TOKEN_ACTIVE ENDP

; ============================================================================
;  GET_NEXT_TOKEN - Generates a unique token number from 1 to 99
;  Output: AL = unique token (1..99), CF = 1 if none available (safety guard)
; ============================================================================
GET_NEXT_TOKEN PROC
    PUSH BX
    PUSH CX

    MOV CX, MAX_TOKEN           ; At most 99 attempts to guarantee no infinite loop
TRY_TOKEN:
    MOV AL, next_token          ; Get current candidate token

    ; Advance next_token for the subsequent call (1..99 wrap)
    MOV BL, AL
    INC BL
    CMP BL, MAX_TOKEN + 1       ; If > 99, wrap back to 1
    JBE SAVE_NEXT_TOK
    MOV BL, 1
SAVE_NEXT_TOK:
    MOV next_token, BL

    ; Ensure candidate token is not currently waiting in either queue
    CALL IS_TOKEN_ACTIVE
    JNC GOT_UNIQUE_TOK          ; CF=0 -> unique!

    LOOP TRY_TOKEN

    STC                         ; Safety fallback if somehow all 99 active
    JMP TOK_EXIT

GOT_UNIQUE_TOK:
    CLC                         ; CF=0 -> valid unique token in AL

TOK_EXIT:
    POP CX
    POP BX
    RET
GET_NEXT_TOKEN ENDP

; ============================================================================
;  ADD_PATIENT - Registers a patient into Emergency or Normal circular queue
;  Circular insert position: (head + count) mod 10
; ============================================================================
ADD_PATIENT PROC
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI

    LEA DX, reg_title
    CALL PRINT_STR

ASK_PRIORITY:
    LEA DX, prompt_prio
    CALL PRINT_STR
    CALL READ_CHAR              ; AL = priority key
    PUSH AX
    CALL PRINT_NEWLINE
    POP AX

    ; Accept uppercase or lowercase E / N
    CMP AL, 'E'
    JE REG_EMERGENCY
    CMP AL, 'e'
    JE REG_EMERGENCY
    CMP AL, 'N'
    JE REG_NORMAL
    CMP AL, 'n'
    JE REG_NORMAL

    ; Invalid priority -> show error and re-prompt
    LEA DX, msg_inv_prio
    CALL PRINT_STR
    JMP ASK_PRIORITY

REG_EMERGENCY:
    ; Check if Emergency Queue is full (count >= 10)
    MOV AL, emerg_count
    CMP AL, MAX_SIZE
    JB INSERT_EMERG

    LEA DX, msg_emerg_full
    CALL PRINT_STR
    JMP ADD_DONE

INSERT_EMERG:
    CALL GET_NEXT_TOKEN         ; AL = unique token (1..99)
    JC NO_TOK_AVAIL
    MOV issued_token, AL

    ; Calculate circular insert position: rear = (emerg_head + emerg_count) mod 10
    MOV AL, emerg_head
    ADD AL, emerg_count
    CALL MOD_10
    MOV emerg_rear, AL          ; Store REAR index

    MOV AH, 0
    MOV SI, AX                  ; SI = index in 0..9
    MOV AL, issued_token
    MOV emerg_queue[SI], AL     ; Insert token at tail

    INC emerg_count             ; Increase Emergency queue count

    ; Display confirmation summary
    LEA DX, msg_reg_ok
    CALL PRINT_STR
    LEA DX, msg_tok_label
    CALL PRINT_STR
    MOV AL, issued_token
    CALL PRINT_NUM
    CALL PRINT_NEWLINE
    LEA DX, msg_prio_emerg
    CALL PRINT_STR
    LEA DX, msg_qcount_lbl
    CALL PRINT_STR
    MOV AL, emerg_count
    CALL PRINT_NUM
    LEA DX, msg_of_ten
    CALL PRINT_STR
    LEA DX, msg_front_lbl
    CALL PRINT_STR
    MOV AL, emerg_head
    CALL PRINT_NUM
    LEA DX, msg_rear_lbl
    CALL PRINT_STR
    MOV AL, emerg_rear
    CALL PRINT_NUM
    CALL PRINT_NEWLINE
    JMP ADD_DONE

REG_NORMAL:
    ; Check if Normal Queue is full (count >= 10)
    MOV AL, normal_count
    CMP AL, MAX_SIZE
    JB INSERT_NORMAL

    LEA DX, msg_norm_full
    CALL PRINT_STR
    JMP ADD_DONE

INSERT_NORMAL:
    CALL GET_NEXT_TOKEN         ; AL = unique token (1..99)
    JC NO_TOK_AVAIL
    MOV issued_token, AL

    ; Calculate circular insert position: rear = (normal_head + normal_count) mod 10
    MOV AL, normal_head
    ADD AL, normal_count
    CALL MOD_10
    MOV normal_rear, AL         ; Store REAR index

    MOV AH, 0
    MOV SI, AX                  ; SI = index in 0..9
    MOV AL, issued_token
    MOV normal_queue[SI], AL    ; Insert token at tail

    INC normal_count            ; Increase Normal queue count

    ; Display confirmation summary
    LEA DX, msg_reg_ok
    CALL PRINT_STR
    LEA DX, msg_tok_label
    CALL PRINT_STR
    MOV AL, issued_token
    CALL PRINT_NUM
    CALL PRINT_NEWLINE
    LEA DX, msg_prio_norm
    CALL PRINT_STR
    LEA DX, msg_qcount_lbl
    CALL PRINT_STR
    MOV AL, normal_count
    CALL PRINT_NUM
    LEA DX, msg_of_ten
    CALL PRINT_STR
    LEA DX, msg_front_lbl
    CALL PRINT_STR
    MOV AL, normal_head
    CALL PRINT_NUM
    LEA DX, msg_rear_lbl
    CALL PRINT_STR
    MOV AL, normal_rear
    CALL PRINT_NUM
    CALL PRINT_NEWLINE
    JMP ADD_DONE

NO_TOK_AVAIL:
    LEA DX, msg_all_full
    CALL PRINT_STR

ADD_DONE:
    POP SI
    POP DX
    POP BX
    POP AX
    RET
ADD_PATIENT ENDP

; ============================================================================
;  CALL_NEXT - Serves Emergency queue first; if empty, serves Normal queue;
;              if both empty, displays "No patients waiting."
; ============================================================================
CALL_NEXT PROC
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI

    LEA DX, call_title
    CALL PRINT_STR

    ; Priority Check: Emergency Queue first!
    CMP emerg_count, 0
    JA SERVE_EMERGENCY

    ; Next: Normal Queue
    CMP normal_count, 0
    JA SERVE_NORMAL

    ; Both queues empty
    LEA DX, msg_no_patients
    CALL PRINT_STR
    JMP CALL_DONE

SERVE_EMERGENCY:
    MOV AL, emerg_head
    MOV AH, 0
    MOV SI, AX
    MOV BL, emerg_queue[SI]     ; BL = front Emergency token
    MOV emerg_queue[SI], 0      ; Clear vacated slot

    ; Advance head circularly: head = (head + 1) mod 10
    MOV AL, emerg_head
    INC AL
    CALL MOD_10
    MOV emerg_head, AL

    DEC emerg_count             ; Decrease Emergency count
    INC total_served            ; Increment total patients served

    ; Display Now Serving banner
    LEA DX, msg_now_serving
    CALL PRINT_STR
    MOV AL, BL
    CALL PRINT_NUM
    LEA DX, msg_tag_emerg
    CALL PRINT_STR
    LEA DX, msg_rem_lbl
    CALL PRINT_STR
    MOV AL, emerg_count
    CALL PRINT_NUM
    LEA DX, msg_of_ten
    CALL PRINT_STR
    JMP CALL_DONE

SERVE_NORMAL:
    MOV AL, normal_head
    MOV AH, 0
    MOV SI, AX
    MOV BL, normal_queue[SI]    ; BL = front Normal token
    MOV normal_queue[SI], 0     ; Clear vacated slot

    ; Advance head circularly: head = (head + 1) mod 10
    MOV AL, normal_head
    INC AL
    CALL MOD_10
    MOV normal_head, AL

    DEC normal_count            ; Decrease Normal count
    INC total_served            ; Increment total patients served

    ; Display Now Serving banner
    LEA DX, msg_now_serving
    CALL PRINT_STR
    MOV AL, BL
    CALL PRINT_NUM
    LEA DX, msg_tag_norm
    CALL PRINT_STR
    LEA DX, msg_rem_lbl
    CALL PRINT_STR
    MOV AL, normal_count
    CALL PRINT_NUM
    LEA DX, msg_of_ten
    CALL PRINT_STR

CALL_DONE:
    POP SI
    POP DX
    POP BX
    POP AX
    RET
CALL_NEXT ENDP

; ============================================================================
;  SHOW_QUEUES - Displays both queues in FIFO order with counts & F/R indices
; ============================================================================
SHOW_QUEUES PROC
    PUSH AX
    PUSH CX
    PUSH DX
    PUSH SI

    LEA DX, view_title
    CALL PRINT_STR

    ; --- Emergency Queue ---
    LEA DX, lbl_emerg_q
    CALL PRINT_STR
    MOV AL, emerg_count
    CALL PRINT_NUM
    LEA DX, lbl_q_mid
    CALL PRINT_STR
    MOV AL, emerg_head
    CALL PRINT_NUM
    LEA DX, lbl_q_rear
    CALL PRINT_STR
    MOV AL, emerg_rear
    CALL PRINT_NUM
    LEA DX, lbl_q_end
    CALL PRINT_STR

    MOV CL, emerg_count
    MOV CH, 0
    CMP CX, 0
    JE EMERG_IS_EMPTY

    MOV AL, emerg_head
    MOV temp_index, AL
PRINT_EMERG_LOOP:
    MOV AL, temp_index
    CALL MOD_10
    MOV AH, 0
    MOV SI, AX
    MOV AL, emerg_queue[SI]
    CALL PRINT_NUM
    LEA DX, msg_space
    CALL PRINT_STR
    INC temp_index
    LOOP PRINT_EMERG_LOOP
    CALL PRINT_NEWLINE
    JMP SHOW_NORMAL_Q

EMERG_IS_EMPTY:
    LEA DX, msg_empty
    CALL PRINT_STR
    CALL PRINT_NEWLINE

    ; --- Normal Queue ---
SHOW_NORMAL_Q:
    LEA DX, lbl_norm_q
    CALL PRINT_STR
    MOV AL, normal_count
    CALL PRINT_NUM
    LEA DX, lbl_q_mid
    CALL PRINT_STR
    MOV AL, normal_head
    CALL PRINT_NUM
    LEA DX, lbl_q_rear
    CALL PRINT_STR
    MOV AL, normal_rear
    CALL PRINT_NUM
    LEA DX, lbl_q_end
    CALL PRINT_STR

    MOV CL, normal_count
    MOV CH, 0
    CMP CX, 0
    JE NORM_IS_EMPTY

    MOV AL, normal_head
    MOV temp_index, AL
PRINT_NORM_LOOP:
    MOV AL, temp_index
    CALL MOD_10
    MOV AH, 0
    MOV SI, AX
    MOV AL, normal_queue[SI]
    CALL PRINT_NUM
    LEA DX, msg_space
    CALL PRINT_STR
    INC temp_index
    LOOP PRINT_NORM_LOOP
    CALL PRINT_NEWLINE
    JMP SHOW_SUMMARY

NORM_IS_EMPTY:
    LEA DX, msg_empty
    CALL PRINT_STR
    CALL PRINT_NEWLINE

SHOW_SUMMARY:
    LEA DX, lbl_served
    CALL PRINT_STR
    MOV AL, total_served
    CALL PRINT_NUM
    CALL PRINT_NEWLINE

    POP SI
    POP DX
    POP CX
    POP AX
    RET
SHOW_QUEUES ENDP

END MAIN
