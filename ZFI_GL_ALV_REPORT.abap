*&---------------------------------------------------------------------*
*& Report  : ZFI_GL_ALV_REPORT
*& Title   : GL Account Transaction Analysis Report
*& Author  : Ankesh Kumar | Roll No: 2305280 | Batch: SAP ABAP Developer
*& Date    : April 2026
*& Desc    : Custom ALV Report for GL Account Analysis using SAP FI Tables
*&           Features: Color coding, Subtotals, Hotspot drill-down to FB03
*&---------------------------------------------------------------------*

REPORT zfi_gl_alv_report
       LINE-SIZE 255
       NO STANDARD PAGE HEADING
       MESSAGE-ID oo.

*----------------------------------------------------------------------*
* TYPE POOL DECLARATIONS
*----------------------------------------------------------------------*
TYPE-POOLS: slis.

*----------------------------------------------------------------------*
* TABLES
*----------------------------------------------------------------------*
TABLES: bkpf,   " Accounting Document Header
        bseg,   " Accounting Document Segment
        ska1,   " GL Account Master (Chart of Accounts)
        skat,   " GL Account Short Text
        t001.   " Company Codes

*----------------------------------------------------------------------*
* TYPES
*----------------------------------------------------------------------*
TYPES: BEGIN OF ty_gl_report,
         bukrs    TYPE bkpf-bukrs,      " Company Code
         belnr    TYPE bkpf-belnr,      " Document Number
         gjahr    TYPE bkpf-gjahr,      " Fiscal Year
         monat    TYPE bkpf-monat,      " Posting Period
         budat    TYPE bkpf-budat,      " Posting Date
         bldat    TYPE bkpf-bldat,      " Document Date
         blart    TYPE bkpf-blart,      " Document Type
         bktxt    TYPE bkpf-bktxt,      " Document Header Text
         usnam    TYPE bkpf-usnam,      " Username
         hkont    TYPE bseg-hkont,      " GL Account
         txt20    TYPE skat-txt20,      " GL Account Description
         shkzg    TYPE bseg-shkzg,      " Debit/Credit Indicator
         dmbtr    TYPE bseg-dmbtr,      " Amount in Local Currency
         waers    TYPE bkpf-waers,      " Currency
         sgtxt    TYPE bseg-sgtxt,      " Item Text
         kostl    TYPE bseg-kostl,      " Cost Center
         color    TYPE slis_t_specialcol_alv, " Color table for ALV
       END OF ty_gl_report.

*----------------------------------------------------------------------*
* INTERNAL TABLES & WORK AREAS
*----------------------------------------------------------------------*
DATA: gt_gl_report   TYPE STANDARD TABLE OF ty_gl_report,
      gs_gl_report   TYPE ty_gl_report,
      gt_fieldcat    TYPE slis_t_fieldcat_alv,
      gs_fieldcat    TYPE slis_fieldcat_alv,
      gt_sort        TYPE slis_t_sortinfo_alv,
      gs_sort        TYPE slis_sortinfo_alv,
      gs_layout      TYPE slis_layout_alv,
      gs_print       TYPE slis_print_alv,
      gt_events      TYPE slis_t_event,
      gs_event       TYPE slis_alv_event,
      gs_color       TYPE slis_specialcol_alv,
      lt_color       TYPE slis_t_specialcol_alv.

DATA: gv_repid       TYPE sy-repid,
      gv_title       TYPE lvc_title,
      gv_lines       TYPE i.

*----------------------------------------------------------------------*
* SELECTION SCREEN
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE text-001.
  SELECT-OPTIONS: s_bukrs FOR bkpf-bukrs OBLIGATORY,   " Company Code
                  s_gjahr FOR bkpf-gjahr OBLIGATORY,   " Fiscal Year
                  s_monat FOR bkpf-monat,               " Posting Period
                  s_hkont FOR bseg-hkont,               " GL Account
                  s_budat FOR bkpf-budat,               " Posting Date
                  s_blart FOR bkpf-blart.               " Document Type
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE text-002.
  PARAMETERS: p_max TYPE i DEFAULT 10000.              " Max Records
SELECTION-SCREEN END OF BLOCK b2.

*----------------------------------------------------------------------*
* INITIALIZATION
*----------------------------------------------------------------------*
INITIALIZATION.
  text-001 = 'Selection Criteria'.
  text-002 = 'Processing Options'.
  gv_repid = sy-repid.

