# ZFI-GL-ALV-Report

> **Capstone Project — SAP ABAP | KIIT**

A custom SAP ABAP report that provides an interactive General Ledger transaction analysis using the ALV Grid framework within the SAP Financial Accounting (FI) module.

---

## 📌 Program Details

| Field | Details |
|---|---|
| **Program ID** | ZFI_GL_ALV_REPORT |
| **Type** | Custom ABAP Report |
| **Module** | SAP FI (Financial Accounting) |
| **Transaction** | SE38 / Custom T-Code |
| **SAP System** | SAP ECC 6.0 / S/4HANA |

---

## 📋 Problem Statement

Finance teams using SAP ERP need consolidated, flexible reports of General Ledger postings. Standard SAP transactions like FS10N lack custom layouts, color-coded analysis, and direct drill-down to source documents. This report solves that by providing a single interactive view of all GL transactions with instant visual analysis.

---

## ✅ Features

- **Flexible Selection Screen** — Filter by Company Code, Fiscal Year, Posting Period, GL Account range, and Posting Date
- **Color-Coded Display** — Debit entries highlighted in Red, Credit entries in Green at cell level
- **Subtotals by GL Account** — Automatic amount subtotals grouped per GL account
- **Drill-Down Navigation** — Double-click any Document Number to open FB03 (Display Accounting Document)
- **Dynamic Title** — ALV header auto-displays selected Company Code and Fiscal Year
- **Input Validation** — Company Code validated against T001 before data fetch
- **Export Ready** — Built-in ALV toolbar for Excel / PDF / Email export

---

## 🗄️ SAP Tables Used

| Table | Description |
|---|---|
| `BKPF` | Accounting Document Header |
| `BSEG` | Accounting Document Segment (Line Items) |
| `SKAT` | GL Account Short Text / Description |
| `SKA1` | GL Account Master (Chart of Accounts) |
| `T001` | Company Codes (used for input validation) |

---

## 🏗️ Program Structure

```
ZFI_GL_ALV_REPORT
│
├── TYPE declarations & internal tables
├── SELECTION-SCREEN (2 blocks)
├── AT SELECTION-SCREEN (validation)
├── START-OF-SELECTION
│   ├── FETCH_DATA       → SELECT from BKPF + BSEG + SKAT
│   ├── APPLY_COLORS     → Red/Green cell color coding
│   ├── BUILD_FIELDCAT   → ALV column definitions + hotspot
│   ├── BUILD_SORT       → Sort by GL Account with subtotals
│   ├── BUILD_LAYOUT     → Zebra, optimize, read-only
│   ├── BUILD_EVENTS     → TOP_OF_PAGE + USER_COMMAND
│   └── DISPLAY_ALV      → REUSE_ALV_GRID_DISPLAY call
│
├── TOP_OF_PAGE          → Report header with metadata
└── USER_COMMAND         → FB03 drill-down on double-click
```

---

## 🖥️ Screenshots

**Selection Screen**

![Selection Screen](screenshots/Screenshot_1_Selection_Screen.png)

**ALV Output — Color Coded with Subtotals**

![ALV Output](screenshots/Screenshot_2_ALV_Output.png)

**FB03 Drill-Down**

![FB03 Drilldown](screenshots/Screenshot_3_FB03_Drilldown.png)

---

## 📁 Repository Structure

```
ZFI-GL-ALV-Report/
│
├── ZFI_GL_ALV_REPORT.abap                        ← ABAP source code
├── ZFI_GL_ALV_Report_Capstone_Documentation.pdf  ← Project documentation
├── README.md                                     ← This file
└── screenshots/
    ├── Screenshot_1_Selection_Screen.png
    ├── Screenshot_2_ALV_Output.png
    └── Screenshot_3_FB03_Drilldown.png
```

---

## ⚙️ How to Run

1. Open **SE38** in your SAP system
2. Create a new program with name `ZFI_GL_ALV_REPORT`
3. Paste the code from `ZFI_GL_ALV_REPORT.abap`
4. **Activate** the program (Ctrl+F3)
5. **Execute** (F8) — Enter Company Code, Fiscal Year and click Execute

---

## 🚀 Future Improvements

- Migrate to OOP ALV using `CL_GUI_ALV_GRID`
- Add ALV Tree view (hierarchy: Company → GL Account → Postings)
- Dual fiscal period comparison with variance columns
- CDS View + AMDP rewrite for S/4HANA HANA performance
- BAdI enhancement point for pluggable business logic

---

## 👤 Author

| Field | Details |
|---|---|
| **Name** | Ankesh Kumar |
| **Roll Number** | 2305280 |
| **Batch / Program** | SAP ABAP Developer |
| **Institution** | KIIT University |
