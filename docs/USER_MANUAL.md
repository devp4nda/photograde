# PhotoGrade User Manual

**Version:** 1.0 (Offline-First Edition)  
**Platform:** Android (API 24+ / Android 7.0+) & iOS *(source-compatible; requires Xcode build)*  
**Scope:** Multiple-Choice Exam Grading (`A–D` and `A–E`, 1–100 items)

---

## Table of Contents

1. [Overview & Key Capabilities](#1-overview--key-capabilities)
2. [Installation & First Launch](#2-installation--first-launch)
3. [Navigating PhotoGrade & Appearance](#3-navigating-photograde--appearance)
4. [Managing Classes & Student Rosters](#4-managing-classes--student-rosters)
5. [Creating & Configuring an Exam](#5-creating--configuring-an-exam)
6. [Setting Up the Answer Key](#6-setting-up-the-answer-key)
7. [Scanning Student Answer Sheets](#7-scanning-student-answer-sheets)
8. [Reviewing, Overriding & Saving Graded Papers](#8-reviewing-overriding--saving-graded-papers)
9. [Exam Dashboard & Item Analysis](#9-exam-dashboard--item-analysis)
10. [Saving & Exporting Grades Offline](#10-saving--exporting-grades-offline)
11. [Printable OMR Sheet Templates](#11-printable-omr-sheet-templates)
12. [Scanning Best Practices & Troubleshooting](#12-scanning-best-practices--troubleshooting)

---

## 1. Overview & Key Capabilities

**PhotoGrade** is a 100% offline mobile exam-grading app designed for teachers and instructors. Once installed on your phone, you do not need Wi-Fi or mobile data to import answer keys, scan student answer sheets, compute item analysis, or export gradebooks.

### What PhotoGrade Supports
- **100% Offline Operation & Privacy:** All student rosters, photos, grades, and exports are stored locally in on-device SQLite (`100% Offline • Local SQLite`). Nothing is uploaded to external servers.
- **Multiple-Choice Grading (`A–D` or `A–E`):** Supports 1 to 100 multiple-choice items with custom per-item point weights and configurable passing percentages.
- **5 Offline Answer Key Formats:** Import directly from `.docx`, `.pdf` (text-based), `.csv`, `.xlsx`, or `.md`—or tap answers manually.
- **4 Answer Sheet Scanning Modes:**
  1. **School Bordered Sheet** — Auto-detects pre-printed rectangular column sheets (e.g., 3×20 or 5×20 `A–E` university answer sheets) with live column lock-on and auto-capture.
  2. **PhotoGrade Printable OMR** — Built-in A4 answer sheets (20, 50, or 100 items) with 4 black corner alignment squares.
  3. **Custom Calibrated Grid** — One-time 4-corner grid setup for borderless pre-printed bubble sheets.
  4. **Free-Sheet Handwritten (OCR)** — Reads handwritten numbered answer lists (`1. A, 2. B...`) offline via on-device ML Kit OCR.
- **Configurable Erasure & Cross-Out Rules:** Enforce strict `0` erasures, allow up to `N` erasures per paper, or allow unlimited erasures while still flagging them for review.
- **Offline Analytics & Exports:** Score distributions, most-missed questions, `A–E` distractor breakdowns, and offline exports to **Excel (`.xlsx`)**, **CSV (`.csv`)**, and **PDF Report (`.pdf`)**.

> **Scope Note (v1.0):** PhotoGrade grades multiple-choice items (`A–D` or `A–E`) only. Open-ended, short-answer, sentence, and paragraph questions are intentionally excluded, and each exam uses one answer key.

---

## 2. Installation & First Launch

### Installing on Android
1. Download the release APK (`PhotoGrade-release.apk` or `app-release.apk`) to your Android phone.
2. Tap the APK file in your browser's Downloads list or File Manager.
3. If Android asks for permission, tap **Settings** and enable **Allow from this source** for your browser/file manager, then tap **Install**.
4. Open **PhotoGrade** from your app drawer.

### Permissions
- **Camera Permission:** Requested the first time you open **Scan Papers**. Required for live scanning. If declined, you can still upload saved photos via **Gallery** or enable Camera later from **Open App Settings**.

---

## 3. Navigating PhotoGrade & Appearance

PhotoGrade uses three main tabs along the bottom navigation bar. Switching between tabs preserves your active search filter and scroll position automatically:

| Tab | Purpose |
|---|---|
| **Classes** | Create and manage classes/sections, student rosters, and exams, plus jump straight back into your active exam via the **CONTINUE GRADING** card (**Resume Scan** or **Analytics**). |
| **Quick Scan** | Search across all exams (`Filter exams by title, class, or sheet mode...`) and tap **Scan** to jump directly into scanning papers. |
| **Templates** | Preview, print, or share PhotoGrade's built-in A4 OMR answer sheet PDFs (`20`, `50`, or `100` items; `4 Choices (A–D)` or `5 Choices (A–E)`). |

### Light / Dark / System Theme Toggle
- On first launch, PhotoGrade follows your phone's **System** light/dark theme automatically.
- Tap the **Moon / Sun** button in the top header bar on any home tab to switch between **Light** and **Dark** mode manually.
- **Long-press** that button anytime to return to following your system theme (`Theme set to follow system`). Your preference is saved locally offline.

---

## 4. Managing Classes & Student Rosters

### Creating & Editing a Class
1. On the **Classes** tab, tap **New Class** in the top-right header (or the **New Class** button on the empty state).
2. Enter the **Class / Section Name** (required), plus optional **Subject** and **School Year / Term**.
3. Tap **Save**.
4. To edit or delete a class later, tap the menu button (`⋮`) on any class card to choose **Edit Class Details** or **Delete Class**. *(Editing class details keeps existing rosters, exams, and grades intact; deleting a class permanently removes them after confirmation.)*

### Adding Students (Manual or Bulk Import)
1. Tap a class card to open it, then switch to the **Students** tab.
2. **Add individually:** Tap **Add Student**, enter the student's **Full Name** and optional **Student ID**, and tap **Save**.
3. **Import a roster file (`.csv` or `.xlsx`):** Tap **Import CSV/XLSX** and pick a `.csv` or `.xlsx` file stored on your phone.
   - PhotoGrade automatically detects header columns containing `Name` / `Student` and `ID` / `Code` / `LRN` (without colliding on `"Student Name"` vs `"Student ID"`), and scans multi-sheet `.xlsx` workbooks including rich-text cells.
   - If there is no header row and there are 2 columns, Column 1 is treated as **Student ID** and Column 2 as **Full Name** (for 1 column, Column 1 is **Full Name**).

**Example Roster CSV:**
```csv
Student ID,Full Name
2025-001,"Dela Cruz, Juan"
2025-002,"Santos, Maria"
2025-003,"Reyes, Carlo"
```

---

## 5. Creating & Configuring an Exam

1. Open a class and stay on the **Exams** tab.
2. Tap **New Exam** (or **Create Exam**).
3. Fill in the core exam settings under **Exam Details**:
   - **Exam Title** (e.g., *Midterm Exam*)
   - **Items (`1–100`)** — When using **School Bordered Sheet**, entering more than 60 items automatically scales **Sheet Columns** up to fit (e.g., `5` columns × `20` rows for a 100-item sheet).
   - **Points / Item** — Default point value per question (can be customized per item later in the Answer Key screen).
   - **Passing Score (%)** — Threshold used to label each student **PASS** or **FAIL**.
   - **Exam Date** — Tap the date field to pick the exam date.
   - **Answer Choices per Question** — Select **4 Choices (`A–D`)** or **5 Choices (`A–E`)**.
4. Choose the **Answer Sheet Type**:
   - **School Bordered Sheet** *(Recommended for university/school sheets)*: Set **Sheet Columns** (e.g., `3` for 1–60 folded sheets or `5` for full 1–100 landscape sheets) and **Rows / Column** (e.g., `20`).
   - **PhotoGrade Printable OMR**: Choose **20 Items**, **50 Items**, or **100 Items**.
   - **Custom Calibrated Grid**: Set **Sheet Columns** and **Rows / Column** for borderless pre-printed sheets.
   - **Free-Sheet Handwritten (OCR)**: For handwritten numbered lists (`1. A, 2. B...`).
5. Choose the **Erasure & Cross-Out Rule**:
   - **No Erasures Allowed (`0`)** — Any item with a detected cross-out or double mark automatically scores `0`.
   - **Allow Specific Number of Erasures** — Enter **Max Allowed Erasures per Paper** (e.g., `2` or `3`). Erasures up to the limit can still receive credit if a valid choice is identified; erasures beyond the limit are invalidated (`0` pts).
   - **Allow All Erasures (Unlimited)** — Erasures are still flagged for your visual check, without auto-invalidating points.
6. Tap **Continue to Answer Key**. *(You can edit any exam setting later via the pencil icon in the Exam Dashboard and tap **Save Exam Changes** without losing existing graded papers or exports.)*

---

## 6. Setting Up the Answer Key

From **Answer Key (`A–D` or `A–E`)**, you can import a file offline or tap choices manually.

### Importing an Answer Key File Offline
Tap **Upload Key** and select any of these 5 formats stored on your phone (parsing runs in a background isolate so large files stay responsive):

| Format | Supported Structure Examples |
|---|---|
| **Word (`.docx`)** | Numbered lists (`1. A`, `2) C`, `Q3: E (2 pts)`), Word auto-numbered lists, inline multi-column lines (`1. A  2. B  3. C`), or Word tables (`Question \| Answer \| Points`, including multi-table documents). |
| **PDF (`.pdf`)** | Text-based PDFs containing numbered lists or tables (`1. B`, `2. D`). *(Note: scanned image-only PDFs without selectable text cannot be parsed offline and will display a warning.)* |
| **Excel (`.xlsx`)** | Columns for Question, Answer (`A–E`), and optional Points across sheets and rich-text cells. |
| **CSV (`.csv`)** | Comma- or semicolon-separated rows such as `1,B,1` or `Question,Answer,Points` (supports UTF-8 BOM). |
| **Markdown (`.md`)** | Markdown lists (`1. A`, `- 2. C (1.5 pts.)`) or Markdown tables (`\| 1 \| B \| 1 \|`). |

### Handling Warnings & Fine-Tuning Weights
- **Warnings Banner:** If any line in your file contains an invalid letter (such as `E` on a 4-choice exam) or open-ended text, PhotoGrade flags it in a warning box without discarding your valid items.
- **Manual Choice Edits:** Tap any `A–E` button on a row to set or change its correct answer.
- **Per-Item & Bulk Point Weights:** Tap a row's pill under the **WEIGHT** column to open **Points for Item N**, tap the sliders icon in the top bar (**Set Points for All Items**) to apply one point weight to every question, or tap `+` to add items up to `100`.
- Tap **`Save Answer Key (N items)`** at the bottom when finished. *(Modifying the answer key safely preserves existing graded submissions and exports for that exam.)*

---

## 7. Scanning Student Answer Sheets

Open an exam (or use the **Quick Scan** tab) and tap **Scan Papers** (or **Scan**).

### Top Bar Controls
- **Back Chevron (`‹`)** *(top left)*: Return to the previous screen.
- **Sheet Mode Pill** *(top center)*: Shows the active mode (e.g., **School Bordered Sheet • ...**). Tap it at any time to switch modes immediately without leaving the camera.
- **Flash Icon** *(top right)*: Toggle the phone torch on/off in dim rooms.

### Bottom Dock Controls
- **Gallery** *(left)*: Pick **one or multiple** saved photos from your phone's gallery to grade in a single batch queue.
- **Shutter Button** *(center)*: Capture a photo manually at any time.
- **Auto / Manual Toggle** *(right, in School Bordered Sheet mode)*: Enables or disables automatic shutter lock-on.

### Mode-by-Mode Guide

#### A. School Bordered Sheet (with Live Lock-On & Auto-Capture)
1. Hold your phone parallel above the answer sheet so all expected bordered columns (`3` for 1–60, or `5` for 1–100) fit inside the screen.
2. Watch the live colored outlines and HUD telemetry pills drawn on the preview:
   - Telemetry pills show **`COLS X/Y`**, **`FLAT`**, **`SHARP`**, and **`LIGHT`**.
   - **Amber outlines + guidance prompt** — Adjust slightly based on the live message (*"Move slightly closer"*, *"Hold phone flatter"*, *"Reduce heavy shadows"*, or *"Hold steady to let camera focus..."*).
   - **Green outlines + progress bar** — All 4 checks (`COLS`, `FLAT`, `SHARP`, `LIGHT`) are satisfied!
3. When **Auto** is enabled, holding steady for ~0.5 seconds triggers a gentle vibration and captures a crisp full-resolution photo automatically. You can also tap the **Shutter Button** manually at any time.
4. **Full 5-Column Landscape Sheets:** You can photograph a 5-column (100-item) sheet either landscape or sideways in portrait—PhotoGrade automatically detects the 90° rotation and rotates it upright for grading.
5. **Smart Auto-Fallback:** If you accidentally leave **PhotoGrade Printable OMR** selected while scanning a **School Bordered Sheet** (or vice versa), PhotoGrade automatically detects the actual layout, grades it cleanly, and notifies you.

#### B. PhotoGrade Printable OMR
- Align all **4 black corner squares** cleanly inside the viewfinder frame and tap the shutter (or pick from **Gallery**).

#### C. Custom Calibrated Grid
1. On your first scan for a calibrated-grid exam (or via the grid icon on the Exam Dashboard), take or pick **1 sample photo** of your sheet.
2. Select each column chip (**Column 1**, **Column 2**, …) and drag the **4 corner handles** onto the four corners of that column's answer grid.
3. Tap **Save Calibration**. All subsequent student papers in that exam reuse that layout automatically.

#### D. Free-Sheet Handwritten (OCR)
- Ensure students write clearly formatted pairs such as `1. A`, `2. B`, `3. C` with good contrast and spacing, then capture or upload from **Gallery**. Confusable handwriting (like `A/4` or `B/8`) is flagged for quick confirmation on the Review screen.

---

## 8. Reviewing, Overriding & Saving Graded Papers

After scanning, PhotoGrade opens **Review Graded Paper** (or **`Review Paper X of Y`** during multi-photo Gallery batch queues) so you can verify accuracy before saving.

### Visual Scan Preview
- **Pinch to zoom** (up to 4×) and drag to inspect any bubble closely.
- Tap **Hide Markers / Show Markers** (bottom-right of the preview) to toggle the colored verification circles:
  - **Green circle:** Correct answer.
  - **Red circle:** Incorrect answer or invalidated by erasure limit.
  - **Amber circle:** Needs review (Blank, Low Confidence, Multiple Marks, or Erasure). On blank items, the circle marks where the answer key's choice sits.

### Score Summary & Student Assignment
- Review the live **Score**, **PASS / FAIL** badge, **Erasures** counter (e.g., `1 / 0 allowed`), and **`N Needs Review`** badge.
- Tap the **`Assign student from roster or type name...`** picker bar to open the searchable student sheet:
  - Tap any roster student (already-graded students show a **`Graded`** badge).
  - Or type a walk-in student's name and tap **`Use`** without adding them to the roster.
  - Alternatively, tap the quick-add **`userPlus`** icon beside the picker bar to add a new student to the class roster immediately.
  - Saving a second scan for an already-graded student prompts **Replace existing grade?** (**Replace** or **Cancel**).

### Filtering & Overriding Items
- Use the scrollable filter bar to jump straight to what matters:
  - **`All (N)`** — Every question (`1..N`).
  - **`Flagged (N)`** — Automatically selected when any question needs review (blanks, erasures, multiple marks, or low confidence).
  - **`Erasures (N)`** — Only items marked as erased/crossed out.
  - **`Wrong`** — All currently incorrect items.
- On any question card, tap **`A`–`E`**, **`Blank`**, or toggle **`Erasure`**. The score, pass/fail badge, and erasure limit recalculate immediately.

### Saving Actions
- **`Save & Finish`:** Saves the paper and returns to the Exam Dashboard.
- **`Save & Next (X/Y)`:** Appears during Gallery batch scans to advance to the next photo in the queue.
- **`Save & Scan Next`:** Saves and reopens the camera immediately for the next student paper.
- **`Update Grade`:** Shown when reopening and editing an already-saved submission from the Exam Dashboard.

---

## 9. Exam Dashboard & Item Analysis

Tap any exam inside a class to open its **Exam Dashboard**.

### Top Bar, Actions & KPIs
- Header actions: tap the **pencil** icon to edit exam settings or the **trash** icon to permanently delete the exam (after confirmation).
- Action bar: **`Scan Papers`**, **`Key (N)`** *(or **`Set Key`**)*, **Print Sheet** *(printer icon — or **Calibrate Grid** grid icon for custom grid exams)*, and **Export** *(download icon)*.
- Live KPI tiles: **`Graded`** count, class **`Mean`** (`%`), and **`Pass Rate`** (`%`).

### Grades Tab (`Grades (N)`)
- View all graded student papers sorted by **`Name`** or **`Score`** (via the segmented sort control).
- Tap any student row to reopen **Review Graded Paper**, inspect the original photo, and update overrides.
- Tap the trash icon on a student row to remove a graded paper; a temporary **`UNDO`** toast lets you restore it immediately if tapped by mistake.

### Item Analysis Tab
- **`Score Distribution`:** Bar chart showing how scores distribute across percentage bands.
- **`Top Most-Missed Questions`:** Highlights the hardest items so you can spot topics to reteach (or answer key typos).
- **`Per-Item Distractor Breakdown`:** Displays percentage correct alongside proportional choice bars (`A`–`E` and `Blank`) for every question.

---

## 10. Saving & Exporting Grades Offline

1. On the **Exam Dashboard**, tap the **Export** (download) icon to open **`Save & Export Grades`**.
2. Choose an offline format:
   - **Excel Workbook (`.xlsx`):** 3 structured sheets — **`Grades Summary`** (scores, percentages, erasures, pass/fail), **`Student Responses`** (per-student matrix of all answers), and **`Item Analysis`** (difficulty & `A–D` / `A–E` distractor counts).
   - **CSV Spreadsheet (`.csv`):** UTF-8 with BOM (opens cleanly in Microsoft Excel and Google Sheets without garbled characters and guards cells against spreadsheet formula injection).
   - **PDF Report (`.pdf`):** Printable monochrome Zinc report with class summary statistics, student grade table, and most-missed items.
3. PhotoGrade saves the file locally with a collision-safe timestamped filename and opens your phone's **Share** sheet (Bluetooth, Nearby Share, email, Drive, messaging, or save to Files).
4. Previously generated files remain listed under **Recent Offline Exports** so you can re-share them anytime offline.

---

## 11. Printable OMR Sheet Templates

If you want standardized answer sheets with 4 corner fiducial squares:
1. Open the **Templates** bottom tab (or tap the **printer icon** from an Exam Dashboard to pre-fill that exam's title, class name, item count, and choice count).
2. Use the exam selector bar at the top (**Generic Printable Sheet** by default) to link the template header to any saved exam if desired.
3. Choose **`20 Items`**, **`50 Items`**, or **`100 Items`** and **`4 Choices (A–D)`** or **`5 Choices (A–E)`**.
4. Use the built-in PDF preview toolbar to **Print** or **Share/Save** the PDF.
5. **Printing Tip:** Always print at **100% / Actual Size** on **A4 paper** (avoid "Shrink to fit" if possible) and keep all 4 black corner squares clean and uncropped.

---

## 12. Scanning Best Practices & Troubleshooting

### Best Practices for ~100% Accuracy
- **Flat Surface & Overhead Angle:** Place the sheet flat on a desk and hold your phone directly above it (parallel to the paper).
- **Even Lighting:** Avoid casting a dark shadow from your phone or hand across half the sheet, and avoid harsh glossy lamp glare directly on top of thin printed borders.
- **Clear Shading:** Instruct students to shade ovals firmly with dark pencil or black/blue pen rather than making tiny checkmarks or faint dots.
- **Use Auto-Capture:** For **School Bordered Sheet**, let the live outlines turn **green** (`COLS`, `FLAT`, `SHARP`, `LIGHT` all pass) so the camera autofocuses before capturing.

### Troubleshooting

| Symptom | Likely Cause | How to Fix |
|---|---|---|
| **Live outlines stay amber or won't lock** | Phone is tilted, too far away, moving, or a column border is cut off. | Watch the **`COLS / FLAT / SHARP / LIGHT`** pills and guidance prompt; keep all `3` (or `5`) columns fully visible and hold steady ~0.5s, or switch **Auto → Manual** and tap the shutter. |
| **"Detected X of Y answer column boxes"** | A column border is cropped off the edge, obscured by a finger/object, or heavily washed out. | Pull the phone slightly back so all column borders are inside the frame; verify **Sheet Columns** in Exam Settings (`3` or `5`). |
| **"Could not detect all 4 black corner markers"** | Exam is in **PhotoGrade Printable OMR** mode while scanning a non-OMR sheet, or a corner square is covered. | Tap the **Sheet Mode** pill at the top of the Scan screen and switch to **School Bordered Sheet** (or uncover all 4 black squares on OMR sheets). |
| **Faint pencil answers flagged as Blank** | Very light shading or low room lighting. | Turn on the **Flash** icon (angled slightly to avoid glare), or tap the correct `A–E` chip in the **`Flagged`** tab on the Review screen. |
| **Clean bubble flagged as Erasure** | Stray pen mark, heavy smudge, or ink bleeding outside the oval. | Pinch to zoom on the preview and toggle **Erasure** off on that question card to restore credit. |
| **Answer key PDF import warns "no items found"** | The PDF is a scanned photo (image-only) rather than selectable text. | Export your answer key from Word/Docs as a text `.pdf` or `.docx`, or import as `.csv` / `.xlsx` / `.md`. |
| **Duplicate student grade prompt** | A scan was already saved for that student on this exam. | Choose **Replace** in **Replace existing grade?** to overwrite, or **Cancel** and assign the correct student name. |