*----------------------------------------------------------------------*
* AT SELECTION-SCREEN
*----------------------------------------------------------------------*
AT SELECTION-SCREEN.
  " Validate Company Code
  SELECT SINGLE bukrs FROM t001
    INTO t001-bukrs
    WHERE bukrs IN s_bukrs.
  IF sy-subrc <> 0.
    MESSAGE 'Invalid Company Code entered.' TYPE 'E'.
  ENDIF.

*----------------------------------------------------------------------*
* START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.

  PERFORM fetch_data.

  IF gt_gl_report IS INITIAL.
    MESSAGE 'No data found for the given selection criteria.' TYPE 'I'.
    LEAVE PROGRAM.
  ENDIF.

  PERFORM apply_colors.
  PERFORM build_fieldcat.
  PERFORM build_sort.
  PERFORM build_layout.
  PERFORM build_events.
  PERFORM display_alv.

*&---------------------------------------------------------------------*
*&      Form  FETCH_DATA
*&---------------------------------------------------------------------*
FORM fetch_data.

  DATA: lt_bkpf TYPE STANDARD TABLE OF bkpf,
        ls_bkpf TYPE bkpf,
        lt_bseg TYPE STANDARD TABLE OF bseg,
        ls_bseg TYPE bseg,
        ls_skat TYPE skat,
        lv_ktopl TYPE t001-ktopl.

  " Step 1: Fetch document headers from BKPF
  SELECT * FROM bkpf
    INTO TABLE lt_bkpf
    UP TO p_max ROWS
    WHERE bukrs IN s_bukrs
      AND gjahr IN s_gjahr
      AND monat IN s_monat
      AND budat IN s_budat
      AND blart IN s_blart.

  IF sy-subrc <> 0 OR lt_bkpf IS INITIAL.
    RETURN.
  ENDIF.

  " Step 2: Fetch document line items from BSEG
  SELECT * FROM bseg
    INTO TABLE lt_bseg
    FOR ALL ENTRIES IN lt_bkpf
    WHERE bukrs = lt_bkpf-bukrs
      AND belnr = lt_bkpf-belnr
      AND gjahr = lt_bkpf-gjahr
      AND hkont IN s_hkont.

  IF sy-subrc <> 0 OR lt_bseg IS INITIAL.
    RETURN.
  ENDIF.

  " Step 3: Combine BKPF + BSEG and fetch GL descriptions
  LOOP AT lt_bseg INTO ls_bseg.

    READ TABLE lt_bkpf INTO ls_bkpf
      WITH KEY bukrs = ls_bseg-bukrs
               belnr = ls_bseg-belnr
               gjahr = ls_bseg-gjahr.

    IF sy-subrc = 0.

      " Fetch Chart of Accounts for the Company Code
      SELECT SINGLE ktopl FROM t001 INTO lv_ktopl
        WHERE bukrs = ls_bseg-bukrs.

      " Fetch GL Account description from SKAT
      SELECT SINGLE txt20 FROM skat
        INTO ls_skat-txt20
        WHERE spras = sy-langu
          AND ktopl = lv_ktopl       " Fixed: Using company's chart of accounts
          AND saknr = ls_bseg-hkont.

      " If not found, try without language filter
      IF sy-subrc <> 0.
        SELECT SINGLE txt20 FROM skat
          INTO ls_skat-txt20
          WHERE saknr = ls_bseg-hkont.
      ENDIF.

      " Populate report structure
      CLEAR gs_gl_report.
      gs_gl_report-bukrs  = ls_bseg-bukrs.
      gs_gl_report-belnr  = ls_bseg-belnr.
      gs_gl_report-gjahr  = ls_bseg-gjahr.
      gs_gl_report-monat  = ls_bkpf-monat.
      gs_gl_report-budat  = ls_bkpf-budat.
      gs_gl_report-bldat  = ls_bkpf-bldat.
      gs_gl_report-blart  = ls_bkpf-blart.
      gs_gl_report-bktxt  = ls_bkpf-bktxt.
      gs_gl_report-usnam  = ls_bkpf-usnam.
      gs_gl_report-hkont  = ls_bseg-hkont.
      gs_gl_report-txt20  = ls_skat-txt20.
      gs_gl_report-shkzg  = ls_bseg-shkzg.
      gs_gl_report-dmbtr  = ls_bseg-dmbtr.
      gs_gl_report-waers  = ls_bkpf-waers.
      gs_gl_report-sgtxt  = ls_bseg-sgtxt.
      gs_gl_report-kostl  = ls_bseg-kostl.

      APPEND gs_gl_report TO gt_gl_report.

    ENDIF.
  ENDLOOP.

  DESCRIBE TABLE gt_gl_report LINES gv_lines.
  MESSAGE |{ gv_lines } records fetched successfully.| TYPE 'S'.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  APPLY_COLORS
