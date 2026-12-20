# Environment & Library Compatibility Analysis

**Project:** Hospital Queue Management System (CS-226L COAL Lab)  
**University:** Air University, Islamabad  
**Instructor:** Wahab Ali  
**Verified Date:** December 20, 2026

## 1. Local Toolchain Inspected on This Machine

| Component | Detected Path / Version | Status |
|---|---|---|
| **emu8086** | `C:\emu8086\emu8086.exe` (Version **4.08**) | Installed (Proposal-Approved) |
| **Irvine Library** | `C:\Irvine\` (`Irvine16.inc/.lib`, `Irvine32.inc/.lib`, `link16.exe`) | Installed |
| **MASM (`ml.exe`)** | `C:\Program Files\Microsoft Visual Studio\18\Community\VC\Tools\MSVC\14.51.36231\bin\Hostx86\x86\ml.exe` | Installed |
| **Microsoft Office** | `WINWORD.EXE` and `POWERPNT.EXE` (Office16) | Installed |
| **DOSBox** | Not found in standard locations | Not Installed |
| **emu8086 `MASM_PATH`** | Configured in `C:\emu8086\emu8086.ini` as `C:\MASM611\` (missing) | Not Configured |
| **emu8086 `STRICT_SYNTAX`** | `STRICT_SYNTAX=true` (`C:\emu8086\emu8086.ini`, line 66) | Active |

## 2. Critical Conflicts Identified Before Coding

### Conflict A: Approved Proposal vs. External Irvine Library
- The approved proposal PDF (`Hospital_Queue_Proposal_.pdf`) specifies:
  - **Tool / simulator:** `emu8086 (8086 assembly, DOS interrupts INT 21h)` (Page 1)
  - **Software tools (Section 6):** `"no external libraries"` (Page 4)
  - **Planned procedures (Section 4):** `PRINT_STR` (`INT 21h, AH=09h`), `READ_CHAR` (`INT 21h, AH=01h`), `PRINT_NUM` (division by 10), `ADD_PATIENT`, `CALL_NEXT`, `SHOW_QUEUES` (Page 3).
- Therefore, **no external library is allowed in the primary emu8086 submission**.

### Conflict B: `Irvine32` vs. 16-bit 8086 / `emu8086`
- `Irvine32.inc` / `Irvine32.lib` targets **32-bit protected-mode Win32** (`.386`, `FLAT` model, `Kernel32.lib`, `User32.lib`).
- `emu8086` v4.08 `version.txt` explicitly states: *"The emulator does not emulate 32bit code and Windows/GUI interfaces."*
- **Conclusion:** `Irvine32` is **100% incompatible** with `emu8086` and 16-bit 8086 assembly.

### Conflict C: `Irvine16` vs. `emu8086` Integrated Assembler
- `Irvine16.inc` / `Irvine16.lib` **is** a valid 16-bit real-mode DOS library, **but** it requires:
  1. Assembling with **MASM** (`ml.exe /c /omf`), AND
  2. Linking against the external static library `Irvine16.lib` using **`LINK16.EXE`**.
- `emu8086`'s integrated 8086 assembler **cannot link external `.lib` object libraries** such as `Irvine16.lib`.
- Furthermore, 64-bit Windows 10/11 cannot execute 16-bit DOS `.EXE` files natively without DOSBox or an 8086 emulator.

## 3. Resolution Adopted

1. **Primary Submission (`01_Source_Code/Hospital_Queue_Management.asm`):**
   - Pure 16-bit 8086 Assembly using **DOS `INT 21h` and BIOS `INT 10h`**, zero external libraries.
   - Matches the approved proposal 100% (`emerg_queue`, `normal_queue`, `emerg_head`, `emerg_count`, `normal_head`, `normal_count`, `next_token`, `PRINT_STR`, `READ_CHAR`, `PRINT_NUM`, `ADD_PATIENT`, `CALL_NEXT`, `SHOW_QUEUES`).
   - Verified syntax/assembly & linking with `ml.exe /c /omf` (Exit Code **0**) + `link16.exe` (Exit Code **0**) → `Hospital_Queue_Management.exe` (3,160 bytes).

2. **Optional Companion Reference (`01_Source_Code/Optional_Irvine16_Reference/Hospital_Queue_Management_Irvine16.asm`):**
   - Uses genuine **16-bit `Irvine16.inc` / `Irvine16.lib`** procedures (`Clrscr`, `Crlf`, `WriteString`, `WriteDec`, `ReadChar`, `WriteChar`, `WaitMsg`, `exit`).
   - Verified assembly & linking with `ml.exe /c /omf` (Exit Code **0**) + `link16.exe` with `Irvine16.lib` (Exit Code **0**) → `Hospital_Queue_Management_Irvine16.exe` (5,777 bytes).
   - Provided strictly as an optional reference for DOSBox / MASM+LINK16 environments — **not mixed** with the primary pure-8086 emu8086 source.

## 4. Test Case Numbering Note (Proposal vs. Prompt)

The approved proposal PDF (Page 4) and the project prompt assign slightly different IDs to T3–T8. Both sets test the exact same behaviors. In our documentation (`Test_Cases.docx` and both reports), we preserve a clear cross-reference table mapping every scenario accurately.
