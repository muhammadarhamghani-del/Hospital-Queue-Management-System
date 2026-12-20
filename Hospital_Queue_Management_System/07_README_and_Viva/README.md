# Hospital Queue Management System (8086 Assembly)

**Air University, Islamabad**  
**Course:** Computer Organization and Assembly Language (CS-226L)  
**Instructor:** Wahab Ali  
**Class / Section:** BS-CS 3C (BSCS-3-C)

**Team Members:**
1. Muhammad Arham Ghani — `2501270`
2. Mubeen Amjad — `2501261`
3. Sharjeel Ahmed — `2501234`
4. Aymal Khan Niazi — `2501231`

---

## 1. Project Overview

The **Hospital Queue Management System** is a menu-driven 16-bit 8086 Assembly Language application designed for **emu8086**. It simulates a hospital outpatient reception desk that:
- Registers arriving patients and automatically issues unique tokens (`1`–`99`).
- Supports two priority levels: **Emergency (`E`)** and **Normal (`N`)**.
- Stores waiting patients in two separate **circular FIFO queues** (capacity `10` each).
- Always serves **Emergency** patients before **Normal** patients.
- Maintains accurate `FRONT` (`head`), `REAR`, and `COUNT` values.
- Validates menu choices, priority keys, queue-full conditions, and empty-queue conditions.

## 2. Folder Structure

```text
Hospital_Queue_Management_System/
├── 01_Source_Code/
│   ├── Hospital_Queue_Management.asm          # PRIMARY (pure 8086 + INT 21h for emu8086)
│   ├── Hospital_Queue_Management.exe          # Built 16-bit DOS binary (from ml + link16)
│   ├── Hospital_Queue_Management.lst          # Assembly listing file
│   └── Optional_Irvine16_Reference/
│       └── Hospital_Queue_Management_Irvine16.asm  # Optional Irvine16 MASM reference
├── 02_Final_Project_Report/                   # Final Project Report (.docx & .pdf)
├── 03_COAL_Lab_Report/                        # Separate COAL Lab Report (.docx & .pdf)
├── 04_Demonstration_Report/                   # Project Demonstration Walkthrough (.pdf)
├── 05_Presentation/                           # PowerPoint Presentation (.pptx)
├── 06_Screenshots_and_Testing/                # Test_Cases.docx & Screenshot Capture Guide
├── 07_README_and_Viva/                        # README.md, Viva Q&A, Team Contributions
└── 08_Environment_Setup/                      # Compatibility Analysis & VS Code tasks.json
```

## 3. Irvine Library Compatibility Notice

- **`Irvine32`** is a 32-bit Win32 library and **cannot** run in 16-bit 8086 or `emu8086`.
- **`Irvine16`** (`C:\Irvine\Irvine16.inc` / `Irvine16.lib`) is 16-bit DOS, **but** `emu8086`'s integrated assembler cannot link external `.lib` files.
- Per the approved proposal (`Section 6: no external libraries, DOS interrupts INT 21h`), **`Hospital_Queue_Management.asm`** uses pure 8086 + `INT 21h`.
- An optional `Irvine16` reference version is provided in `01_Source_Code/Optional_Irvine16_Reference/`.

See `08_Environment_Setup/COMPATIBILITY_ANALYSIS.md` for full details.

## 4. Requirements

- **Primary (Proposal-Approved):**
  - Windows 10/11
  - **emu8086 v4.08** (installed at `C:\emu8086\`)
  - **Visual Studio Code** (for editing)
- **Optional (Irvine16 MASM build & verification):**
  - Visual Studio Build Tools / Community (`ml.exe` x86)
  - Kip Irvine's library extracted at `C:\Irvine\` (`Irvine16.inc`, `Irvine16.lib`, `link16.exe`)
  - DOSBox (to execute the 16-bit `.EXE` outside `emu8086`)

## 5. How to Run in emu8086 (Recommended)

1. Launch `C:\emu8086\emu8086.exe`.
2. Click **Open** and select `01_Source_Code\Hospital_Queue_Management.asm`.
3. Click **Emulate** (top toolbar).
4. In the Emulator window, click **Run** (or press **F5**).
5. Interact with the **Emulator Screen** console window using keys `1`, `2`, `3`, `4`, `E`, `N`.

## 6. How to Build from VS Code / Terminal (MASM + LINK16)

Copy `08_Environment_Setup/vscode_tasks.json` to `.vscode/tasks.json` inside your workspace, or run manually:

### Pure 8086 Version
```powershell
$ml = "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Tools\MSVC\14.51.36231\bin\Hostx86\x86\ml.exe"
& $ml /nologo /c /omf Hospital_Queue_Management.asm
& "C:\Irvine\link16.exe" /nologo Hospital_Queue_Management.obj,Hospital_Queue_Management.exe,NUL,;
```

### Optional Irvine16 Version
```powershell
$env:INCLUDE = "C:\Irvine"
$env:LIB = "C:\Irvine"
& $ml /nologo /c /omf /I C:\Irvine Hospital_Queue_Management_Irvine16.asm
& "C:\Irvine\link16.exe" /nologo Hospital_Queue_Management_Irvine16.obj,Hospital_Queue_Management_Irvine16.exe,NUL,C:\Irvine\Irvine16.lib;
```

## 7. Irvine Library Setup (If Needed on Another PC)

1. Download Kip Irvine's library archive and extract it to `C:\Irvine\`.
2. Confirm `Irvine16.inc`, `Irvine16.lib`, `Irvine32.inc`, `Irvine32.lib`, and `link16.exe` exist inside `C:\Irvine\`.
3. In Visual Studio Build Tools, ensure the **Desktop development with C++** / MSVC x86 toolset (`ml.exe`) is installed.
4. Set `INCLUDE=C:\Irvine` and `LIB=C:\Irvine` before calling `ml.exe` and `link16.exe`.

## 8. Troubleshooting

| Issue | Solution |
|---|---|
| `Cannot run 16-bit EXE on 64-bit Windows` | Run `.asm` inside **emu8086**, or run `.exe` inside **DOSBox**. |
| `emu8086` complains about `INCLUDE Irvine16.inc` | Open `Hospital_Queue_Management.asm` (pure 8086), not the Irvine16 reference file. |
| Console pauses at `Press any key...` | Press any key (e.g., `Space` or `Enter`) in the emu8086 screen window to return to the menu. |
| Token numbers skip ahead after full queue? | No — queue-full is checked **before** `GET_NEXT_TOKEN`, so no token is wasted. |
