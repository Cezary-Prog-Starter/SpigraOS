; ============================================================
;  SpigraOS  –  gui.asm
;  Extended GUI helpers (included/linked after kernel.asm)
;  Pure 16-bit real-mode assembly  |  VGA Mode 13h
; ============================================================
;
;  This file is a companion to kernel.asm.
;  It is shown in the "File Explorer" window in the OS and
;  can hold future GUI routines without bloating kernel.asm.
;
;  Currently a placeholder – extend freely.
; ============================================================

[BITS 16]

; ── gui_draw_checkbox ────────────────────────────────────────
; Draws a small 6×6 checkbox at (DI=x, SI=y)
; AL = 0 unchecked, 1 checked
; Colour constants from kernel.asm must be in scope.
;
; NOT called automatically; wire up from kernel.asm as needed.
gui_draw_checkbox:
    ret

; ── gui_draw_scrollbar ───────────────────────────────────────
; Stub – draws a vertical scrollbar track at fixed position.
gui_draw_scrollbar:
    ret

; ── gui_draw_progress ────────────────────────────────────────
; Stub – horizontal progress bar.
gui_draw_progress:
    ret