*&---------------------------------------------------------------------*
FORM apply_colors.
* Color Logic:
*   Debit  (S) = Red background   (color code 6)
*   Credit (H) = Green background (color code 5)

  LOOP AT gt_gl_report INTO gs_gl_report.

    CLEAR lt_color.
    CLEAR gs_color.

    CASE gs_gl_report-shkzg.
      WHEN 'S'.  " Debit
        gs_color-fieldname = 'DMBTR'.
        gs_color-color-col = 6.    " Red
        gs_color-color-int = 1.
        gs_color-color-inv = 0.
      WHEN 'H'.  " Credit
        gs_color-fieldname = 'DMBTR'.
        gs_color-color-col = 5.    " Green
        gs_color-color-int = 1.
        gs_color-color-inv = 0.
        
        " Invert amount so ALV Subtotals correctly offset debits and credits
        gs_gl_report-dmbtr = gs_gl_report-dmbtr * -1.
    ENDCASE.

    APPEND gs_color TO lt_color.
    gs_gl_report-color = lt_color.
    MODIFY gt_gl_report FROM gs_gl_report.

  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  BUILD_FIELDCAT
*&---------------------------------------------------------------------*
FORM build_fieldcat.

  DEFINE add_field.
    CLEAR gs_fieldcat.
    gs_fieldcat-fieldname    = &1.
    gs_fieldcat-seltext_m    = &2.
    gs_fieldcat-outputlen    = &3.
    gs_fieldcat-tabname      = 'GT_GL_REPORT'.
    gs_fieldcat-col_pos      = &4.
    gs_fieldcat-just         = &5.
    IF &6 = 'X'.
      gs_fieldcat-hotspot    = 'X'.
    ENDIF.
    IF &7 = 'X'.
      gs_fieldcat-do_sum     = 'X'.
    ENDIF.
    APPEND gs_fieldcat TO gt_fieldcat.
  END-OF-DEFINITION.

  "          Fieldname   Column Header         Len Pos Just HS  Sum
  add_field 'BUKRS'     'Company Code'          6   1  'C' ''  ''.
  add_field 'BELNR'     'Document No'          10   2  'C' 'X' ''.
  add_field 'GJAHR'     'Fiscal Year'           4   3  'C' ''  ''.
  add_field 'MONAT'     'Period'                3   4  'C' ''  ''.
  add_field 'BUDAT'     'Posting Date'         10   5  'C' ''  ''.
  add_field 'BLDAT'     'Doc Date'             10   6  'C' ''  ''.
  add_field 'BLART'     'Doc Type'              4   7  'C' ''  ''.
  add_field 'HKONT'     'GL Account'           10   8  'C' ''  ''.
  add_field 'TXT20'     'GL Description'       25   9  'L' ''  ''.
  add_field 'SHKZG'     'D/C'                   3  10  'C' ''  ''.
  add_field 'DMBTR'     'Amount'               16  11  'R' ''  'X'.
  add_field 'WAERS'     'Currency'              5  12  'C' ''  ''.
  add_field 'KOSTL'     'Cost Center'          10  13  'C' ''  ''.
  add_field 'SGTXT'     'Item Text'            30  14  'L' ''  ''.
  add_field 'USNAM'     'Posted By'            12  15  'L' ''  ''.
  add_field 'BKTXT'     'Header Text'          25  16  'L' ''  ''.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  BUILD_SORT
*&---------------------------------------------------------------------*
FORM build_sort.

  " Sort by GL Account, then Posting Date
  CLEAR gs_sort.
  gs_sort-fieldname  = 'HKONT'.
  gs_sort-tabname    = 'GT_GL_REPORT'.
  gs_sort-up         = 'X'.
  gs_sort-subtot     = 'X'.     " Subtotals by GL Account
  gs_sort-spos       = 1.
  APPEND gs_sort TO gt_sort.

  CLEAR gs_sort.
  gs_sort-fieldname  = 'BUDAT'.
  gs_sort-tabname    = 'GT_GL_REPORT'.
  gs_sort-up         = 'X'.
  gs_sort-spos       = 2.
  APPEND gs_sort TO gt_sort.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  BUILD_LAYOUT
