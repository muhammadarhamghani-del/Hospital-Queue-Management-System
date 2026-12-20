# Genuine Screenshot Capture Guide (emu8086)

All 10 required screenshots **must** be captured directly from the running application inside **`emu8086.exe`** (no fabricated or simulated images).

## Setup
1. Open `C:\emu8086\emu8086.exe`.
2. Open `01_Source_Code\Hospital_Queue_Management.asm`.
3. Click **Emulate** → click **Run**.
4. Use **Windows Snipping Tool** (`Win + Shift + S`) to capture the **emulator screen** window clearly.
5. Save each screenshot inside this folder (`06_Screenshots_and_Testing/`) using the exact filenames below.

## Required Screenshots & Exact Keystrokes

| # | Filename | What to Show | Exact Keystrokes (from fresh start) |
|---|---|---|---|
| 1 | `01_main_menu.png` | Clean Main Menu with banner and options 1–4 | Launch & Run (capture immediately) |
| 2 | `02_invalid_input.png` | Invalid menu choice (`9`) error message | Press `9` |
| 3 | `03_empty_queue.png` | Empty queue message (`No patients waiting.`) | Press any key → Press `2` |
| 4 | `04_invalid_priority.png` | Invalid priority (`X`) error & re-prompt | Press any key → Press `1` → Press `X` |
| 5 | `05_normal_registration.png` | Normal patient registration (Token #1, N) | Continue by pressing `N` |
| 6 | `06_emergency_registration.png` | Emergency patient registration (Token #3, E) | Press any key → `1` → `N` (Token #2) → any key → `1` → `E` (Token #3) |
| 7 | `07_queue_display.png` | Both queues in FIFO order with counts & F/R | Press any key → Press `3` |
| 8 | `08_emergency_priority.png` | Emergency Token #3 served BEFORE Normal #1 | Press any key → Press `2` |
| 9 | `09_normal_fifo.png` | Normal Token #1 served before Token #2 | Press any key → Press `2` (then note next is #2) |
| 10 | `10_queue_full.png` | Queue Full (`10/10`) error when adding 11th | Register Normal until count=10, then Press `1` → `N` |

## After Capturing Screenshots
Insert each PNG into the matching placeholder frame in:
- `02_Final_Project_Report/Final_Project_Report.docx` (and re-export PDF)
- `03_COAL_Lab_Report/COAL_Lab_Report.docx` (and re-export PDF)
- `04_Demonstration_Report/Project_Demonstration_Report.pdf`
- `05_Presentation/Hospital_Queue_Management_Presentation.pptx`