*&---------------------------------------------------------------------*
FORM build_layout.

  gs_layout-zebra            = 'X'.    " Alternating row colors
  gs_layout-colwidth_optimize = 'X'.   " Auto-fit column widths
  gs_layout-coltab_fieldname = 'COLOR'." Use color table field
  gs_layout-detail_popup     = 'X'.    " Show detail in popup
  gs_layout-box_fieldname    = ' '.
  gs_layout-no_input         = 'X'.    " Read only
  gs_layout-get_selinfos     = 'X'.

  " Dynamic title showing selection
  gv_title = |GL Account Analysis | Company: { s_bukrs-low } | FY: { s_gjahr-low }|.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  BUILD_EVENTS
*&---------------------------------------------------------------------*
FORM build_events.

  " Register TOP-OF-PAGE event
  CLEAR gs_event.
  gs_event-name = slis_ev_top_of_page.
  gs_event-form = 'TOP_OF_PAGE'.
  APPEND gs_event TO gt_events.

  " Register user-command event (for hotspot/double-click)
  CLEAR gs_event.
  gs_event-name = slis_ev_user_command.
  gs_event-form = 'USER_COMMAND'.
  APPEND gs_event TO gt_events.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  DISPLAY_ALV
*&---------------------------------------------------------------------*
FORM display_alv.

  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY'
    EXPORTING
      i_callback_program       = gv_repid
      i_callback_user_command  = 'USER_COMMAND'
      i_callback_top_of_page   = 'TOP_OF_PAGE'
      i_grid_title             = gv_title
      it_fieldcat              = gt_fieldcat
      it_sort                  = gt_sort
      is_layout                = gs_layout
      it_events                = gt_events
      i_save                   = 'A'      " Allow save layout
      i_default                = 'X'
    TABLES
      t_outtab                 = gt_gl_report
    EXCEPTIONS
      program_error            = 1
      OTHERS                   = 2.

  IF sy-subrc <> 0.
    MESSAGE 'Error displaying ALV Grid.' TYPE 'E'.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  TOP_OF_PAGE
*&---------------------------------------------------------------------*
FORM top_of_page.

  DATA: lt_header TYPE slis_t_listheader,
        ls_header TYPE slis_listheader.

  " Line 1: Report Title
  CLEAR ls_header.
  ls_header-typ  = 'H'.
  ls_header-info = 'GL Account Transaction Analysis Report'.
  APPEND ls_header TO lt_header.

  " Line 2: Company & Fiscal Year
  CLEAR ls_header.
  ls_header-typ  = 'S'.
  ls_header-key  = 'Company Code: '.
  ls_header-info = s_bukrs-low.
  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ  = 'S'.
  ls_header-key  = 'Fiscal Year: '.
  ls_header-info = s_gjahr-low.
  APPEND ls_header TO lt_header.

  " Line 3: Record count and run date
  CLEAR ls_header.
  ls_header-typ  = 'A'.
  ls_header-key  = 'Records: '.
  ls_header-info = gv_lines.
  APPEND ls_header TO lt_header.

  CLEAR ls_header.
  ls_header-typ  = 'A'.
  ls_header-key  = 'Run Date: '.
  ls_header-info = sy-datum.
  APPEND ls_header TO lt_header.

  CALL FUNCTION 'REUSE_ALV_COMMENTARY_WRITE'
    EXPORTING
      it_list_commentary = lt_header.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  USER_COMMAND
*& Handles double-click and button clicks
*&---------------------------------------------------------------------*
FORM user_command USING r_ucomm     TYPE sy-ucomm
                        rs_selfield TYPE slis_selfield.

  DATA: ls_report TYPE ty_gl_report.

  " Handle double-click on Document Number (BELNR) — navigate to FB03
  IF rs_selfield-fieldname = 'BELNR' OR r_ucomm = '&IC1'.

    READ TABLE gt_gl_report INTO ls_report
      INDEX rs_selfield-tabindex.

    IF sy-subrc = 0 AND ls_report-belnr IS NOT INITIAL.

      " Call FB03 - Display Accounting Document
      CALL FUNCTION 'CALL_TRANSACTION_FB03'
        EXPORTING
          i_bukrs = ls_report-bukrs
          i_belnr = ls_report-belnr
          i_gjahr = ls_report-gjahr
        EXCEPTIONS
          OTHERS  = 1.

      " If function module not available, use standard call
      IF sy-subrc <> 0.
        SET PARAMETER ID 'BUK' FIELD ls_report-bukrs.
        SET PARAMETER ID 'BLN' FIELD ls_report-belnr.
        SET PARAMETER ID 'GJR' FIELD ls_report-gjahr.
        CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.
      ENDIF.

    ENDIF.

  ENDIF.

ENDFORM.

*---------------------------------------------------------------------*
* END OF PROGRAM: ZFI_GL_ALV_REPORT
*---------------------------------------------------------------------*
