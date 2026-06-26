; ============================================================
;  SpigraOS  –  Kernel v2.0
;  VGA Mode 13h  (320×200, 256 colours)
;  Pure 16-bit real-mode assembly
;  Features: GUI, Mouse, Keyboard cursor, File I/O, GM
; ============================================================

[BITS 16]
[ORG 0x0000]          ; loaded at 0x1000:0x0000

; ── Colour constants (VGA palette indices) ───────────────────
COL_BLACK       equ 0
COL_BLUE        equ 1
COL_GREEN       equ 2
COL_CYAN        equ 3
COL_RED         equ 4
COL_MAGENTA     equ 5
COL_BROWN       equ 6
COL_LGRAY       equ 7
COL_DGRAY       equ 8
COL_LBLUE       equ 9
COL_LGREEN      equ 10
COL_LCYAN       equ 11
COL_LRED        equ 12
COL_PINK        equ 13
COL_YELLOW      equ 14
COL_WHITE       equ 15
; Extended colours we'll set via palette
COL_DESKTOP     equ 16   ; teal-ish desktop
COL_WIN_BG      equ 17   ; window background (light)
COL_TITLE_BG    equ 18   ; window title bar
COL_TITLE_TXT   equ 19   ; title text (bright white)
COL_BTN_FACE    equ 20   ; button face
COL_BTN_SHADOW  equ 21   ; button shadow
COL_BTN_HILIGHT equ 22   ; button highlight
COL_TASKBAR     equ 23   ; taskbar
COL_ICON_BG     equ 24   ; icon body
COL_CURSOR_1    equ 25   ; mouse cursor main
COL_CURSOR_2    equ 26   ; mouse cursor shadow
COL_MENU_BG     equ 27   ; start-menu background
COL_RED2        equ 28   ; close-button red
COL_DARK_BORDER equ 29   ; dark window border
COL_START_GRN   equ 30   ; start-button green
COL_GRID        equ 31   ; desktop grid dots
COL_TOOLBAR     equ 32   ; GM toolbar
COL_CANVAS_BG   equ 33   ; GM canvas
COL_SEL_HILITE  equ 34   ; selection highlight
COL_TEXT_EDIT   equ 35   ; text edit bg
COL_STATUS_BAR  equ 36   ; status bar
; Wallpaper menu colours
COL_WP_BLUE     equ 37
COL_WP_GREEN    equ 38
COL_WP_RED      equ 39
COL_WP_PURPLE   equ 40
COL_WP_ORANGE   equ 41
COL_WP_GRAY     equ 42
COL_WP_PINK     equ 43
COL_WP_TEAL     equ 44

; ── Geometry ────────────────────────────────────────────────
SCR_W   equ 320
SCR_H   equ 200
VGA_SEG equ 0xA000

; ── Window positions ──────────────────────────────────────
W1_W    equ 160
W1_H    equ 110
W2_W    equ 140
W2_H    equ 90
W3_W    equ 200
W3_H    equ 140
W4_W    equ 220
W4_H    equ 160
W5_W    equ 240
W5_H    equ 150
TB_Y    equ 188
TB_H    equ 12
PAINT_CX    equ 4
PAINT_CY    equ 26
PAINT_CW    equ 160
PAINT_CH    equ 120
CMD_COLS    equ 38
CMD_ROWS    equ 17

; ── File I/O constants ──────────────────────────────────────
SECTOR_SIZE     equ 512
MAX_FILENAME    equ 12
MAX_FILES       equ 16

; ── Paint tool constants ────────────────────────────────────
PAINT_COLOR_COUNT equ 16    ; number of selectable colours
NP_LINE_W   equ 34          ; notepad line width (chars+null)
NP_LINES    equ 14          ; notepad visible lines
CMD_HIST    equ 17          ; cmd screen lines

; ── Wallpaper menu constants ──────────────────────────────
WP_MENU_W       equ 100
WP_MENU_H       equ 80

; ── Macros ──────────────────────────────────────────────────
%macro RECT 5
    mov ax, %5
    mov [rect_col], al
    mov ax, %1
    mov [rect_x], ax
    mov ax, %2
    mov [rect_y], ax
    mov ax, %3
    mov [rect_w], ax
    mov ax, %4
    mov [rect_h], ax
    call draw_rect
%endmacro

%macro HLINE 4
    push ax
    mov ax, %4
    mov [rect_col], al
    mov ax, %1
    mov [rect_x], ax
    add ax, %3
    dec ax
    mov [rect_x2], ax
    mov ax, %2
    mov [rect_y], ax
    call draw_hline
    pop ax
%endmacro

%macro VLINE 4
    push ax
    mov ax, %4
    mov [rect_col], al
    mov ax, %1
    mov [rect_x], ax
    mov ax, %2
    mov [rect_y], ax
    add ax, %3
    dec ax
    mov [rect_y2], ax
    call draw_vline
    pop ax
%endmacro

%macro call_draw_btn_border 4
    push ax
    push bx
    push cx
    push dx
    mov ax, %1
    mov bx, %2
    mov cx, %3
    mov dx, %4
    ; Top highlight
    push ax
    push bx
    push cx
    push dx
    mov [rect_col], byte COL_BTN_HILIGHT
    mov [rect_x], ax
    mov [rect_y], bx
    add ax, cx
    dec ax
    mov [rect_x2], ax
    call draw_hline
    pop dx
    pop cx
    pop bx
    pop ax
    ; Left highlight
    push ax
    push bx
    push cx
    push dx
    mov [rect_col], byte COL_BTN_HILIGHT
    mov [rect_x], ax
    mov [rect_y], bx
    add bx, dx
    dec bx
    mov [rect_y2], bx
    call draw_vline
    pop dx
    pop cx
    pop bx
    pop ax
    ; Bottom shadow
    push ax
    push bx
    push cx
    push dx
    mov [rect_col], byte COL_BTN_SHADOW
    add bx, dx
    dec bx
    mov [rect_y], bx
    mov [rect_x], ax
    add ax, cx
    dec ax
    mov [rect_x2], ax
    call draw_hline
    pop dx
    pop cx
    pop bx
    pop ax
    ; Right shadow
    push ax
    push bx
    push cx
    push dx
    mov [rect_col], byte COL_BTN_SHADOW
    add ax, cx
    dec ax
    mov [rect_x], ax
    mov [rect_y], bx
    add bx, dx
    dec bx
    mov [rect_y2], bx
    call draw_vline
    pop dx
    pop cx
    pop bx
    pop ax
    pop dx
    pop cx
    pop bx
    pop ax
%endmacro


; ╔══════════════════════════════════════════════════════════╗
; ║                      ENTRY POINT                        ║
; ╚══════════════════════════════════════════════════════════╝
kernel_start:
    ; Set up segments
    mov ax, cs
    mov ds, ax
    mov ss, ax
    mov sp, 0xFFFC

    ; Interrupts must be ON for BIOS calls
    sti

    ; Set VGA Mode 13h
    mov ax, 0x0013
    int 0x10

    ; Point ES at VGA framebuffer for all drawing routines
    mov ax, 0xA000
    mov es, ax

    ; Set up custom palette
    call setup_palette

    ; Enable PS/2 mouse via INT 15h / AX=C205h
    call mouse_init

    ; Install IRQ12 (mouse) handler at INT 74h
    call install_mouse_irq

    ; Initialize file system
    call init_file_system

    ; Init window positions
    call init_window_positions

    ; Initial render
    call render_desktop

; ── Main event loop ──────────────────────────────────────
.main_loop:
    call mouse_poll
    ; Handle window dragging
    cmp byte [drag_active], 1
    jne .no_drag
    call handle_drag
    jmp .do_redraw
.no_drag:
    ; Handle paint canvas hold (draw while mouse held)
    cmp byte [mouse_btn], 1
    jne .no_paint_hold
    cmp byte [w4_hidden], 0
    jne .no_paint_hold
    call handle_paint_click
.no_paint_hold:
    call keyboard_poll
    test ax, ax       ; AX=0 = no key
    jz  .check_mouse

    ; AH = scancode (from INT 16h AH=00h)
    cmp ah, 0x01
    je  .halt

    ; Tab 0x0F: toggle acceleration
    cmp ah, 0x0F
    je  .toggle_tab

    ; Route printable keys + backspace + enter to focused window
    cmp byte [np_focus], 1
    je  .route_notepad
    cmp byte [cmd_focus], 1
    je  .route_cmd
    jmp .global_keys
.route_notepad:
    call handle_notepad_key
    jmp .do_redraw
.route_cmd:
    call handle_cmd_key
    jmp .do_redraw
.global_keys:

    ; Left Ctrl make=0x1D break=0x9D
    cmp ah, 0x1D
    je  .ctrl_down
    cmp ah, 0x9D
    je  .ctrl_up

    ; Left Shift make=0x2A break=0xAA
    cmp ah, 0x2A
    je  .lshift_down
    cmp ah, 0xAA
    je  .lshift_up

    ; Left Alt make=0x38 break=0xB8
    cmp ah, 0x38
    je  .lalt_down
    cmp ah, 0xB8
    je  .lalt_up

    ; Right Shift make=0x36 break=0xB6 (used as Right Alt / RMB)
    cmp ah, 0x36
    je  .rshift_down
    cmp ah, 0xB6
    je  .rshift_up

    ; Arrow keys - always active
    cmp ah, 0x48
    je  .key_up
    cmp ah, 0x50
    je  .key_down
    cmp ah, 0x4B
    je  .key_left
    cmp ah, 0x4D
    je  .key_right

    ; 'S' key (0x1F) = shutdown prompt if Ctrl+Shift held
    cmp ah, 0x1F
    je  .check_shutdown

    ; Break codes: reset accel
    test ah, 0x80
    jnz .key_release
    jmp .check_mouse

.ctrl_down:
    mov byte [ctrl_held], 1
    jmp .check_mouse

.ctrl_up:
    mov byte [ctrl_held], 0
    jmp .check_mouse

.lshift_down:
    mov byte [lshift_held], 1
    jmp .check_mouse

.lshift_up:
    mov byte [lshift_held], 0
    jmp .check_mouse

.lalt_down:
    mov byte [lalt_held], 1
    jmp .check_mouse

.lalt_up:
    mov byte [lalt_held], 0
    jmp .check_mouse

.rshift_down:
    ; LAlt+RShift combo = cycle desktop background colour
    cmp byte [lalt_held], 1
    jne .rshift_rmb
    inc byte [desktop_col]
    jmp .do_redraw        ; redraw immediately

.rshift_rmb:
    ; RShift alone = RMB (shift_click)
    mov byte [rmb_held], 1
    jmp .check_mouse

.rshift_up:
    mov byte [rmb_held], 0
    jmp .check_mouse

.toggle_tab:
    xor byte [tab_mode], 1
    mov byte [key_speed], 1
    mov byte [key_delay], 0
    jmp .check_mouse

.key_release:
    mov byte [key_speed], 1
    mov byte [key_delay], 0
    jmp .check_mouse

.check_shutdown:
    cmp byte [ctrl_held], 1
    jne .check_mouse
    cmp byte [lshift_held], 1
    jne .check_mouse
    jmp shutdown_prompt

.key_up:
    call accel_cursor
    mov ax, [mouse_y]
    push cx
    xor cx, cx
    mov cl, [cur_step]
    sub ax, cx
    pop cx
    jns .ku_ok
    xor ax, ax
.ku_ok:
    mov [mouse_y], ax
    jmp .do_redraw

.key_down:
    call accel_cursor
    mov ax, [mouse_y]
    push cx
    xor cx, cx
    mov cl, [cur_step]
    add ax, cx
    pop cx
    cmp ax, SCR_H-1
    jle .kd_ok
    mov ax, SCR_H-1
.kd_ok:
    mov [mouse_y], ax
    jmp .do_redraw

.key_left:
    call accel_cursor
    mov ax, [mouse_x]
    push cx
    xor cx, cx
    mov cl, [cur_step]
    sub ax, cx
    pop cx
    jns .kl_ok
    xor ax, ax
.kl_ok:
    mov [mouse_x], ax
    jmp .do_redraw

.key_right:
    call accel_cursor
    mov ax, [mouse_x]
    push cx
    xor cx, cx
    mov cl, [cur_step]
    add ax, cx
    pop cx
    cmp ax, SCR_W-1
    jle .kr_ok
    mov ax, SCR_W-1
.kr_ok:
    mov [mouse_x], ax
    jmp .do_redraw

.check_mouse:
    ; Detect left click (button down this frame, was up last frame)
    ; OR right-click (rmb_held)
    mov al, [mouse_btn]
    test al, al
    jnz .mouse_click_check
    mov al, [rmb_held]
    test al, al
    jnz .mouse_click_check
    jmp .no_click
.mouse_click_check:
    ; Was button already down last frame?
    mov al, [mouse_btn_prev]
    test al, al
    jnz .no_click
    mov al, [rmb_prev]
    test al, al
    jnz .no_click
    
    ; Check if RMB for wallpaper menu
    mov al, [rmb_held]
    test al, al
    jnz .wallpaper_menu
    
    call handle_click
    jmp .after_click

.wallpaper_menu:
    call handle_wallpaper_menu
.after_click:
    mov al, [mouse_btn]
    mov [mouse_btn_prev], al
    mov al, [rmb_held]
    mov [rmb_prev], al
    jmp .do_redraw      ; always redraw after any click/action

.no_click:
    mov al, [mouse_btn]
    mov [mouse_btn_prev], al
    mov al, [rmb_held]
    mov [rmb_prev], al

    ; Only redraw if mouse moved
    mov ax, [mouse_x]
    cmp ax, [last_mouse_x]
    jne .do_redraw
    mov ax, [mouse_y]
    cmp ax, [last_mouse_y]
    je  .main_loop

.do_redraw:
    mov ax, [mouse_x]
    mov [last_mouse_x], ax
    mov ax, [mouse_y]
    mov [last_mouse_y], ax
    call render_desktop
    jmp .main_loop

.halt:
    cli
    hlt
    jmp .halt

shutdown_prompt:
    cli
    hlt
    jmp shutdown_prompt

; ── accel_cursor ─────────────────────────────────────────
; Updates cur_step based on how long a key has been held.
; Short press = 1px, long press accelerates up to 8px.
accel_cursor:
    push ax
    ; Increment hold counter
    inc byte [key_delay]
    ; Every 6 frames held, increase speed by 1 (up to 8)
    mov al, [key_delay]
    cmp al, 6
    jl  .ac_done
    mov byte [key_delay], 0
    mov al, [key_speed]
    cmp al, 8
    jge .ac_cap
    inc al
    mov [key_speed], al
.ac_cap:
.ac_done:
    mov al, [key_speed]
    xor ah, ah
    mov [cur_step], al
    pop ax
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║                   PALETTE SETUP                         ║
; ╚══════════════════════════════════════════════════════════╝
setup_palette:
    ; Standard 16 colours already in place, set extras 16-36
    ; Format: DAC write → port 0x3C8 (index), 0x3C9 (R,G,B × 0-63)

    mov dx, 0x3C8
    mov al, 16          ; start at index 16
    out dx, al

    mov dx, 0x3C9

    ; 16 COL_DESKTOP  soft green
    mov al, 8
    out dx, al
    mov al, 35
    out dx, al
    mov al, 12
    out dx, al

    ; 17 COL_WIN_BG  light silver
    mov al, 50
    out dx, al
    mov al, 50
    out dx, al
    mov al, 55
    out dx, al

    ; 18 COL_TITLE_BG  deep blue
    mov al, 0 
    out dx, al
    mov al, 0 
    out dx, al
    mov al, 42
    out dx, al

    ; 19 COL_TITLE_TXT  near white
    mov al, 60
    out dx, al
    mov al, 60
    out dx, al
    mov al, 63
    out dx, al

    ; 20 COL_BTN_FACE  medium gray
    mov al, 44
    out dx, al
    mov al, 44
    out dx, al
    mov al, 44
    out dx, al

    ; 21 COL_BTN_SHADOW  dark gray
    mov al, 20
    out dx, al
    mov al, 20
    out dx, al
    mov al, 20
    out dx, al

    ; 22 COL_BTN_HILIGHT  white
    mov al, 63
    out dx, al
    mov al, 63
    out dx, al
    mov al, 63
    out dx, al

    ; 23 COL_TASKBAR  navy
    mov al, 0 
    out dx, al
    mov al, 0 
    out dx, al
    mov al, 32
    out dx, al

    ; 24 COL_ICON_BG  yellow-ish
    mov al, 55
    out dx, al
    mov al, 50
    out dx, al
    mov al, 0 
    out dx, al

    ; 25 COL_CURSOR_1  white
    mov al, 63
    out dx, al
    mov al, 63
    out dx, al
    mov al, 63
    out dx, al

    ; 26 COL_CURSOR_2  black shadow
    mov al, 0 
    out dx, al
    mov al, 0 
    out dx, al
    mov al, 0 
    out dx, al

    ; 27 COL_MENU_BG  very light
    mov al, 58
    out dx, al
    mov al, 58
    out dx, al
    mov al, 58
    out dx, al

    ; 28 COL_RED2  vivid red
    mov al, 63
    out dx, al
    mov al, 0 
    out dx, al
    mov al, 0 
    out dx, al

    ; 29 COL_DARK_BORDER  very dark
    mov al, 8 
    out dx, al
    mov al, 8 
    out dx, al
    mov al, 8 
    out dx, al

    ; 30 COL_START_GRN  green
    mov al, 0 
    out dx, al
    mov al, 40
    out dx, al
    mov al, 0 
    out dx, al

    ; 31 COL_GRID  slightly lighter than desktop
    mov al, 0 
    out dx, al
    mov al, 26
    out dx, al
    mov al, 32
    out dx, al

    ; 32 COL_TOOLBAR
    mov al, 42
    out dx, al
    mov al, 42
    out dx, al
    mov al, 48
    out dx, al

    ; 33 COL_CANVAS_BG
    mov al, 55
    out dx, al
    mov al, 55
    out dx, al
    mov al, 55
    out dx, al

    ; 34 COL_SEL_HILITE
    mov al, 63
    out dx, al
    mov al, 50
    out dx, al
    mov al, 0 
    out dx, al

    ; 35 COL_TEXT_EDIT
    mov al, 63
    out dx, al
    mov al, 63
    out dx, al
    mov al, 63
    out dx, al

    ; 36 COL_STATUS_BAR
    mov al, 35
    out dx, al
    mov al, 35
    out dx, al
    mov al, 40
    out dx, al

    ret

; ╔══════════════════════════════════════════════════════════╗
; ║              FILE SYSTEM (RAM-based)                    ║
; ╚══════════════════════════════════════════════════════════╝
init_file_system:
    mov byte [file_count], 0
    mov byte [current_drive], 0
    ret

; ── save_file_to_disk ────────────────────────────────────
; SI = filename ptr, DI = data ptr, CX = data length
; Returns: AX = 0 success, AX = 1 fail
save_file_to_disk:
    push bx
    push dx
    push si
    push di
    push cx

    ; Try floppy first (drive 0), then USB/HDD (drive 0x80)
    mov dl, 0
    call detect_media
    jnc .media_ok
    mov dl, 0x80
    call detect_media
    jc  .save_fail

.media_ok:
    mov [current_drive], dl

    ; Write to sector 2+ (sector 1 = boot/kernel reserved)
    call write_file_table
    jc  .save_fail

    call write_file_data
    jc  .save_fail

    xor ax, ax
    jmp .save_done

.save_fail:
    mov ax, 1

.save_done:
    pop cx
    pop di
    pop si
    pop dx
    pop bx
    ret

; ── detect_media ─────────────────────────────────────────
; DL = drive number, Returns CF=0 if ready
detect_media:
    push ax
    push dx
    mov ah, 0x00        ; Reset disk
    int 0x13
    jc  .no_media
    mov ah, 0x02        ; Test read sector 1
    mov al, 1
    mov ch, 0
    mov cl, 1
    mov dh, 0
    int 0x13
.no_media:
    pop dx
    pop ax
    ret

; ── write_file_table ─────────────────────────────────────
write_file_table:
    push ax
    push bx
    push cx
    push dx
    push es

    mov ax, cs
    mov es, ax
    mov bx, file_table_buffer

    ; Build file table entry
    mov al, [file_count]
    mov ah, MAX_FILENAME
    mul ah
    mov di, ax

    ; Copy filename (up to 11 chars + null)
    push si
    mov cx, MAX_FILENAME
.copy_name:
    lodsb
    mov [es:bx+di], al
    inc di
    loop .copy_name
    pop si

    ; Set sector location
    mov al, [file_count]
    mov bl, 4
    mul bl
    add al, 3
    mov [es:bx+di], al

    ; Set size
    mov [es:bx+di+1], cx

    inc byte [file_count]

    ; Write table to sector 2
    mov ah, 0x03
    mov al, 1
    mov ch, 0
    mov cl, 2
    mov dh, 0
    mov dl, [current_drive]
    int 0x13

    pop es
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── write_file_data ──────────────────────────────────────
write_file_data:
    push ax
    push bx
    push cx
    push dx
    push es

    mov ax, cs
    mov es, ax

    ; Calculate target sector
    mov al, [file_count]
    dec al
    mov bl, 4
    mul bl
    add al, 3
    mov cl, al
    mov ch, 0

    ; Calculate sector count
    mov ax, cx
    add ax, SECTOR_SIZE - 1
    shr ax, 9
    mov al, ah
    xor ah, ah

    mov bx, di
    mov ah, 0x03
    mov dh, 0
    mov dl, [current_drive]
    int 0x13

    pop es
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── load_file_from_disk ──────────────────────────────────
; SI = filename ptr
; Returns: DI = data ptr, CX = size, AX = 0 success
load_file_from_disk:
    push bx
    push dx
    push si

    call read_file_table
    jc  .load_fail

    mov cx, [file_count]
    test cx, cx
    jz  .load_fail

    mov bx, file_table_buffer

.find_loop:
    push cx
    push si
    push bx
    mov cx, MAX_FILENAME
    repe cmpsb
    pop bx
    pop si
    je  .found
    add bx, MAX_FILENAME + 2
    pop cx
    loop .find_loop
    jmp .load_fail

.found:
    pop cx
    mov cl, [bx+MAX_FILENAME]
    mov ch, 0
    mov dh, [bx+MAX_FILENAME+1]
    mov dl, [current_drive]

    push es
    mov ax, cs
    mov es, ax
    mov bx, file_data_buffer
    mov ah, 0x02
    mov al, dh
    int 0x13
    pop es
    jc  .load_fail

    mov di, file_data_buffer
    mov cx, [bx+MAX_FILENAME+1]
    shl cx, 9
    xor ax, ax
    jmp .load_done

.load_fail:
    mov ax, 1

.load_done:
    pop si
    pop dx
    pop bx
    ret

; ── read_file_table ──────────────────────────────────────
read_file_table:
    push ax
    push bx
    push cx
    push dx
    push es

    mov ax, cs
    mov es, ax
    mov bx, file_table_buffer
    mov ah, 0x02
    mov al, 1
    mov ch, 0
    mov cl, 2
    mov dh, 0
    mov dl, [current_drive]
    int 0x13

    pop es
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║                   RENDER DESKTOP                        ║
; ╚══════════════════════════════════════════════════════════╝
render_desktop:
    ; Draw desktop background based on style
    cmp byte [desktop_style], 1
    je .gradient
    cmp byte [desktop_style], 2
    je .pattern
    
    ; Solid color
    mov al, [desktop_col]
    mov [rect_col], al
    mov word [rect_x], 0
    mov word [rect_y], 0
    mov word [rect_w], SCR_W
    mov word [rect_h], SCR_H
    call draw_rect
    jmp .after_bg

.gradient:
    call draw_gradient_bg
    jmp .after_bg

.pattern:
    call draw_pattern_bg

.after_bg:
    call draw_grid
    call draw_icons

    cmp byte [w1_hidden], 0
    jne .rd_skip_w1
    call draw_window1
.rd_skip_w1:
    cmp byte [w2_hidden], 0
    jne .rd_skip_w2
    call draw_window2
.rd_skip_w2:
    cmp byte [w3_hidden], 0
    jne .rd_skip_w3
    call draw_window3
.rd_skip_w3:
    cmp byte [w4_hidden], 0
    jne .rd_skip_w4
    call draw_window4
.rd_skip_w4:
    cmp byte [w5_hidden], 0
    jne .rd_skip_w5
    call draw_window5
.rd_skip_w5:
    
    ; Draw wallpaper menu if active
    cmp byte [wp_menu_active], 1
    jne .no_wp_menu
    call draw_wp_menu
.no_wp_menu:
    
    call draw_taskbar
    call draw_cursor
    ret

; ──────────────────────────────────────────────────────────
;  Dot grid on desktop
; ──────────────────────────────────────────────────────────
draw_grid:
    mov bx, 16          ; y = 16
.row:
    cmp bx, TB_Y
    jge .done
    mov cx, 16          ; x = 16
.col:
    cmp cx, SCR_W
    jge .next_row
    push bx
    push cx
    mov ax, bx
    mov di, SCR_W
    mul di
    add ax, cx
    mov di, ax
    mov ax, VGA_SEG
    mov es, ax
    mov byte [es:di], COL_GRID
    pop cx
    pop bx
    add cx, 16
    jmp .col
.next_row:
    add bx, 16
    jmp .row
.done:
    ret

; ── draw_gradient_bg ─────────────────────────────────────
draw_gradient_bg:
    push ax
    push bx
    push cx
    push dx
    push di
    mov ax, 0xA000
    mov es, ax
    mov bx, 0
.grad_y:
    cmp bx, SCR_H
    jge .grad_done
    mov ax, bx
    shr ax, 3
    add al, [desktop_col]
    and al, 0x3F
    mov dl, al
    mov ax, bx
    mov cx, 320
    mul cx
    mov di, ax
    mov cx, SCR_W
.grad_x:
    mov [es:di], dl
    inc di
    loop .grad_x
    inc bx
    jmp .grad_y
.grad_done:
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── draw_pattern_bg ──────────────────────────────────────
draw_pattern_bg:
    push ax
    push bx
    push cx
    push dx
    push di
    mov ax, 0xA000
    mov es, ax
    mov bx, 0
.pat_y:
    cmp bx, SCR_H
    jge .pat_done
    mov ax, bx
    mov cx, 320
    mul cx
    mov di, ax
    mov cx, SCR_W
    push bx
.pat_x:
    mov ax, bx
    add ax, cx
    dec ax
    and ax, 0x08
    jz .pat_dark
    mov al, [desktop_col]
    jmp .pat_set
.pat_dark:
    mov al, [desktop_col]
    add al, 2
.pat_set:
    mov [es:di], al
    inc di
    dec cx
    jnz .pat_x
    pop bx
    inc bx
    jmp .pat_y
.pat_done:
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── Desktop Icons ─────────────────────────────────────────
; ── Icons: PC, Files, Trash, Notepad, Paint, CMD ────────────
draw_icons:
    call draw_icon_computer
    call draw_icon_folder
    call draw_icon_trash
    call draw_icon_notepad
    call draw_icon_paint
    call draw_icon_cmd
    ret

draw_icon_body:             ; AL=color CX=x BX=y, draws 26x20 icon body
    mov [rect_col], al
    mov [rect_x], cx
    mov [rect_y], bx
    mov word [rect_w], 26
    mov word [rect_h], 20
    call draw_rect
    mov byte [rect_col], COL_DARK_BORDER
    mov [rect_x], cx
    mov [rect_y], bx
    mov word [rect_w], 26
    mov word [rect_h], 20
    call draw_rect_border
    ret

draw_icon_computer:
    mov cx, 4 & 0xFFFF
    mov bx, 6
    mov al, COL_BTN_FACE
    call draw_icon_body
    RECT 7, 9, 18, 11, COL_TITLE_BG
    RECT 14, 26, 4, 2, COL_BTN_SHADOW
    RECT 10, 28, 12, 2, COL_BTN_SHADOW
    mov cx, 4
    mov bx, 28
    mov si, str_icon_pc
    mov al, COL_WHITE
    call draw_string
    ret

draw_icon_folder:
    mov cx, 4
    mov bx, 48
    mov al, COL_ICON_BG
    call draw_icon_body
    RECT 4, 46, 8, 3, COL_ICON_BG
    mov cx, 4
    mov bx, 70
    mov si, str_icon_files
    mov al, COL_WHITE
    call draw_string
    ret

draw_icon_trash:
    mov cx, 4
    mov bx, 90
    mov al, COL_LGRAY
    call draw_icon_body
    RECT 4, 88, 26, 3, COL_LGRAY
    HLINE 9,  94, 14, COL_DARK_BORDER
    HLINE 9,  98, 14, COL_DARK_BORDER
    HLINE 9, 102, 14, COL_DARK_BORDER
    mov cx, 4
    mov bx, 112
    mov si, str_icon_trash
    mov al, COL_WHITE
    call draw_string
    ret

draw_icon_notepad:          ; yellow notepad icon
    mov cx, 4
    mov bx, 132
    mov al, COL_YELLOW
    call draw_icon_body
    HLINE 8, 136, 16, COL_DARK_BORDER
    HLINE 8, 140, 16, COL_DARK_BORDER
    HLINE 8, 144, 16, COL_DARK_BORDER
    HLINE 8, 148, 10, COL_DARK_BORDER
    mov cx, 4
    mov bx, 154
    mov si, str_icon_notepad
    mov al, COL_WHITE
    call draw_string
    ret

draw_icon_paint:            ; cyan palette icon
    mov cx, 4
    mov bx, 174
    mov al, COL_LCYAN
    call draw_icon_body
    RECT 7, 178, 6, 6, COL_LRED
    RECT 15, 178, 6, 6, COL_LGREEN
    RECT 7, 186, 6, 6, COL_LBLUE
    RECT 15, 186, 6, 6, COL_YELLOW
    mov cx, 4
    mov bx, 196
    mov si, str_icon_paint
    mov al, COL_WHITE
    call draw_string
    ret

draw_icon_cmd:              ; black terminal icon
    mov cx, 4
    mov bx, 216
    mov al, COL_BLACK
    call draw_icon_body
    RECT 7, 220, 4, 2, COL_LGREEN
    RECT 13, 220, 10, 2, COL_LGRAY
    RECT 7, 224, 7, 2, COL_LGRAY
    RECT 7, 228, 14, 2, COL_LGRAY
    mov cx, 4
    mov bx, 238
    mov si, str_icon_cmd
    mov al, COL_WHITE
    call draw_string
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║   GENERIC WINDOW HELPER – draws title bar + close btn   ║
; ╚══════════════════════════════════════════════════════════╝
; Call with: [win_x],[win_y] set, CX=W, DX=H, SI=title str
draw_win_frame:
    ; Reads from [win_x],[win_y],[win_w],[win_h],[SI]=title string
    push ax
    push bx
    push cx
    push dx

    ; ── Drop shadow (dark rect offset +4,+4) ─────────────────
    mov ax, [win_x]
    add ax, 4
    mov [rect_x], ax
    mov ax, [win_y]
    add ax, 4
    mov [rect_y], ax
    mov ax, [win_w]
    mov [rect_w], ax
    mov ax, [win_h]
    mov [rect_h], ax
    mov byte [rect_col], COL_DARK_BORDER
    call draw_rect

    ; ── Window body ──────────────────────────────────────────
    mov ax, [win_x]
    mov [rect_x], ax
    mov ax, [win_y]
    mov [rect_y], ax
    mov ax, [win_w]
    mov [rect_w], ax
    mov ax, [win_h]
    mov [rect_h], ax
    mov byte [rect_col], COL_WIN_BG
    call draw_rect

    ; ── Win95-style 3D outer border ──────────────────────────
    ; Top + Left = bright highlight
    mov ax, [win_x]
    mov [rect_x], ax
    mov ax, [win_y]
    mov [rect_y], ax
    mov ax, [win_w]
    mov [rect_w], ax
    mov word [rect_h], 1
    mov byte [rect_col], COL_BTN_HILIGHT
    call draw_rect                      ; top
    mov ax, [win_x]
    mov [rect_x], ax
    mov ax, [win_y]
    mov [rect_y], ax
    mov word [rect_w], 1
    mov ax, [win_h]
    mov [rect_h], ax
    call draw_rect                      ; left
    ; Bottom + Right = dark shadow
    mov ax, [win_x]
    mov [rect_x], ax
    mov ax, [win_y]
    add ax, [win_h]
    dec ax
    mov [rect_y], ax
    mov ax, [win_w]
    mov [rect_w], ax
    mov word [rect_h], 1
    mov byte [rect_col], COL_BTN_SHADOW
    call draw_rect                      ; bottom
    mov ax, [win_x]
    add ax, [win_w]
    dec ax
    mov [rect_x], ax
    mov ax, [win_y]
    mov [rect_y], ax
    mov word [rect_w], 1
    mov ax, [win_h]
    mov [rect_h], ax
    call draw_rect                      ; right

    ; ── Inner border (1px inside outer) ──────────────────────
    mov ax, [win_x]
    inc ax
    mov [rect_x], ax
    mov ax, [win_y]
    inc ax
    mov [rect_y], ax
    mov ax, [win_w]
    sub ax, 2
    mov [rect_w], ax
    mov word [rect_h], 1
    mov byte [rect_col], COL_BTN_FACE
    call draw_rect
    mov ax, [win_x]
    inc ax
    mov [rect_x], ax
    mov ax, [win_y]
    inc ax
    mov [rect_y], ax
    mov word [rect_w], 1
    mov ax, [win_h]
    sub ax, 2
    mov [rect_h], ax
    call draw_rect
    mov ax, [win_x]
    inc ax
    mov [rect_x], ax
    mov ax, [win_y]
    add ax, [win_h]
    sub ax, 2
    mov [rect_y], ax
    mov ax, [win_w]
    sub ax, 2
    mov [rect_w], ax
    mov word [rect_h], 1
    mov byte [rect_col], COL_DARK_BORDER
    call draw_rect
    mov ax, [win_x]
    add ax, [win_w]
    sub ax, 2
    mov [rect_x], ax
    mov ax, [win_y]
    inc ax
    mov [rect_y], ax
    mov word [rect_w], 1
    mov ax, [win_h]
    sub ax, 2
    mov [rect_h], ax
    call draw_rect

    ; ── Title bar ────────────────────────────────────────────
    mov ax, [win_x]
    add ax, 2
    mov [rect_x], ax
    mov ax, [win_y]
    add ax, 2
    mov [rect_y], ax
    mov ax, [win_w]
    sub ax, 4
    mov [rect_w], ax
    mov word [rect_h], 11
    mov byte [rect_col], COL_TITLE_BG
    call draw_rect

    ; ── Title bar gradient stripes (3 horizontal lines) ──────
    mov ax, [win_x]
    add ax, 2
    mov [rect_x], ax
    mov ax, [win_y]
    add ax, 3
    mov [rect_y], ax
    mov ax, [win_w]
    sub ax, 4
    mov [rect_w], ax
    mov word [rect_h], 1
    mov byte [rect_col], COL_LBLUE
    call draw_rect
    mov ax, [win_y]
    add ax, 5
    mov [rect_y], ax
    call draw_rect
    mov ax, [win_y]
    add ax, 7
    mov [rect_y], ax
    call draw_rect
    mov ax, [win_y]
    add ax, 9
    mov [rect_y], ax
    call draw_rect

    ; ── Title text ───────────────────────────────────────────
    mov cx, [win_x]
    add cx, 5
    mov bx, [win_y]
    add bx, 4
    mov al, COL_TITLE_TXT
    call draw_string

    ; ── Close button (red square in title bar) ───────────────
    mov ax, [win_x]
    add ax, [win_w]
    sub ax, 13
    mov [rect_x], ax
    mov ax, [win_y]
    add ax, 3
    mov [rect_y], ax
    mov word [rect_w], 10
    mov word [rect_h], 8
    mov byte [rect_col], COL_RED2
    call draw_rect
    ; Close button border
    mov ax, [win_x]
    add ax, [win_w]
    sub ax, 13
    mov [rect_x], ax
    mov ax, [win_y]
    add ax, 3
    mov [rect_y], ax
    mov word [rect_w], 10
    mov word [rect_h], 8
    mov byte [rect_col], COL_DARK_BORDER
    call draw_rect_border
    ; X mark
    mov bx, [win_x]
    add bx, [win_w]
    sub bx, 12
    mov ax, [win_y]
    add ax, 4
    call draw_close_x_generic

    pop dx
    pop cx
    pop bx
    pop ax
    ret

draw_close_x_generic:   ; BX=x of close btn left edge, AX=y top
    ; Draws a white X: top-left to bottom-right + top-right to bottom-left
    ; 6 wide x 6 tall
    push ax
    push bx
    push cx
    push di
    push es
    mov cx, ax
    mov ax, VGA_SEG
    mov es, ax
    ; row 0: pixels at col 0 and col 5
    mov ax, cx
    mov di, 320
    mul di
    add ax, bx
    mov di, ax
    mov byte [es:di],   COL_WHITE
    mov byte [es:di+5], COL_WHITE
    ; row 1: col 1 and col 4
    mov ax, cx
    inc ax
    mov di, 320
    mul di
    add ax, bx
    inc ax
    mov di, ax
    mov byte [es:di],   COL_WHITE
    mov byte [es:di+3], COL_WHITE
    ; row 2: col 2 and col 3
    mov ax, cx
    add ax, 2
    mov di, 320
    mul di
    add ax, bx
    add ax, 2
    mov di, ax
    mov byte [es:di],   COL_WHITE
    mov byte [es:di+1], COL_WHITE
    ; row 3: col 2 and col 3
    mov ax, cx
    add ax, 3
    mov di, 320
    mul di
    add ax, bx
    add ax, 2
    mov di, ax
    mov byte [es:di],   COL_WHITE
    mov byte [es:di+1], COL_WHITE
    ; row 4: col 1 and col 4
    mov ax, cx
    add ax, 4
    mov di, 320
    mul di
    add ax, bx
    inc ax
    mov di, ax
    mov byte [es:di],   COL_WHITE
    mov byte [es:di+3], COL_WHITE
    ; row 5: col 0 and col 5
    mov ax, cx
    add ax, 5
    mov di, 320
    mul di
    add ax, bx
    mov di, ax
    mov byte [es:di],   COL_WHITE
    mov byte [es:di+5], COL_WHITE
    pop es
    pop di
    pop cx
    pop bx
    pop ax
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║              WINDOW 1: File Explorer                    ║
; ╚══════════════════════════════════════════════════════════╝
draw_window1:
    mov ax, [w1_x]
    mov [win_x], ax
    mov ax, [w1_y]
    mov [win_y], ax
    mov word [win_w], W1_W
    mov word [win_h], W1_H
    mov si, str_fileexp
    call draw_win_frame

    ; Menu bar
    mov ax, [w1_x]
    mov [rect_x], ax
    mov ax, [w1_y]
    add ax, 10
    mov [rect_y], ax
    mov word [rect_w], W1_W
    mov word [rect_h], 8
    mov byte [rect_col], COL_BTN_FACE
    call draw_rect
    mov cx, [w1_x]
    add cx, 4
    mov bx, [w1_y]
    add bx, 11
    mov si, str_menu1
    mov al, COL_DARK_BORDER
    call draw_string

    ; File list: notes.txt, data.bin, readme.txt (3 files)
    ; Row 0: notes.txt
    mov al, COL_WIN_BG
    cmp byte [selected_file], 0
    jne .f1_bg
    mov al, COL_TITLE_BG
.f1_bg:
    mov [rect_col], al
    mov ax, [w1_x]
    add ax, 4
    mov [rect_x], ax
    mov ax, [w1_y]
    add ax, 22
    mov [rect_y], ax
    mov word [rect_w], W1_W-8
    mov word [rect_h], 6
    call draw_rect
    mov cx, [w1_x]
    add cx, 6
    mov bx, [w1_y]
    add bx, 23
    mov si, str_file2
    mov al, COL_DARK_BORDER
    cmp byte [selected_file], 0
    jne .f1_col
    mov al, COL_TITLE_TXT
.f1_col:
    call draw_string

    ; Row 1: data.bin
    mov al, COL_WIN_BG
    cmp byte [selected_file], 1
    jne .f2_bg
    mov al, COL_TITLE_BG
.f2_bg:
    mov [rect_col], al
    mov ax, [w1_x]
    add ax, 4
    mov [rect_x], ax
    mov ax, [w1_y]
    add ax, 30
    mov [rect_y], ax
    mov word [rect_w], W1_W-8
    mov word [rect_h], 6
    call draw_rect
    mov cx, [w1_x]
    add cx, 6
    mov bx, [w1_y]
    add bx, 31
    mov si, str_file3
    mov al, COL_DARK_BORDER
    cmp byte [selected_file], 1
    jne .f2_col
    mov al, COL_TITLE_TXT
.f2_col:
    call draw_string

    ; Row 2: readme.txt
    mov al, COL_WIN_BG
    cmp byte [selected_file], 2
    jne .f3_bg
    mov al, COL_TITLE_BG
.f3_bg:
    mov [rect_col], al
    mov ax, [w1_x]
    add ax, 4
    mov [rect_x], ax
    mov ax, [w1_y]
    add ax, 38
    mov [rect_y], ax
    mov word [rect_w], W1_W-8
    mov word [rect_h], 6
    call draw_rect
    mov cx, [w1_x]
    add cx, 6
    mov bx, [w1_y]
    add bx, 39
    mov si, str_file4
    mov al, COL_DARK_BORDER
    cmp byte [selected_file], 2
    jne .f3_col
    mov al, COL_TITLE_TXT
.f3_col:
    call draw_string

    ; Open button
    mov ax, [w1_x]
    add ax, 4
    mov [rect_x], ax
    mov ax, [w1_y]
    add ax, W1_H-14
    mov [rect_y], ax
    mov word [rect_w], 36
    mov word [rect_h], 10
    mov byte [rect_col], COL_BTN_FACE
    call draw_rect
    call_draw_btn_border 0, 0, 36, 10   ; coords pre-set
    mov cx, [w1_x]
    add cx, 8
    mov bx, [w1_y]
    add bx, W1_H-12
    mov si, str_btn_open
    mov al, COL_DARK_BORDER
    call draw_string

    ; Cancel button
    mov ax, [w1_x]
    add ax, 44
    mov [rect_x], ax
    mov ax, [w1_y]
    add ax, W1_H-14
    mov [rect_y], ax
    mov word [rect_w], 36
    mov word [rect_h], 10
    mov byte [rect_col], COL_BTN_FACE
    call draw_rect
    mov cx, [w1_x]
    add cx, 48
    mov bx, [w1_y]
    add bx, W1_H-12
    mov si, str_btn_cancel
    mov al, COL_DARK_BORDER
    call draw_string
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║              WINDOW 2: About SpigraOS                   ║
; ╚══════════════════════════════════════════════════════════╝
draw_window2:
    mov ax, [w2_x]
    mov [win_x], ax
    mov ax, [w2_y]
    mov [win_y], ax
    mov word [win_w], W2_W
    mov word [win_h], W2_H
    mov si, str_about
    call draw_win_frame
    call draw_spigra_logo
    mov cx, [w2_x]
    add cx, 8
    mov bx, [w2_y]
    add bx, 48
    mov si, str_name
    mov al, COL_DARK_BORDER
    call draw_string
    mov cx, [w2_x]
    add cx, 8
    mov bx, [w2_y]
    add bx, 58
    mov si, str_ver
    mov al, COL_DARK_BORDER
    call draw_string
    mov cx, [w2_x]
    add cx, 8
    mov bx, [w2_y]
    add bx, 68
    mov si, str_arch
    mov al, COL_DARK_BORDER
    call draw_string
    ; OK button
    mov ax, [w2_x]
    add ax, 50
    mov [rect_x], ax
    mov ax, [w2_y]
    add ax, W2_H-14
    mov [rect_y], ax
    mov word [rect_w], 40
    mov word [rect_h], 10
    mov byte [rect_col], COL_BTN_FACE
    call draw_rect
    mov cx, [w2_x]
    add cx, 60
    mov bx, [w2_y]
    add bx, W2_H-12
    mov si, str_btn_ok
    mov al, COL_DARK_BORDER
    call draw_string
    ret

draw_spigra_logo:
    push ax
    push bx
    push cx
    mov cx, [w2_x]
    add cx, 50
    mov bx, [w2_y]
    add bx, 14
    ; S-shape in 5 colored blocks
    mov word [rect_w], 28
    mov word [rect_h], 5
    mov [rect_x], cx
    mov [rect_y], bx
    mov byte [rect_col], COL_LRED
    call draw_rect
    mov ax, cx
    add ax, 18
    mov [rect_x], ax
    mov ax, bx
    add ax, 5
    mov [rect_y], ax
    mov byte [rect_col], COL_LRED
    call draw_rect
    mov [rect_x], cx
    mov ax, bx
    add ax, 10
    mov [rect_y], ax
    mov byte [rect_col], COL_YELLOW
    call draw_rect
    mov [rect_x], cx
    mov ax, bx
    add ax, 15
    mov [rect_y], ax
    mov byte [rect_col], COL_LGREEN
    call draw_rect
    mov [rect_x], cx
    mov ax, bx
    add ax, 20
    mov [rect_y], ax
    mov byte [rect_col], COL_LCYAN
    call draw_rect
    pop cx
    pop bx
    pop ax
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║              WINDOW 3: Notepad                          ║
; ╚══════════════════════════════════════════════════════════╝
draw_window3:
    mov ax, [w3_x]
    mov [win_x], ax
    mov ax, [w3_y]
    mov [win_y], ax
    mov word [win_w], W3_W
    mov word [win_h], W3_H
    mov si, str_notepad_title
    call draw_win_frame

    ; Text area background
    mov ax, [w3_x]
    add ax, 4
    mov [rect_x], ax
    mov ax, [w3_y]
    add ax, 14
    mov [rect_y], ax
    mov word [rect_w], W3_W-8
    mov word [rect_h], W3_H-30
    mov byte [rect_col], COL_WHITE
    call draw_rect
    mov byte [rect_col], COL_DARK_BORDER
    call draw_rect_border

    ; Draw notepad text lines (up to 14 lines of 32 chars)
    push ax
    push bx
    push cx
    push si
    mov si, notepad_buf
    mov bx, [w3_y]
    add bx, 16
    mov ax, 0
.np_line_loop:
    cmp ax, 14
    jge .np_done
    push ax
    mov cx, [w3_x]
    add cx, 6
    push si
    ; find end of this line (null or newline at 32 chars)
    call draw_np_line
    pop si
    add si, NP_LINE_W
    pop ax
    add bx, 9
    inc ax
    jmp .np_line_loop
.np_done:
    pop si
    pop cx
    pop bx
    pop ax

    ; Bottom bar: Save / Clear buttons
    mov ax, [w3_x]
    add ax, 4
    mov [rect_x], ax
    mov ax, [w3_y]
    add ax, W3_H-14
    mov [rect_y], ax
    mov word [rect_w], 40
    mov word [rect_h], 10
    mov byte [rect_col], COL_BTN_FACE
    call draw_rect
    call_draw_btn_border 0,0,40,10
    mov cx, [w3_x]
    add cx, 8
    mov bx, [w3_y]
    add bx, W3_H-12
    mov si, str_btn_save
    mov al, COL_DARK_BORDER
    call draw_string

    mov ax, [w3_x]
    add ax, 48
    mov [rect_x], ax
    mov ax, [w3_y]
    add ax, W3_H-14
    mov [rect_y], ax
    mov word [rect_w], 40
    mov word [rect_h], 10
    mov byte [rect_col], COL_BTN_FACE
    call draw_rect
    mov cx, [w3_x]
    add cx, 52
    mov bx, [w3_y]
    add bx, W3_H-12
    mov si, str_btn_clear
    mov al, COL_DARK_BORDER
    call draw_string

    ; Cursor blinking indicator
    mov al, [np_focus]
    test al, al
    jz .np_no_cur
    mov ax, [np_cur_col]
    mov bx, 6
    mul bx
    add ax, [w3_x]
    add ax, 6
    mov cx, ax
    mov ax, [np_cur_row]
    mov bx, 9
    mul bx
    add ax, [w3_y]
    add ax, 16
    mov bx, ax
    RECT 0, 0, 2, 8, COL_DARK_BORDER  ; dummy – use direct pixel
    mov [rect_x], cx
    mov [rect_y], bx
    mov word [rect_w], 1
    mov word [rect_h], 8
    mov byte [rect_col], COL_DARK_BORDER
    call draw_rect
.np_no_cur:
    ret

draw_np_line:           ; SI=line buf (NP_LINE_W bytes), CX=x, BX=y
    push ax
    push si
    push cx
    push bx
    mov al, COL_DARK_BORDER
    ; temporarily null-terminate at first 0 or NP_LINE_W
    call draw_string    ; draw_string stops at 0
    pop bx
    pop cx
    pop si
    pop ax
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║              WINDOW 4: Paint                            ║
; ╚══════════════════════════════════════════════════════════╝
draw_window4:
    mov ax, [w4_x]
    mov [win_x], ax
    mov ax, [w4_y]
    mov [win_y], ax
    mov word [win_w], W4_W
    mov word [win_h], W4_H
    mov si, str_paint_title
    call draw_win_frame

    ; Canvas background
    mov ax, [w4_x]
    add ax, PAINT_CX
    mov [rect_x], ax
    mov ax, [w4_y]
    add ax, PAINT_CY
    mov [rect_y], ax
    mov word [rect_w], PAINT_CW
    mov word [rect_h], PAINT_CH
    mov byte [rect_col], COL_WHITE
    call draw_rect
    mov byte [rect_col], COL_DARK_BORDER
    call draw_rect_border

    ; Draw paint canvas pixels (4x4 pixel blocks for 40x30 canvas)
    call draw_paint_canvas

    ; Color palette (16 colors, right side)
    mov ax, [w4_x]
    add ax, PAINT_CX+PAINT_CW+4
    mov [rect_x], ax
    mov ax, [w4_y]
    add ax, PAINT_CY
    mov [rect_y], ax
    mov word [rect_w], W4_W-PAINT_CX-PAINT_CW-8
    mov word [rect_h], PAINT_CH
    mov byte [rect_col], COL_WIN_BG
    call draw_rect
    call draw_palette_swatches

    ; Toolbar: pencil mode label + save button
    mov ax, [w4_x]
    add ax, PAINT_CX
    mov [rect_x], ax
    mov ax, [w4_y]
    add ax, 13
    mov [rect_y], ax
    mov word [rect_w], PAINT_CW
    mov word [rect_h], 10
    mov byte [rect_col], COL_TOOLBAR
    call draw_rect
    mov cx, [w4_x]
    add cx, PAINT_CX+2
    mov bx, [w4_y]
    add bx, 15
    mov si, str_paint_draw
    mov al, COL_WHITE
    call draw_string

    ; Save button
    mov ax, [w4_x]
    add ax, PAINT_CX+PAINT_CW+4
    mov [rect_x], ax
    mov ax, [w4_y]
    add ax, W4_H-16
    mov [rect_y], ax
    mov word [rect_w], W4_W-PAINT_CX-PAINT_CW-8
    mov word [rect_h], 12
    mov byte [rect_col], COL_START_GRN
    call draw_rect
    call_draw_btn_border 0,0,50,12
    mov cx, [w4_x]
    add cx, PAINT_CX+PAINT_CW+8
    mov bx, [w4_y]
    add bx, W4_H-14
    mov si, str_btn_save
    mov al, COL_WHITE
    call draw_string

    ; Selected color indicator
    mov ax, [w4_x]
    add ax, PAINT_CX+PAINT_CW+4
    mov [rect_x], ax
    mov ax, [w4_y]
    add ax, W4_H-30
    mov [rect_y], ax
    mov word [rect_w], W4_W-PAINT_CX-PAINT_CW-8
    mov word [rect_h], 10
    mov al, [paint_color]
    mov [rect_col], al
    call draw_rect
    mov byte [rect_col], COL_WHITE
    call draw_rect_border
    ret

draw_palette_swatches:
    push ax
    push bx
    push cx
    push dx
    ; 16 colors in a 2-column grid, 8 rows
    mov dx, 0           ; color index
    mov bx, [w4_y]
    add bx, PAINT_CY
.sw_row:
    cmp dx, 16
    jge .sw_done
    ; left swatch
    mov ax, [w4_x]
    add ax, PAINT_CX+PAINT_CW+6
    mov [rect_x], ax
    mov [rect_y], bx
    mov word [rect_w], 10
    mov word [rect_h], 10
    mov [rect_col], dl
    call draw_rect
    cmp dl, [paint_color]
    jne .sw_right
    mov byte [rect_col], COL_WHITE
    call draw_rect_border
.sw_right:
    inc dx
    cmp dx, 16
    jge .sw_done
    mov ax, [w4_x]
    add ax, PAINT_CX+PAINT_CW+18
    mov [rect_x], ax
    mov [rect_y], bx
    mov [rect_col], dl
    call draw_rect
    cmp dl, [paint_color]
    jne .sw_next
    mov byte [rect_col], COL_WHITE
    call draw_rect_border
.sw_next:
    inc dx
    add bx, 12
    jmp .sw_row
.sw_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

draw_paint_canvas:
    ; Each logical pixel = 4x4 screen pixels
    ; Canvas is PAINT_CW/4 = 40 wide, PAINT_CH/4 = 30 tall
    ; Uses paint_canvas_col/row as memory vars to survive draw_rect clobber
    push ax
    push bx
    push cx
    push dx
    push si
    mov si, paint_canvas
    mov word [pc_row], 0
.pc_row:
    mov dx, [pc_row]
    cmp dx, 30
    jge .pc_done
    mov word [pc_col], 0
.pc_col:
    mov cx, [pc_col]
    cmp cx, 40
    jge .pc_next_row
    mov al, [si]
    inc si
    ; 0xFF = empty cell (draws nothing = white canvas bg shows through)
    cmp al, 0xFF
    je  .pc_skip_pixel
    ; compute screen X = w4_x + PAINT_CX+1 + col*4
    push ax
    mov ax, cx
    shl ax, 2
    add ax, [w4_x]
    add ax, PAINT_CX+1
    mov [rect_x], ax
    ; compute screen Y = w4_y + PAINT_CY+1 + row*4
    mov ax, [pc_row]
    shl ax, 2
    add ax, [w4_y]
    add ax, PAINT_CY+1
    mov [rect_y], ax
    mov word [rect_w], 4
    mov word [rect_h], 4
    pop ax
    mov [rect_col], al
    call draw_rect          ; CX/DX safe — we use memory vars now
    jmp .pc_skip_pixel
.pc_skip_pixel:
    inc word [pc_col]
    jmp .pc_col
.pc_next_row:
    inc word [pc_row]
    jmp .pc_row
.pc_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║              WINDOW 5: CMD / Lantch                     ║
; ╚══════════════════════════════════════════════════════════╝
draw_window5:
    mov ax, [w5_x]
    mov [win_x], ax
    mov ax, [w5_y]
    mov [win_y], ax
    mov word [win_w], W5_W
    mov word [win_h], W5_H
    mov si, str_cmd_title
    call draw_win_frame

    ; Black terminal body
    mov ax, [w5_x]
    add ax, 2
    mov [rect_x], ax
    mov ax, [w5_y]
    add ax, 12
    mov [rect_y], ax
    mov word [rect_w], W5_W-4
    mov word [rect_h], W5_H-14
    mov byte [rect_col], COL_BLACK
    call draw_rect

    ; Draw CMD lines
    push ax
    push bx
    push cx
    push si
    mov si, cmd_screen
    mov bx, [w5_y]
    add bx, 14
    mov ax, 0
.cmd_line_loop:
    cmp ax, CMD_ROWS
    jge .cmd_lines_done
    push ax
    mov cx, [w5_x]
    add cx, 4
    call draw_cmd_line
    pop ax
    add bx, 8
    add si, CMD_COLS
    inc ax
    jmp .cmd_line_loop
.cmd_lines_done:
    pop si
    pop cx
    pop bx
    pop ax

    ; Draw cursor on last input line
    mov al, [cmd_cursor_vis]
    test al, al
    jz .cmd_no_cursor
    mov ax, [cmd_cur_col]
    mov bx, 6
    mul bx
    add ax, [w5_x]
    add ax, 4
    mov [rect_x], ax
    mov ax, [cmd_cur_row]
    mov bx, 8
    mul bx
    add ax, [w5_y]
    add ax, 14
    mov [rect_y], ax
    mov word [rect_w], 5
    mov word [rect_h], 1
    mov byte [rect_col], COL_LGREEN
    call draw_rect
.cmd_no_cursor:
    ret

draw_cmd_line:          ; SI=line buf (CMD_COLS), CX=screen x, BX=screen y
    push ax
    mov al, COL_LGREEN
    call draw_string    ; stops at null
    pop ax
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║              WALLPAPER CONTEXT MENU                    ║
; ╚══════════════════════════════════════════════════════════╝

handle_wallpaper_menu:
    push ax
    push bx
    push cx
    push dx
    
    ; Check if cursor is on desktop (not on taskbar, not on icons)
    mov ax, [mouse_y]
    cmp ax, TB_Y
    jae .wp_done
    
    ; Check if on icon area (left 32 pixels)
    mov ax, [mouse_x]
    cmp ax, 32
    jb .wp_done
    
    ; Toggle menu
    xor byte [wp_menu_active], 1
    jz .wp_close
    
    ; Menu opened - store position
    mov ax, [mouse_x]
    mov [wp_menu_x], ax
    mov ax, [mouse_y]
    mov [wp_menu_y], ax
    jmp .wp_done
    
.wp_close:
    ; Check if click was inside menu (select option)
    mov ax, [mouse_x]
    sub ax, [wp_menu_x]
    cmp ax, 0
    jl .wp_done
    cmp ax, WP_MENU_W
    jg .wp_done
    
    mov ax, [mouse_y]
    sub ax, [wp_menu_y]
    cmp ax, 0
    jl .wp_done
    cmp ax, WP_MENU_H
    jg .wp_done
    
    ; Determine which option was clicked (row height = 16)
    mov bx, ax
    shr bx, 4
    cmp bx, 0
    je .sel_color1
    cmp bx, 1
    je .sel_color2
    cmp bx, 2
    je .sel_color3
    cmp bx, 3
    je .sel_color4
    cmp bx, 4
    je .sel_solid
    cmp bx, 5
    je .sel_gradient
    cmp bx, 6
    je .sel_pattern
    jmp .wp_done
    
.sel_color1:
    mov byte [desktop_col], COL_WP_BLUE
    jmp .wp_done
.sel_color2:
    mov byte [desktop_col], COL_WP_GREEN
    jmp .wp_done
.sel_color3:
    mov byte [desktop_col], COL_WP_RED
    jmp .wp_done
.sel_color4:
    mov byte [desktop_col], COL_WP_PURPLE
    jmp .wp_done
.sel_solid:
    mov byte [desktop_style], 0
    jmp .wp_done
.sel_gradient:
    mov byte [desktop_style], 1
    jmp .wp_done
.sel_pattern:
    mov byte [desktop_style], 2

.wp_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

draw_wp_menu:
    push ax
    push bx
    push cx
    push dx
    
    mov ax, [wp_menu_x]
    mov [rect_x], ax
    mov ax, [wp_menu_y]
    mov [rect_y], ax
    mov word [rect_w], WP_MENU_W
    mov word [rect_h], WP_MENU_H
    mov byte [rect_col], COL_MENU_BG
    call draw_rect
    
    ; Border
    mov ax, [wp_menu_x]
    mov [rect_x], ax
    mov ax, [wp_menu_y]
    mov [rect_y], ax
    mov word [rect_w], WP_MENU_W
    mov word [rect_h], WP_MENU_H
    call draw_rect_border
    
    ; Title
    mov cx, [wp_menu_x]
    add cx, 4
    mov bx, [wp_menu_y]
    add bx, 4
    mov si, str_wp_title
    mov al, COL_WHITE
    call draw_string
    
    ; Color swatches
    mov cx, [wp_menu_x]
    add cx, 4
    mov bx, [wp_menu_y]
    add bx, 16
    mov al, COL_WP_BLUE
    call draw_swatch
    mov cx, [wp_menu_x]
    add cx, 20
    mov bx, [wp_menu_y]
    add bx, 16
    mov al, COL_WP_GREEN
    call draw_swatch
    mov cx, [wp_menu_x]
    add cx, 36
    mov bx, [wp_menu_y]
    add bx, 16
    mov al, COL_WP_RED
    call draw_swatch
    mov cx, [wp_menu_x]
    add cx, 52
    mov bx, [wp_menu_y]
    add bx, 16
    mov al, COL_WP_PURPLE
    call draw_swatch
    
    ; Style options
    mov cx, [wp_menu_x]
    add cx, 4
    mov bx, [wp_menu_y]
    add bx, 32
    mov si, str_wp_solid
    mov al, COL_WHITE
    call draw_string
    
    mov cx, [wp_menu_x]
    add cx, 4
    mov bx, [wp_menu_y]
    add bx, 44
    mov si, str_wp_gradient
    mov al, COL_WHITE
    call draw_string
    
    mov cx, [wp_menu_x]
    add cx, 4
    mov bx, [wp_menu_y]
    add bx, 56
    mov si, str_wp_pattern
    mov al, COL_WHITE
    call draw_string
    
    pop dx
    pop cx
    pop bx
    pop ax
    ret

draw_swatch:
    push ax
    mov [rect_col], al
    mov [rect_x], cx
    mov [rect_y], bx
    mov word [rect_w], 12
    mov word [rect_h], 10
    call draw_rect
    mov byte [rect_col], COL_WHITE
    call draw_rect_border
    pop ax
    ret

draw_taskbar:
    RECT 0, TB_Y, SCR_W, TB_H, COL_TASKBAR
    HLINE 0, TB_Y, SCR_W, COL_BTN_FACE

    ; Start button
    RECT 2, TB_Y+1, 28, TB_H-2, COL_START_GRN
    HLINE 2, TB_Y+1, 28, COL_BTN_HILIGHT
    VLINE 2, TB_Y+1, TB_H-2, COL_BTN_HILIGHT
    HLINE 2, TB_Y+TB_H-2, 28, COL_BTN_SHADOW
    VLINE 29, TB_Y+1, TB_H-2, COL_BTN_SHADOW
    mov cx, 6
    mov bx, TB_Y+3
    mov si, str_start
    mov al, COL_WHITE
    call draw_string

    ; File button
    RECT 34, TB_Y+1, 60, TB_H-2, COL_BTN_FACE
    HLINE 34, TB_Y+1, 60, COL_BTN_HILIGHT
    VLINE 34, TB_Y+1, TB_H-2, COL_BTN_HILIGHT
    HLINE 34, TB_Y+TB_H-2, 60, COL_BTN_SHADOW
    VLINE 93, TB_Y+1, TB_H-2, COL_BTN_SHADOW
    mov cx, 38
    mov bx, TB_Y+3
    mov si, str_tb_file
    mov al, COL_DARK_BORDER
    call draw_string

    ; About button
    RECT 98, TB_Y+1, 60, TB_H-2, COL_BTN_FACE
    HLINE 98,  TB_Y+1, 60, COL_BTN_HILIGHT
    VLINE 98,  TB_Y+1, TB_H-2, COL_BTN_HILIGHT
    HLINE 98,  TB_Y+TB_H-2, 60, COL_BTN_SHADOW
    VLINE 157, TB_Y+1, TB_H-2, COL_BTN_SHADOW
    mov cx, 102
    mov bx, TB_Y+3
    mov si, str_tb_about
    mov al, COL_DARK_BORDER
    call draw_string

    ; CMD button
    RECT 162, TB_Y+1, 60, TB_H-2, COL_BTN_FACE
    HLINE 162, TB_Y+1, 60, COL_BTN_HILIGHT
    VLINE 162, TB_Y+1, TB_H-2, COL_BTN_HILIGHT
    HLINE 162, TB_Y+TB_H-2, 60, COL_BTN_SHADOW
    VLINE 221, TB_Y+1, TB_H-2, COL_BTN_SHADOW
    mov cx, 166
    mov bx, TB_Y+3
    mov si, str_tb_cmd
    mov al, COL_DARK_BORDER
    call draw_string
    ret                 ; draw_taskbar return

; ── draw_rect ──────────────────────────────────────────────
; Fills a rectangle with [rect_col]
; Input: [rect_x], [rect_y], [rect_w], [rect_h], [rect_col]
draw_rect:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    mov ax, 0xA000
    mov es, ax
    mov ax, [rect_col]
    xor ah, ah
    mov bx, [rect_y]
    mov dx, [rect_h]
.dr_row:
    cmp dx, 0
    jle .dr_done
    push ax
    push dx
    mov ax, bx
    mov cx, 320
    mul cx
    add ax, [rect_x]
    mov di, ax
    pop dx
    pop ax
    mov cx, [rect_w]
.dr_col:
    cmp cx, 0
    jle .dr_next
    mov [es:di], al
    inc di
    dec cx
    jmp .dr_col
.dr_next:
    inc bx
    dec dx
    jmp .dr_row
.dr_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── draw_hline ─────────────────────────────────────────────
; Draws horizontal line from [rect_x] to [rect_x2] at [rect_y] with [rect_col]
draw_hline:
    push ax
    push bx
    push cx
    push dx
    push di
    mov ax, 0xA000
    mov es, ax
    mov cx, [rect_x]
    mov dx, [rect_y]
    mov ax, dx
    mov bx, 320
    mul bx
    add ax, cx
    mov di, ax
    mov cx, [rect_x2]
    sub cx, [rect_x]
    inc cx
    mov al, [rect_col]
.loop:
    cmp cx, 0
    jle .done
    mov [es:di], al
    inc di
    dec cx
    jmp .loop
.done:
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── draw_vline ─────────────────────────────────────────────
; Draws vertical line from [rect_y] to [rect_y2] at [rect_x] with [rect_col]
draw_vline:
    push ax
    push bx
    push cx
    push dx
    push di
    mov ax, 0xA000
    mov es, ax
    mov cx, [rect_x]
    mov dx, [rect_y]
    mov bx, [rect_y2]
    mov al, [rect_col]
.vloop:
    cmp dx, bx
    jg .done
    push ax
    push dx
    mov ax, dx
    mov di, 320
    mul di
    add ax, cx
    mov di, ax
    pop dx
    pop ax
    mov [es:di], al
    inc dx
    jmp .vloop
.done:
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── draw_rect_border ───────────────────────────────────────
; Draws outline of rectangle using [rect_x], [rect_y], [rect_w], [rect_h], [rect_col]
draw_rect_border:
    push ax
    push bx
    mov ax, [rect_x]
    mov [rect_x2], ax
    mov ax, [rect_w]
    add [rect_x2], ax
    dec word [rect_x2]
    call draw_hline
    mov ax, [rect_y]
    add ax, [rect_h]
    dec ax
    mov [rect_y2], ax
    push word [rect_y]
    mov ax, [rect_y2]
    mov [rect_y], ax
    call draw_hline
    pop word [rect_y]
    mov ax, [rect_y]
    mov [rect_y2], ax
    mov ax, [rect_h]
    add [rect_y2], ax
    dec word [rect_y2]
    call draw_vline
    mov ax, [rect_x]
    add ax, [rect_w]
    dec ax
    mov [rect_x2], ax
    push word [rect_x]
    mov [rect_x], ax
    call draw_vline
    pop word [rect_x]
    pop bx
    pop ax
    ret

; ── draw_string ────────────────────────────────────────────
; CX=x, BX=y, AL=colour, SI=string ptr. DS=CS on entry.
; Blits embedded font8x8. 6px per char. Preserves all regs.
draw_string:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    mov  [ds_color],   al
    mov  [ds_cur_x],   cx
    mov  [ds_start_y], bx

    mov  ax, VGA_SEG
    mov  es, ax

.ds_char_loop:
    lodsb
    test al, al
    jz   .ds_done
    cmp  al, 32
    jb   .ds_advance
    cmp  al, 126
    ja   .ds_advance

    ; ds_glyph = font8x8 + (char-32)*8
    sub  al, 32
    xor  ah, ah
    mov  cx, 8
    mul  cx                  ; AX = (char-32)*8, DX clobbered (fine)
    add  ax, font8x8
    mov  [ds_glyph], ax      ; save glyph base address

    mov  word [ds_row], 0
.ds_row_loop:
    mov  cx, [ds_row]
    cmp  cx, 8
    jge  .ds_advance

    ; fetch glyph byte: BX = ds_glyph + row
    mov  bx, [ds_glyph]
    add  bx, cx
    mov  dl, [bx]            ; DL = row bitmask
    mov  [ds_mask], dl

    ; screen y = ds_start_y + row
    mov  ax, [ds_start_y]
    add  ax, cx
    cmp  ax, SCR_H
    jge  .ds_row_next

    ; VGA offset = y*320 + ds_cur_x
    mov  bx, SCR_W
    mul  bx                  ; AX = y*320 (DX clobbered, fine)
    add  ax, [ds_cur_x]
    mov  di, ax              ; DI = VGA byte offset

    ; plot 8 pixels
    mov  ah, [ds_mask]
    mov  cx, 8
    mov  al, [ds_color]
.ds_px_loop:
    test ah, 0x80
    jz   .ds_px_skip
    mov  [es:di], al
.ds_px_skip:
    shl  ah, 1
    inc  di
    dec  cx
    jnz  .ds_px_loop

.ds_row_next:
    inc  word [ds_row]
    jmp  .ds_row_loop

.ds_advance:
    add  word [ds_cur_x], 6
    jmp  .ds_char_loop

.ds_done:
    pop  es
    pop  di
    pop  si
    pop  dx
    pop  cx
    pop  bx
    pop  ax
    ret

ds_color    db 0
ds_cur_x    dw 0
ds_start_y  dw 0
ds_glyph    dw 0
ds_row      dw 0
ds_mask     db 0
ds_font_seg dw 0
ds_font_off dw 0

; ╔══════════════════════════════════════════════════════════╗
; ║              MOUSE & INPUT ROUTINES                     ║
; ╚══════════════════════════════════════════════════════════╝

; ── mouse_init ─────────────────────────────────────────────
; Initializes PS/2 mouse via 8042 controller port I/O
; (INT 33h doesn't exist on bare metal without a DOS TSR)
mouse_init:
    push ax
    push cx

    ; Enable PS/2 mouse port: send 0xA8 to 8042 command port
    call mi_wait_in
    mov al, 0xA8
    out 0x64, al

    ; Read current config byte (command 0x20)
    call mi_wait_in
    mov al, 0x20
    out 0x64, al
    call mi_wait_out
    in  al, 0x60
    or  al, 0x02        ; bit1 = enable IRQ12
    and al, 0xDF        ; bit5 = clear mouse clock disable
    push ax
    ; Write back config byte (command 0x60)
    call mi_wait_in
    mov al, 0x60
    out 0x64, al
    call mi_wait_in
    pop ax
    out 0x60, al

    ; Send "Enable data reporting" (0xF4) to mouse
    call mi_wait_in
    mov al, 0xD4        ; route next byte to mouse
    out 0x64, al
    call mi_wait_in
    mov al, 0xF4
    out 0x60, al

    ; Drain ACK byte
    call mi_wait_out
    in  al, 0x60

    ; Initialise cursor position
    mov word [mouse_x], 160
    mov word [mouse_y], 100
    mov byte [mouse_btn], 0

    pop cx
    pop ax
    ret

mi_wait_in:             ; Wait until 8042 input buffer empty (bit1=0)
    in  al, 0x64
    test al, 0x02
    jnz mi_wait_in
    ret

mi_wait_out:            ; Wait until 8042 output buffer full (bit0=1)
    push cx
    mov cx, 0xFFFF
.mwo_loop:
    in  al, 0x64
    test al, 0x01
    jnz .mwo_done
    loop .mwo_loop
.mwo_done:
    pop cx
    ret

; ── init_window_positions ───────────────────────────────────
; Sets up CMD screen with initial prompt line
init_window_positions:
    push ax
    push cx
    push si
    push di
    push es
    ; Copy initial prompt to last line of cmd_screen
    mov si, str_cmd_prompt
    mov di, cmd_screen + (CMD_ROWS-1)*CMD_COLS
    mov ax, ds
    mov es, ax
    mov cx, 5
    rep movsb
    ; Init notepad with welcome text
    mov si, str_notes_content
    mov di, notepad_buf
    mov cx, NP_LINE_W * NP_LINES
    rep movsb
    pop es
    pop di
    pop si
    pop cx
    pop ax
    ret

; ── install_mouse_irq ───────────────────────────────────────
; Hooks INT 74h (IRQ12) to our handler
install_mouse_irq:
    push ax
    push bx
    push es
    cli
    ; IVT entry for INT 74h = 4 * 0x74 = 0x1D0
    xor ax, ax
    mov es, ax
    mov word [es:0x1D0], irq12_handler   ; offset
    mov word [es:0x1D2], cs              ; segment
    ; Unmask IRQ12 on slave PIC (port 0xA1, bit 4)
    in  al, 0xA1
    and al, 0xEF        ; clear bit4
    out 0xA1, al
    ; Unmask IRQ2 (cascade) on master PIC (port 0x21, bit 2)
    in  al, 0x21
    and al, 0xFB        ; clear bit2
    out 0x21, al
    sti
    pop es
    pop bx
    pop ax
    ret

; ── irq12_handler ───────────────────────────────────────────
; Called by IRQ12 each time the mouse sends one byte.
; Accumulates into mouse_pkt_buf[0..2]; sets mouse_ready on 3rd.
irq12_handler:
    push ax
    push bx
    push ds
    mov ax, cs
    mov ds, ax

    ; ── CRITICAL: verify byte is actually from mouse ──────────
    ; Read 8042 status register. Bit0=OBF (data ready), Bit5=AUXB (1=mouse).
    ; If OBF=0: no data at all — just send EOI and return.
    ; If AUXB=0: byte is from keyboard, NOT mouse — drain it and return.
    ; Only proceed if both OBF=1 and AUXB=1.
    in  al, 0x64
    test al, 0x01           ; OBF: output buffer full?
    jz  .irq_eoi            ; no data — spurious IRQ, just EOI
    test al, 0x20           ; AUXB: from mouse?
    jz  .irq_kbd_byte       ; keyboard byte — drain it without processing

    ; Read the mouse byte
    in  al, 0x60

    ; Which byte in the packet are we on?
    mov bl, [mouse_pkt_idx]

    ; Byte 0: validate bit3=1 (always set in PS/2 mouse flags byte)
    ; This re-syncs the packet if we somehow got out of step
    cmp bl, 0
    jne .store_byte
    test al, 0x08
    jz  .irq_eoi            ; not a valid flags byte — discard, stay at idx 0

.store_byte:
    xor bh, bh
    mov [mouse_pkt_buf + bx], al
    inc bl
    cmp bl, 3
    jl  .irq_save_idx
    ; Packet complete
    mov byte [mouse_ready], 1
    xor bl, bl

.irq_save_idx:
    mov [mouse_pkt_idx], bl
    jmp .irq_eoi

.irq_kbd_byte:
    ; Drain the keyboard byte so it doesn't sit in the buffer.
    ; DO NOT process it — keyboard IRQ1 handler will re-read it
    ; via INT 16h when control returns. Actually we must NOT drain
    ; it here or keyboard input breaks. Just skip and EOI.
    ; (The 8042 keeps keyboard data in a separate internal latch;
    ;  the status bit is advisory. IRQ1 will fire separately.)
    nop

.irq_eoi:
    ; EOI to slave PIC (IRQ12 is on slave, cascade via master IRQ2)
    mov al, 0x20
    out 0xA0, al            ; EOI to slave  PIC (8259 #2)
    out 0x20, al            ; EOI to master PIC (8259 #1, for cascade)

    pop ds
    pop bx
    pop ax
    iret

; ── mouse_poll ──────────────────────────────────────────────
; Consumes a completed packet from mouse_pkt_buf if ready.
; No port I/O timing - IRQ12 handler fills the buffer for us.
mouse_poll:
    push ax
    push bx
    push cx
    push dx

    cmp byte [mouse_ready], 0
    je  .mp_done

    ; Clear the flag first (re-entrant safe enough for real mode)
    mov byte [mouse_ready], 0

    mov bh, [mouse_pkt_buf+0]  ; flags
    mov bl, [mouse_pkt_buf+1]  ; dx raw
    mov cl, [mouse_pkt_buf+2]  ; dy raw

    ; --- Buttons ---
    mov al, bh
    and al, 0x01
    mov [mouse_btn], al

    ; --- X: 9-bit signed (bit4 of flags = sign) ---
    xor dx, dx
    mov dl, bl
    test bh, 0x10
    jz  .mx_pos
    or  dh, 0xFF
.mx_pos:
    mov ax, [mouse_x]
    add ax, dx
    cmp ax, 0
    jge .mx_hi
    xor ax, ax
    jmp .mx_done
.mx_hi:
    cmp ax, 319
    jle .mx_done
    mov ax, 319
.mx_done:
    mov [mouse_x], ax

    ; --- Y: 9-bit signed (bit5 of flags = sign), inverted ---
    xor dx, dx
    mov dl, cl
    test bh, 0x20
    jz  .my_pos
    or  dh, 0xFF
.my_pos:
    mov ax, [mouse_y]
    sub ax, dx
    cmp ax, 0
    jge .my_hi
    xor ax, ax
    jmp .my_done
.my_hi:
    cmp ax, 199
    jle .my_done
    mov ax, 199
.my_done:
    mov [mouse_y], ax

.mp_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║         NOTEPAD KEY HANDLER                             ║
; ╚══════════════════════════════════════════════════════════╝
; AH=scancode AL=ascii  (called only when np_focus=1)
handle_notepad_key:
    push ax
    push bx
    push cx
    push di
    push es
    mov bx, ds
    mov es, bx

    ; Backspace (scan 0x0E)
    cmp ah, 0x0E
    jne .np_enter
    mov bx, [np_cur_col]
    test bx, bx
    jz  .np_bs_prev_line
    dec bx
    mov [np_cur_col], bx
    ; erase char at (row, col)
    call np_buf_ptr
    mov byte [es:di], 0
    jmp .np_key_done
.np_bs_prev_line:
    mov bx, [np_cur_row]
    test bx, bx
    jz  .np_key_done
    dec bx
    mov [np_cur_row], bx
    mov word [np_cur_col], NP_LINE_W-2
    jmp .np_key_done

.np_enter:
    cmp ah, 0x1C          ; Enter
    jne .np_printable
    mov bx, [np_cur_row]
    inc bx
    cmp bx, NP_LINES
    jge .np_key_done
    mov [np_cur_row], bx
    mov word [np_cur_col], 0
    jmp .np_key_done

.np_printable:
    test al, al
    jz  .np_key_done      ; non-printable (arrows etc) – ignore
    cmp al, 0x20
    jl  .np_key_done
    cmp al, 0x7E
    jg  .np_key_done
    ; check col limit
    mov bx, [np_cur_col]
    cmp bx, NP_LINE_W-2
    jge .np_key_done
    call np_buf_ptr
    mov [es:di], al
    inc word [np_cur_col]
    jmp .np_key_done

.np_key_done:
    pop es
    pop di
    pop cx
    pop bx
    pop ax
    ret

np_buf_ptr:
    ; DI = notepad_buf + row*NP_LINE_W + col
    push ax
    push cx
    mov ax, [np_cur_row]
    mov cx, NP_LINE_W
    mul cx
    add ax, [np_cur_col]
    mov di, notepad_buf
    add di, ax
    pop cx
    pop ax
    ret

; ╔══════════════════════════════════════════════════════════╗
; ║         CMD KEY HANDLER + LANTCH INTERPRETER            ║
; ╚══════════════════════════════════════════════════════════╝
handle_cmd_key:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es
    mov bx, ds
    mov es, bx

    ; Backspace
    cmp ah, 0x0E
    jne .ck_enter
    mov bx, [cmd_input_len]
    test bx, bx
    jz  .ck_done
    dec bx
    mov [cmd_input_len], bx
    mov byte [cmd_input_buf + bx], 0
    jmp .ck_done

.ck_enter:
    cmp ah, 0x1C          ; Enter
    jne .ck_printable
    ; 1. Print echoed command (prompt + input) as a new output line
    mov si, str_cmd_prompt
    call cmd_print_line_raw   ; scroll up + write prompt to CMD_ROWS-2
    ; append the typed text to that same line
    mov di, cmd_screen + (CMD_ROWS-2)*CMD_COLS + 5
    mov si, cmd_input_buf
    mov cx, [cmd_input_len]
    rep movsb
    ; 2. Run the command (output goes via cmd_print_line, each gets own row)
    call lantch_run
    ; 3. Clear input buffer
    mov di, cmd_input_buf
    mov cx, 40
    xor al, al
    rep stosb
    mov word [cmd_input_len], 0
    ; 4. Restore prompt on last line (cmd_print_line never touches last line)
    mov di, cmd_screen + (CMD_ROWS-1)*CMD_COLS
    xor al, al
    mov cx, CMD_COLS
    rep stosb
    mov di, cmd_screen + (CMD_ROWS-1)*CMD_COLS
    mov si, str_cmd_prompt
    mov cx, 5
    rep movsb
    jmp .ck_done

.ck_printable:
    test al, al
    jz  .ck_done
    cmp al, 0x20
    jl  .ck_done
    cmp al, 0x7E
    jg  .ck_done
    mov bx, [cmd_input_len]
    cmp bx, 33            ; max input (CMD_COLS - prompt - 1)
    jge .ck_done
    mov [cmd_input_buf + bx], al
    inc bx
    mov [cmd_input_len], bx
    ; mirror to cmd_screen last line after prompt
    mov di, cmd_screen + (CMD_ROWS-1)*CMD_COLS + 5
    mov si, cmd_input_buf
    mov cx, bx
    rep movsb
    mov byte [es:di], 0

.ck_done:
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

cmd_scroll_up:
    ; Shift lines 0..CMD_ROWS-3 up by one.
    ; Line CMD_ROWS-2 becomes blank. Last line (prompt) is NEVER touched.
    push ax
    push cx
    push si
    push di
    push es
    mov ax, ds
    mov es, ax
    mov si, cmd_screen + CMD_COLS
    mov di, cmd_screen
    mov cx, (CMD_ROWS-2) * CMD_COLS   ; shift all lines except last two
    rep movsb
    ; blank the output line (CMD_ROWS-2)
    mov di, cmd_screen + (CMD_ROWS-2)*CMD_COLS
    mov cx, CMD_COLS
    xor al, al
    rep stosb
    pop es
    pop di
    pop si
    pop cx
    pop ax
    ret

cmd_print_line_raw:
    ; SI = null-terminated → scroll up then write to CMD_ROWS-2
    ; Does NOT append newline / does NOT touch last line
    push ax
    push cx
    push si
    push di
    push es
    mov ax, ds
    mov es, ax
    call cmd_scroll_up
    mov di, cmd_screen + (CMD_ROWS-2)*CMD_COLS
    mov cx, CMD_COLS-1
.cpr_loop:
    lodsb
    test al, al
    jz  .cpr_done
    stosb
    loop .cpr_loop
.cpr_done:
    pop es
    pop di
    pop si
    pop cx
    pop ax
    ret

cmd_print_line:
    ; Convenience alias — same as cmd_print_line_raw
    jmp cmd_print_line_raw

; ── Lantch keyword table ─────────────────────────────────────
kw_echo: db "ECHO", 0
kw_cls:  db "CLS",  0
kw_help: db "HELP", 0
kw_set:  db "SET",  0
kw_loop: db "LOOP", 0
kw_if:   db "IF",   0
kw_run:  db "RUN",  0
kw_list: db "LIST", 0
kw_new:  db "NEW",  0
kw_goto: db "GOTO", 0

str_lantch_run:  db "Running...", 0
str_lantch_list: db "--- Program ---", 0
str_lantch_end:  db "--- Done ---", 0
str_lantch_new:  db "Program cleared.", 0

; ╔══════════════════════════════════════════════════════════╗
; ║         LANTCH INTERPRETER                              ║
; ║  Numbered-line BASIC-style language for SpigraOS CMD   ║
; ╚══════════════════════════════════════════════════════════╝
;
; Direct mode (no line number):
;   RUN          execute stored program
;   LIST         show stored program
;   NEW          clear program
;   <command>    execute immediately
;
; Store/edit lines:
;   10 ECHO HI   store/replace line 10
;   10           delete line 10
;
; Program commands:
;   ECHO <text>
;   CLS
;   SET A=<n>    A-H are 16-bit signed vars
;   IF A==<n> <cmd>
;   GOTO <linenum>
;   LOOP <n> <cmd>
;   HELP
;
; ── lantch_run ───────────────────────────────────────────────
; Entry: cmd_input_buf holds the line to parse.
lantch_run:
    push ax
    push bx
    push cx
    push si
    push di
    push es
    mov ax, ds
    mov es, ax

    mov si, cmd_input_buf
    call skip_spaces_si

    ; Empty?
    cmp byte [si], 0
    je  .lr_done

    ; ── Starts with digit? → store/delete program line ───────
    mov al, [si]
    cmp al, '0'
    jl  .lr_direct
    cmp al, '9'
    jg  .lr_direct
    call parse_int_si       ; AX = line number
    call skip_spaces_si
    call lantch_store_line  ; AX=linenum, SI=text (may be empty=delete)
    jmp .lr_done

.lr_direct:
    ; ── RUN ───────────────────────────────────────────────────
    mov di, kw_run
    call si_match_ci
    jc  .lr_not_run
    call lantch_do_run
    jmp .lr_done
.lr_not_run:

    ; ── LIST ──────────────────────────────────────────────────
    mov di, kw_list
    call si_match_ci
    jc  .lr_not_list
    call lantch_do_list
    jmp .lr_done
.lr_not_list:

    ; ── NEW ───────────────────────────────────────────────────
    mov di, kw_new
    call si_match_ci
    jc  .lr_not_new
    mov word [lantch_prog_count], 0
    mov di, lantch_prog
    mov cx, LANTCH_MAX_LINES * LANTCH_LINE_SZ
    xor al, al
    rep stosb
    mov si, str_lantch_new
    call cmd_print_line
    jmp .lr_done
.lr_not_new:

    ; ── Execute as immediate command ──────────────────────────
    call lantch_exec_si
    jmp .lr_done

.lr_done:
    pop es
    pop di
    pop si
    pop cx
    pop bx
    pop ax
    ret

; ── lantch_exec_si ───────────────────────────────────────────
; Execute command pointed to by SI (in-place, no copy needed)
lantch_exec_si:
    push ax
    push bx
    push cx
    push si
    push di
    push es
    mov ax, ds
    mov es, ax
    call skip_spaces_si

    ; ECHO
    mov di, kw_echo
    call si_match_ci
    jc  .le_not_echo
    call skip_spaces_si
    call cmd_print_line
    jmp .le_done
.le_not_echo:

    ; CLS
    mov di, kw_cls
    call si_match_ci
    jc  .le_not_cls
    mov di, cmd_screen
    mov cx, CMD_ROWS * CMD_COLS
    xor al, al
    rep stosb
    jmp .le_done
.le_not_cls:

    ; HELP
    mov di, kw_help
    call si_match_ci
    jc  .le_not_help
    mov si, .str_help1
    call cmd_print_line
    mov si, .str_help2
    call cmd_print_line
    mov si, .str_help3
    call cmd_print_line
    mov si, .str_help4
    call cmd_print_line
    jmp .le_done
.le_not_help:

    ; SET A=value  (A-H)
    mov di, kw_set
    call si_match_ci
    jc  .le_not_set
    call skip_spaces_si
    lodsb
    cmp al, 'a'
    jl  .le_set_uc
    sub al, 0x20
.le_set_uc:
    cmp al, 'A'
    jl  .le_done
    cmp al, 'H'
    jg  .le_done
    sub al, 'A'
    mov bl, al
    lodsb               ; skip '='
    call parse_int_si
    xor bh, bh
    shl bx, 1
    mov [lantch_vars+bx], ax
    jmp .le_done
.le_not_set:

    ; IF A==value <cmd>
    mov di, kw_if
    call si_match_ci
    jc  .le_not_if
    call skip_spaces_si
    lodsb
    cmp al, 'a'
    jl  .le_if_uc
    sub al, 0x20
.le_if_uc:
    sub al, 'A'
    cmp al, 7
    jg  .le_done
    mov bl, al
    xor bh, bh
    shl bx, 1
    mov dx, [lantch_vars+bx]
    ; expect == or !=
    lodsb               ; first  char of operator
    mov ah, al
    lodsb               ; second char
    ; AH=first AL=second
    call parse_int_si   ; AX = rhs value
    cmp ah, '='
    jne .le_if_ne
    ; == comparison
    cmp ax, dx
    jne .le_done
    jmp .le_if_body
.le_if_ne:
    ; != comparison
    cmp ax, dx
    je  .le_done
.le_if_body:
    call skip_spaces_si
    call lantch_exec_si
    jmp .le_done
.le_not_if:

    ; GOTO <linenum>  (only meaningful inside RUN)
    mov di, kw_goto
    call si_match_ci
    jc  .le_not_goto
    call skip_spaces_si
    call parse_int_si       ; AX = target line number
    call lantch_find_line   ; BX = index of that line, or 0xFFFF
    cmp bx, 0xFFFF
    je  .le_done
    ; set lantch_pc to BX (will be incremented before next fetch, so -1)
    ; We store BX-1 so the run loop's inc brings it to BX
    dec bx
    mov [lantch_pc], bx
    jmp .le_done
.le_not_goto:

    ; LOOP <n> <cmd>
    mov di, kw_loop
    call si_match_ci
    jc  .le_not_loop
    call skip_spaces_si
    call parse_int_si       ; AX = count
    push si
    mov cx, ax
    test cx, cx
    jle .le_loop_skip
.le_loop_body:
    pop si
    push si
    push cx
    call lantch_exec_si
    pop cx
    loop .le_loop_body
.le_loop_skip:
    pop si
    jmp .le_done
.le_not_loop:

    ; Unknown
    mov si, str_cmd_unknown
    call cmd_print_line

.le_done:
    pop es
    pop di
    pop si
    pop cx
    pop bx
    pop ax
    ret

.str_help1: db "ECHO CLS SET GOTO IF LOOP", 0
.str_help2: db "RUN  LIST NEW  HELP", 0
.str_help3: db "SET A=5  IF A==5 ECHO Hi", 0
.str_help4: db "10 ECHO Hi  20 GOTO 10  RUN", 0

; ── lantch_store_line ────────────────────────────────────────
; AX = line number, SI = text (may be empty = delete)
; Inserts/replaces/deletes in sorted order.
lantch_store_line:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es
    mov dx, ds
    mov es, dx
    mov dx, ax              ; DX = line number

    ; Check if line text is empty (delete)
    cmp byte [si], 0
    jne .lsl_store
    ; Delete: find and remove
    call lantch_find_line   ; BX = index or 0xFFFF
    cmp bx, 0xFFFF
    je  .lsl_done
    ; Shift lines above BX down
    mov cx, [lantch_prog_count]
    sub cx, bx
    dec cx                  ; lines after the deleted one
    jcxz .lsl_del_last
    ; source = entry[BX+1], dest = entry[BX]
    push bx
    inc bx
    mov ax, bx
    mov bx, LANTCH_LINE_SZ
    mul bx
    mov si, lantch_prog
    add si, ax              ; SI = entry[BX+1]
    pop bx
    push bx
    mov ax, bx
    mul bx                  ; BX still = LANTCH_LINE_SZ? No — recompute
    pop bx
    ; recompute properly
    push cx
    push bx
    mov ax, bx
    mov bx, LANTCH_LINE_SZ
    mul bx
    mov di, lantch_prog
    add di, ax              ; DI = entry[BX] (dest)
    inc ax
    add si, bx              ; SI = entry[BX+1] ... wait, ax was overwritten
    ; Simpler: just recompute both
    pop bx
    pop cx
    push cx
    push bx
    mov ax, bx
    mov cx, LANTCH_LINE_SZ
    mul cx                  ; AX = BX * LINE_SZ
    mov di, lantch_prog
    add di, ax              ; DI = dst (entry[BX])
    add ax, LANTCH_LINE_SZ  ; AX = (BX+1)*LINE_SZ
    mov si, lantch_prog
    add si, ax              ; SI = src (entry[BX+1])
    pop bx
    pop cx
    ; CX = number of lines to move, each LINE_SZ bytes
    push cx
    mov ax, cx
    mov cx, LANTCH_LINE_SZ
    mul cx                  ; AX = total bytes to move
    mov cx, ax
    rep movsb
    pop cx
.lsl_del_last:
    dec word [lantch_prog_count]
    ; zero out the last entry
    mov ax, [lantch_prog_count]
    mov bx, LANTCH_LINE_SZ
    mul bx
    mov di, lantch_prog
    add di, ax
    mov cx, LANTCH_LINE_SZ
    xor al, al
    rep stosb
    jmp .lsl_done

.lsl_store:
    ; Find insertion point (sorted by line number)
    ; Also check for existing line with same number (replace)
    mov cx, [lantch_prog_count]
    xor bx, bx              ; BX = scan index
.lsl_find_pos:
    cmp bx, cx
    jge .lsl_insert         ; past end, insert here
    ; get line number of entry[BX]
    push bx
    mov ax, bx
    mov bx, LANTCH_LINE_SZ
    mul bx
    mov di, lantch_prog
    add di, ax
    pop bx
    mov ax, [di]            ; AX = stored line number
    cmp ax, dx
    je  .lsl_replace        ; same number: overwrite
    jg  .lsl_insert         ; stored > new: insert before BX
    inc bx
    jmp .lsl_find_pos

.lsl_replace:
    ; Overwrite entry at BX
    push bx
    mov ax, bx
    mov bx, LANTCH_LINE_SZ
    mul bx
    mov di, lantch_prog
    add di, ax
    pop bx
    mov [di], dx            ; store line number
    add di, 2
    mov cx, LANTCH_LINE_SZ-3
.lsl_rep_copy:
    lodsb
    test al, al
    jz  .lsl_rep_null
    stosb
    loop .lsl_rep_copy
.lsl_rep_null:
    mov byte [es:di], 0
    jmp .lsl_done

.lsl_insert:
    ; Check capacity
    mov ax, [lantch_prog_count]
    cmp ax, LANTCH_MAX_LINES
    jge .lsl_done
    ; Shift entries from BX..count up by one to make room
    mov cx, [lantch_prog_count]
    sub cx, bx              ; CX = entries to shift
    jcxz .lsl_no_shift
    ; Move from end backward
    push bx
    push cx
    mov ax, [lantch_prog_count]  ; last entry index
    dec ax
    mov bx, LANTCH_LINE_SZ
    mul bx
    mov si, lantch_prog
    add si, ax              ; SI = last entry
    mov di, si
    add di, LANTCH_LINE_SZ  ; DI = one past last
    pop cx
    pop bx
    push cx
    mov ax, cx
    mov cx, LANTCH_LINE_SZ
    mul cx
    mov cx, ax              ; CX = total bytes
    ; memmove backward: copy from SI downward
    ; NASM std direction: use std/movsb
    add si, cx
    dec si
    add di, cx
    dec di
    std
    rep movsb
    cld
    pop cx
.lsl_no_shift:
    ; Write new entry at BX
    mov ax, bx
    mov bx, LANTCH_LINE_SZ
    mul bx
    mov di, lantch_prog
    add di, ax
    mov [di], dx            ; line number
    add di, 2
    mov cx, LANTCH_LINE_SZ-3
.lsl_ins_copy:
    lodsb
    test al, al
    jz  .lsl_ins_null
    stosb
    loop .lsl_ins_copy
.lsl_ins_null:
    mov byte [es:di], 0
    inc word [lantch_prog_count]

.lsl_done:
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── lantch_find_line ─────────────────────────────────────────
; AX = line number to find. Returns BX = index, or 0xFFFF if not found.
lantch_find_line:
    push ax
    push cx
    push dx
    push di
    mov dx, ax              ; DX = target line number
    mov cx, [lantch_prog_count]
    xor bx, bx
.lfl_loop:
    cmp bx, cx
    jge .lfl_notfound
    push bx
    mov ax, bx
    mov bx, LANTCH_LINE_SZ
    mul bx
    mov di, lantch_prog
    add di, ax
    pop bx
    mov ax, [di]            ; stored line number
    cmp ax, dx
    je  .lfl_found
    inc bx
    jmp .lfl_loop
.lfl_found:
    pop di
    pop dx
    pop cx
    pop ax
    ret
.lfl_notfound:
    mov bx, 0xFFFF
    pop di
    pop dx
    pop cx
    pop ax
    ret

; ── lantch_do_list ───────────────────────────────────────────
lantch_do_list:
    push ax
    push bx
    push cx
    push si
    push di
    push es
    mov ax, ds
    mov es, ax

    mov cx, [lantch_prog_count]
    test cx, cx
    jz  .ldl_empty
    mov si, str_lantch_list
    call cmd_print_line
    xor bx, bx
.ldl_loop:
    cmp bx, cx
    jge .ldl_done
    ; Format: "NNN TEXT" into a temp buffer
    push bx
    push cx
    mov ax, bx
    mov cx, LANTCH_LINE_SZ
    mul cx
    mov si, lantch_prog
    add si, ax              ; SI = entry
    ; print line number then text
    mov ax, [si]            ; line number
    add si, 2
    ; convert linenum to string in list_linebuf
    push si
    mov di, list_linebuf
    call word_to_dec        ; AX → decimal string at DI
    ; append space
    mov byte [es:di], ' '
    inc di
    ; append text
    pop si
.ldl_copy_text:
    lodsb
    test al, al
    jz  .ldl_text_done
    mov [es:di], al
    inc di
    jmp .ldl_copy_text
.ldl_text_done:
    mov byte [es:di], 0
    mov si, list_linebuf
    call cmd_print_line
    pop cx
    pop bx
    inc bx
    jmp .ldl_loop
.ldl_empty:
    mov si, str_cmd_unknown ; reuse as "empty" indicator
.ldl_done:
    pop es
    pop si
    pop di
    pop cx
    pop bx
    pop ax
    ret

; ── lantch_do_run ────────────────────────────────────────────
lantch_do_run:
    push ax
    push bx
    push cx
    push si
    push di
    push es
    mov ax, ds
    mov es, ax

    mov cx, [lantch_prog_count]
    test cx, cx
    jz  .ldr_done
    mov si, str_lantch_run
    call cmd_print_line
    mov byte [lantch_running], 1
    mov word [lantch_pc], 0

.ldr_loop:
    mov bx, [lantch_pc]
    mov cx, [lantch_prog_count]
    cmp bx, cx
    jge .ldr_finished
    ; get entry[lantch_pc]
    mov ax, bx
    mov cx, LANTCH_LINE_SZ
    mul cx
    mov si, lantch_prog
    add si, ax
    add si, 2               ; skip line number, point at text
    ; copy text to cmd_input_buf for execution
    push bx
    push si
    mov di, cmd_input_buf
    mov cx, LANTCH_LINE_SZ-3
.ldr_copy:
    lodsb
    stosb
    test al, al
    jz  .ldr_copied
    loop .ldr_copy
.ldr_copied:
    mov byte [es:di], 0
    pop si
    pop bx
    ; increment PC before exec (GOTO will overwrite it)
    inc bx
    mov [lantch_pc], bx
    ; execute
    call lantch_exec_si_buf ; execute cmd_input_buf
    jmp .ldr_loop

.ldr_finished:
    mov byte [lantch_running], 0
    mov si, str_lantch_end
    call cmd_print_line
.ldr_done:
    pop es
    pop di
    pop si
    pop cx
    pop bx
    pop ax
    ret

; ── lantch_exec_si_buf ───────────────────────────────────────
; Execute cmd_input_buf directly (used by RUN loop)
lantch_exec_si_buf:
    push si
    mov si, cmd_input_buf
    call lantch_exec_si
    pop si
    ret

; ── word_to_dec ──────────────────────────────────────────────
; AX = number, DI = output buffer. Writes decimal string + null.
word_to_dec:
    push ax
    push bx
    push cx
    push dx
    push di
    ; Handle 0
    test ax, ax
    jnz .wtd_nonzero
    mov byte [es:di], '0'
    inc di
    mov byte [es:di], 0
    jmp .wtd_done
.wtd_nonzero:
    ; Extract digits in reverse, store on stack
    xor cx, cx
.wtd_extract:
    test ax, ax
    jz  .wtd_print
    xor dx, dx
    mov bx, 10
    div bx
    add dl, '0'
    push dx
    inc cx
    jmp .wtd_extract
.wtd_print:
    pop dx
    mov [es:di], dl
    inc di
    loop .wtd_print
    mov byte [es:di], 0
.wtd_done:
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

lantch_run_from_si:
    push si
    push di
    push cx
    push es
    mov ax, ds
    mov es, ax
    mov di, cmd_input_buf
    mov cx, 38
.lrfs_copy:
    lodsb
    test al, al
    jz  .lrfs_null
    stosb
    loop .lrfs_copy
.lrfs_null:
    mov byte [es:di], 0
    call lantch_exec_si_buf
    pop es
    pop cx
    pop di
    pop si
    ret

; ── si_match_ci ──────────────────────────────────────────────
; Simple keyword match. DI = keyword string, SI = input.
; Case-insensitive. Keywords are uppercase in table.
; Returns: carry clear = match, SI advanced past keyword
;          carry set   = no match, SI unchanged
; Clobbers: DI (advances past keyword null terminator either way)
si_match_ci:
    push ax
    push bx
    mov bx, si            ; save SI
.smc_loop:
    mov al, [di]
    test al, al
    jz  .smc_matched
    mov ah, [si]
    ; uppercase input char
    cmp ah, 'a'
    jl  .smc_cmp
    cmp ah, 'z'
    jg  .smc_cmp
    sub ah, 0x20
.smc_cmp:
    cmp al, ah
    jne .smc_fail
    inc si
    inc di
    jmp .smc_loop
.smc_matched:
    inc di                ; DI past null
    pop bx
    pop ax
    clc
    ret
.smc_fail:
    mov si, bx            ; restore SI
.smc_skip:                ; advance DI past keyword null
    cmp byte [di], 0
    je  .smc_skip_done
    inc di
    jmp .smc_skip
.smc_skip_done:
    inc di
    pop bx
    pop ax
    stc
    ret

skip_spaces_si:
    cmp byte [si], ' '
    jne .ss_done
    inc si
    jmp skip_spaces_si
.ss_done:
    ret

parse_int_si:         ; parse decimal integer at SI, advance SI, return AX
    push bx
    push cx
    xor ax, ax
    xor bx, bx
    mov bl, 0             ; sign
    cmp byte [si], '-'
    jne .pi_loop
    mov bl, 1
    inc si
.pi_loop:
    mov cl, [si]
    cmp cl, '0'
    jl  .pi_done
    cmp cl, '9'
    jg  .pi_done
    sub cl, '0'
    mov ch, 10
    mul ch
    xor ch, ch
    add ax, cx
    inc si
    jmp .pi_loop
.pi_done:
    test bl, bl
    jz  .pi_pos
    neg ax
.pi_pos:
    pop cx
    pop bx
    ret

; ── call_draw_btn_border macro substitute (NOP, borders optional) ──

; ── keyboard_poll ──────────────────────────────────────────
; Non-blocking keyboard check
; Returns: AH=scancode AL=ASCII (AX=0 if no key)
keyboard_poll:
    mov ah, 0x01
    int 0x16
    jz  .no_key
    mov ah, 0x00
    int 0x16          ; AH=scancode, AL=ascii
    ret
.no_key:
    xor ax, ax
    ret

; ── draw_cursor ────────────────────────────────────────────
; Arrow cursor. Uses pixel count (not sentinel) to avoid
; 0xFF collision with negative signed offsets like -1.
; 85 pixels total: outline then fill.
draw_cursor:
    push ax
    push bx
    push cx
    push dx
    push di
    push si
    mov ax, VGA_SEG
    mov es, ax

    mov si, .cursor_pixels
    mov cx, 85        ; pixel count
.c_px_loop:
    push cx
    lodsb
    movsx bx, al        ; BX = offset_x (signed 8→16)
    lodsb
    movsx cx, al        ; CX = offset_y (signed 8→16)
    lodsb               ; AL = colour

    ; X = mouse_x + BX
    mov dx, [mouse_x]
    add dx, bx
    test dx, dx
    js .c_skip
    cmp dx, SCR_W
    jge .c_skip

    ; Y = mouse_y + CX
    mov di, [mouse_y]
    add di, cx
    test di, di
    js .c_skip
    cmp di, SCR_H
    jge .c_skip

    ; VGA offset = Y*320 + X
    push ax
    push dx
    mov ax, di
    mov bx, 320
    mul bx
    pop dx
    add ax, dx
    mov di, ax
    pop ax
    mov [es:di], al
.c_skip:
    pop cx
    loop .c_px_loop

    pop si
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

.cursor_pixels:
    ; Black outline (COL_CURSOR_2 = 26)
    db 0, 0, 26
    db -1, 1, 26
    db 1, 1, 26
    db -2, 2, 26
    db 2, 2, 26
    db -3, 3, 26
    db 3, 3, 26
    db -4, 4, 26
    db 4, 4, 26
    db -5, 5, 26
    db 5, 5, 26
    db -5, 6, 26
    db 5, 6, 26
    db -5, 7, 26
    db 5, 7, 26
    db -4, 8, 26
    db 4, 8, 26
    db -1, 8, 26
    db 1, 8, 26
    db -4, 9, 26
    db 4, 9, 26
    db -2, 9, 26
    db 2, 9, 26
    db -4, 10, 26
    db 4, 10, 26
    db -3, 10, 26
    db 3, 10, 26
    ; White fill (COL_CURSOR_1 = 25)
    db 0, 1, 25
    db -1, 2, 25
    db 0, 2, 25
    db 1, 2, 25
    db -2, 3, 25
    db -1, 3, 25
    db 0, 3, 25
    db 1, 3, 25
    db 2, 3, 25
    db -3, 4, 25
    db -2, 4, 25
    db -1, 4, 25
    db 0, 4, 25
    db 1, 4, 25
    db 2, 4, 25
    db 3, 4, 25
    db -4, 5, 25
    db -3, 5, 25
    db -2, 5, 25
    db -1, 5, 25
    db 0, 5, 25
    db 1, 5, 25
    db 2, 5, 25
    db 3, 5, 25
    db 4, 5, 25
    db -4, 6, 25
    db -3, 6, 25
    db -2, 6, 25
    db -1, 6, 25
    db 0, 6, 25
    db 1, 6, 25
    db 2, 6, 25
    db 3, 6, 25
    db 4, 6, 25
    db -4, 7, 25
    db -3, 7, 25
    db -2, 7, 25
    db -1, 7, 25
    db 0, 7, 25
    db 1, 7, 25
    db 2, 7, 25
    db 3, 7, 25
    db 4, 7, 25
    db -3, 8, 25
    db -2, 8, 25
    db 0, 8, 25
    db 2, 8, 25
    db 3, 8, 25
    db -3, 9, 25
    db -1, 9, 25
    db 0, 9, 25
    db 1, 9, 25
    db 3, 9, 25
    db -2, 10, 25
    db -1, 10, 25
    db 0, 10, 25
    db 1, 10, 25
    db 2, 10, 25

; ── handle_click ───────────────────────────────────────────
; Called on left-button press edge.
; 1) If already dragging – handled in main loop.
; 2) Detect drag start (click on title bar of any window).
; 3) Otherwise hit-test UI elements.
handle_click:
    push ax
    push bx
    push cx
    push dx

    mov bx, [mouse_y]
    mov cx, [mouse_x]

    ; ── Taskbar ──────────────────────────────────────────────
    cmp bx, TB_Y
    jl  .check_icons
    cmp cx, 2
    jl  .done
    cmp cx, 29
    jle .tb_start
    cmp cx, 34
    jl  .done
    cmp cx, 93
    jle .tb_file
    cmp cx, 98
    jl  .done
    cmp cx, 157
    jle .tb_about
    cmp cx, 162
    jl  .done
    cmp cx, 221
    jle .tb_cmd
    jmp .done

.tb_start: jmp .done
.tb_file:  xor byte [w1_hidden], 1 & 0xFF
           jmp .done
.tb_about: xor byte [w2_hidden], 1 & 0xFF
           jmp .done
.tb_cmd:   xor byte [w5_hidden], 1 & 0xFF
           jmp .done

    ; ── Desktop icons (x=4..29) ──────────────────────────────
.check_icons:
    cmp cx, 4
    jl  .check_title_bars
    cmp cx, 29
    jg  .check_title_bars

    cmp bx, 6
    jl  .check_title_bars
    cmp bx, 25
    jle .icon_pc
    cmp bx, 48
    jl  .check_title_bars
    cmp bx, 67
    jle .icon_files
    cmp bx, 90
    jl  .check_title_bars
    cmp bx, 109
    jle .icon_trash
    cmp bx, 132
    jl  .check_title_bars
    cmp bx, 151
    jle .icon_notepad
    cmp bx, 174
    jl  .check_title_bars
    cmp bx, 193
    jle .icon_paint
    cmp bx, 216
    jl  .check_title_bars
    cmp bx, 235
    jle .icon_cmd
    jmp .check_title_bars

.icon_pc:      xor byte [w1_hidden], 1 & 0xFF
               jmp .done
.icon_files:   xor byte [w1_hidden], 1 & 0xFF
               jmp .done
.icon_trash:   jmp .done
.icon_notepad: xor byte [w3_hidden], 1 & 0xFF
               jmp .done
.icon_paint:   xor byte [w4_hidden], 1 & 0xFF
               jmp .done
.icon_cmd:     xor byte [w5_hidden], 1 & 0xFF
               jmp .done

    ; ── Title-bar drag detection ──────────────────────────────
.check_title_bars:
    ; W5 first (top-most)
    cmp byte [w5_hidden], 0
    jne .chk_tb_w4
    mov ax, [w5_y]
    cmp bx, ax
    jl  .chk_tb_w4
    add ax, 9
    cmp bx, ax
    jg  .chk_tb_w4
    mov ax, [w5_x]
    cmp cx, ax
    jl  .chk_tb_w4
    add ax, W5_W-13
    cmp cx, ax
    jge .close_w5
    ; start drag W5
    mov byte [drag_active], 1
    mov byte [drag_win], 5
    mov ax, [mouse_x]
    sub ax, [w5_x]
    mov [drag_off_x], ax
    mov ax, [mouse_y]
    sub ax, [w5_y]
    mov [drag_off_y], ax
    jmp .done
.close_w5:
    mov byte [w5_hidden], 1
    jmp .done

.chk_tb_w4:
    cmp byte [w4_hidden], 0
    jne .chk_tb_w3
    mov ax, [w4_y]
    cmp bx, ax
    jl  .chk_tb_w3
    add ax, 9
    cmp bx, ax
    jg  .chk_tb_w3
    mov ax, [w4_x]
    cmp cx, ax
    jl  .chk_tb_w3
    add ax, W4_W-13
    cmp cx, ax
    jge .close_w4
    mov byte [drag_active], 1
    mov byte [drag_win], 4
    mov ax, [mouse_x]
    sub ax, [w4_x]
    mov [drag_off_x], ax
    mov ax, [mouse_y]
    sub ax, [w4_y]
    mov [drag_off_y], ax
    ; Also check if click is on paint canvas
    call handle_paint_click
    jmp .done
.close_w4:
    mov byte [w4_hidden], 1
    jmp .done

.chk_tb_w3:
    cmp byte [w3_hidden], 0
    jne .chk_tb_w2
    mov ax, [w3_y]
    cmp bx, ax
    jl  .chk_tb_w2
    add ax, 9
    cmp bx, ax
    jg  .chk_tb_body
    mov ax, [w3_x]
    cmp cx, ax
    jl  .chk_tb_w2
    add ax, W3_W-13
    cmp cx, ax
    jge .close_w3
    mov byte [drag_active], 1
    mov byte [drag_win], 3
    mov ax, [mouse_x]
    sub ax, [w3_x]
    mov [drag_off_x], ax
    mov ax, [mouse_y]
    sub ax, [w3_y]
    mov [drag_off_y], ax
    jmp .done
.close_w3:
    mov byte [w3_hidden], 1
    jmp .done
.chk_tb_body:
    ; Click inside W3 body – set notepad focus, check buttons
    mov byte [np_focus], 1
    mov byte [cmd_focus], 0
    ; Check Save button: w3_x+4..43, w3_y+W3_H-14..W3_H-4
    mov ax, [w3_y]
    add ax, W3_H-14
    cmp bx, ax
    jl  .chk_tb_w2
    add ax, 10
    cmp bx, ax
    jg  .chk_tb_w2
    mov ax, [w3_x]
    add ax, 4
    cmp cx, ax
    jl  .chk_btn_np_clear
    add ax, 40
    cmp cx, ax
    jle .np_save
.chk_btn_np_clear:
    mov ax, [w3_x]
    add ax, 48
    cmp cx, ax
    jl  .chk_tb_w2
    add ax, 40
    cmp cx, ax
    jle .np_clear
    jmp .chk_tb_w2
.np_save:
    ; save: copy notepad_buf to notes content (in-memory only)
    jmp .done
.np_clear:
    mov di, notepad_buf
    mov ax, ds
    mov es, ax
    mov cx, NP_LINE_W * NP_LINES
    xor al, al
    rep stosb
    mov word [np_cur_row], 0
    mov word [np_cur_col], 0
    jmp .done

.chk_tb_w2:
    cmp byte [w2_hidden], 0
    jne .chk_tb_w1
    mov ax, [w2_y]
    cmp bx, ax
    jl  .chk_tb_w1
    add ax, 9
    cmp bx, ax
    jg  .chk_tb_w2_body
    mov ax, [w2_x]
    cmp cx, ax
    jl  .chk_tb_w1
    add ax, W2_W-13
    cmp cx, ax
    jge .close_w2
    mov byte [drag_active], 1
    mov byte [drag_win], 2
    mov ax, [mouse_x]
    sub ax, [w2_x]
    mov [drag_off_x], ax
    mov ax, [mouse_y]
    sub ax, [w2_y]
    mov [drag_off_y], ax
    jmp .done
.close_w2:
    mov byte [w2_hidden], 1
    jmp .done
.chk_tb_w2_body:
    jmp .chk_tb_w1

.chk_tb_w1:
    cmp byte [w1_hidden], 0
    jne .check_paint_canvas
    mov ax, [w1_y]
    cmp bx, ax
    jl  .check_paint_canvas
    add ax, 9
    cmp bx, ax
    jg  .chk_w1_body
    mov ax, [w1_x]
    cmp cx, ax
    jl  .check_paint_canvas
    add ax, W1_W-13
    cmp cx, ax
    jge .close_w1
    mov byte [drag_active], 1
    mov byte [drag_win], 1
    mov ax, [mouse_x]
    sub ax, [w1_x]
    mov [drag_off_x], ax
    mov ax, [mouse_y]
    sub ax, [w1_y]
    mov [drag_off_y], ax
    jmp .done
.close_w1:
    mov byte [w1_hidden], 1
    jmp .done
.chk_w1_body:
    ; Click file rows
    mov ax, [w1_y]
    add ax, 22
    cmp bx, ax
    jl  .chk_w1_open
    add ax, 6
    cmp bx, ax
    jle .sel_file0
    add ax, 2
    cmp bx, ax
    jl  .chk_w1_open
    add ax, 6
    cmp bx, ax
    jle .sel_file1
    add ax, 2
    cmp bx, ax
    jl  .chk_w1_open
    add ax, 6
    cmp bx, ax
    jle .sel_file2
.chk_w1_open:
    ; Open button
    mov ax, [w1_y]
    add ax, W1_H-14
    cmp bx, ax
    jl  .done
    add ax, 10
    cmp bx, ax
    jg  .done
    mov ax, [w1_x]
    add ax, 4
    cmp cx, ax
    jl  .done
    add ax, 36
    cmp cx, ax
    jle .open_selected_file
    jmp .done
.sel_file0: mov byte [selected_file], 0
            jmp .done
.sel_file1: mov byte [selected_file], 1
            jmp .done
.sel_file2: mov byte [selected_file], 2
            jmp .done
.open_selected_file:
    ; Open file in notepad
    cmp byte [selected_file], 0     ; notes.txt
    jne .open_f1
    mov si, str_notes_content
    jmp .do_open
.open_f1:
    cmp byte [selected_file], 1     ; data.bin – do nothing
    je .done
    mov si, str_readme_content      ; readme.txt
.do_open:
    ; copy content into notepad_buf and open window
    push si
    push di
    push cx
    push es
    mov ax, ds
    mov es, ax
    mov di, notepad_buf
    mov cx, NP_LINE_W * NP_LINES
    rep movsb
    pop es
    pop cx
    pop di
    pop si
    mov byte [w3_hidden], 0
    jmp .done

    ; ── Paint canvas click ───────────────────────────────────
.check_paint_canvas:
    cmp byte [w4_hidden], 0
    jne .check_cmd_body
    call handle_paint_click

    ; ── CMD body click ───────────────────────────────────────
.check_cmd_body:
    cmp byte [w5_hidden], 0
    jne .done
    mov ax, [w5_y]
    add ax, 12
    cmp bx, ax
    jl  .done
    add ax, W5_H-14
    cmp bx, ax
    jg  .done
    mov ax, [w5_x]
    add ax, 2
    cmp cx, ax
    jl  .done
    add ax, W5_W-4
    cmp cx, ax
    jg  .done
    mov byte [cmd_focus], 1
    mov byte [np_focus], 0

.done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── handle_paint_click ──────────────────────────────────────
handle_paint_click:
    ; All coords stored in memory to avoid register clobber issues
    push ax
    push bx
    push cx
    push dx
    cmp byte [w4_hidden], 0
    jne .hpc_done

    ; ── Palette swatch click ─────────────────────────────────
    ; Swatch area: x = w4_x+PAINT_CX+PAINT_CW+4 .. +34
    ;              y = w4_y+PAINT_CY .. +96 (8 rows * 12px)
    mov ax, [w4_x]
    add ax, PAINT_CX+PAINT_CW+4
    mov bx, ax
    add bx, 34
    mov cx, [mouse_x]
    cmp cx, ax
    jl  .try_canvas
    cmp cx, bx
    jg  .try_canvas
    ; Y check
    mov ax, [w4_y]
    add ax, PAINT_CY
    mov bx, ax
    add bx, 96
    mov dx, [mouse_y]
    cmp dx, ax
    jl  .try_canvas
    cmp dx, bx
    jg  .try_canvas
    ; Row = (mouse_y - (w4_y+PAINT_CY)) / 12
    sub dx, [w4_y]
    sub dx, PAINT_CY
    mov ax, dx
    xor dx, dx
    mov bx, 12
    div bx              ; AX = row 0-7
    shl ax, 1           ; base color = row*2
    ; Column: left swatch (x < midpoint) = +0, right = +1
    mov bx, [w4_x]
    add bx, PAINT_CX+PAINT_CW+4+17   ; midpoint
    mov cx, [mouse_x]
    cmp cx, bx
    jl  .pal_done       ; left col, AX already correct
    inc ax              ; right col
.pal_done:
    cmp ax, 15
    jle .pal_set
    mov ax, 15
.pal_set:
    mov [paint_color], al
    jmp .hpc_done

    ; ── Canvas click ─────────────────────────────────────────
.try_canvas:
    ; Bounds check
    mov ax, [w4_x]
    add ax, PAINT_CX+1
    mov cx, [mouse_x]
    cmp cx, ax
    jl  .hpc_done
    mov bx, ax
    add bx, PAINT_CW-2
    cmp cx, bx
    jg  .hpc_done
    mov ax, [w4_y]
    add ax, PAINT_CY+1
    mov dx, [mouse_y]
    cmp dx, ax
    jl  .hpc_done
    mov bx, ax
    add bx, PAINT_CH-2
    cmp dx, bx
    jg  .hpc_done
    ; Logical col = (mouse_x - (w4_x+PAINT_CX+1)) / 4
    sub cx, [w4_x]
    sub cx, PAINT_CX+1
    shr cx, 2           ; CX = logical col
    ; Logical row = (mouse_y - (w4_y+PAINT_CY+1)) / 4
    sub dx, [w4_y]
    sub dx, PAINT_CY+1
    shr dx, 2           ; DX = logical row
    ; Clamp
    cmp cx, 39
    jle .pcx_ok
    mov cx, 39
.pcx_ok:
    cmp dx, 29
    jle .pcy_ok
    mov dx, 29
.pcy_ok:
    ; Index = row*40 + col — use memory to avoid mul clobbering CX/DX
    mov [hpc_col], cx
    mov [hpc_row], dx
    mov ax, dx
    mov bx, 40
    mul bx              ; AX = row*40 (DX clobbered by mul — already saved)
    add ax, [hpc_col]
    mov bx, ax
    mov al, [paint_color]
    mov [paint_canvas + bx], al

.hpc_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ── handle_drag ─────────────────────────────────────────────
; Called every frame when drag_active=1 and mouse is held
handle_drag:
    push ax
    push bx
    cmp byte [mouse_btn], 1
    jne .drag_end
    ; update window position
    mov al, [drag_win]
    mov bx, [mouse_x]
    sub bx, [drag_off_x]
    ; clamp x 0..SCR_W-10
    cmp bx, 0
    jge .dx_ok
    xor bx, bx
.dx_ok:
    cmp bx, 310
    jle .dx_ok2
    mov bx, 310
.dx_ok2:
    mov ax, [mouse_y]
    sub ax, [drag_off_y]
    ; clamp y 0..TB_Y-10
    cmp ax, 0
    jge .dy_ok
    xor ax, ax
.dy_ok:
    cmp ax, TB_Y-10
    jle .dy_ok2
    mov ax, TB_Y-10
.dy_ok2:
    ; Store to correct window
    cmp byte [drag_win], 1
    jne .dw2
    mov [w1_x], bx
    mov [w1_y], ax
    jmp .drag_done
.dw2:
    cmp byte [drag_win], 2
    jne .dw3
    mov [w2_x], bx
    mov [w2_y], ax
    jmp .drag_done
.dw3:
    cmp byte [drag_win], 3
    jne .dw4
    mov [w3_x], bx
    mov [w3_y], ax
    jmp .drag_done
.dw4:
    cmp byte [drag_win], 4
    jne .dw5
    mov [w4_x], bx
    mov [w4_y], ax
    jmp .drag_done
.dw5:
    mov [w5_x], bx
    mov [w5_y], ax
.drag_done:
    pop bx
    pop ax
    ret
.drag_end:
    mov byte [drag_active], 0
    pop bx
    pop ax
    ret


; ── Drawing variables ──────────────────────────────────────
rect_col    db 0
rect_x      dw 0
rect_y      dw 0
rect_w      dw 0
rect_h      dw 0
rect_x2     dw 0
rect_y2     dw 0

; ── Mouse state ────────────────────────────────────────────
mouse_x         dw 160
mouse_y         dw 100
mouse_btn       db 0
mouse_btn_prev  db 0
; PS/2 packet accumulator (filled by IRQ12 handler)
mouse_pkt_idx   db 0          ; which byte we're collecting (0,1,2)
mouse_pkt_buf   db 0, 0, 0    ; raw 3-byte packet
mouse_ready     db 0          ; 1 = full packet waiting
; ── Hardware cursor mask (16×16) ─────────────────────────
cursor_mask:
    ; Screen mask (AND) - all 1s = keep background
    dw 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF
    dw 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF
    ; Cursor mask (XOR) - arrow shape
    dw 0xC000, 0xE000, 0xF000, 0xF800, 0xFC00, 0xFE00, 0xFF00, 0xFE00
    dw 0xF400, 0xE000, 0xC000, 0x8000, 0x0000, 0x0000, 0x0000, 0x0000

rmb_held     db 0
rmb_prev db 0

; ── Desktop wallpaper ──────────────────────────────────────
desktop_style   db 0      ; 0=solid, 1=gradient, 2=pattern
wp_menu_active  db 0
wp_menu_x       dw 0
wp_menu_y       dw 0
last_mouse_x    dw 160
last_mouse_y    dw 100

; ── Keyboard cursor ────────────────────────────────────────
cur_step    db 2
key_speed   db 1
key_delay   db 0
tab_mode    db 0

; ── Desktop background colour ──────────────────────────────
desktop_col  db COL_DESKTOP

; ── Alt key state ──────────────────────────────────────────
lalt_held    db 0

; ── Shutdown shortcut state ──────────────────────────────
ctrl_held    db 0
lshift_held  db 0

; ── Window visibility ──────────────────────────────────────
w1_hidden   db 1
w2_hidden   db 1
w3_hidden   db 1
w4_hidden   db 1
w5_hidden   db 1

; ── Window positions (runtime, draggable) ──────────────────
w1_x    dw 40       ; File Explorer
w1_y    dw 30
w2_x    dw 160      ; About
w2_y    dw 55
w3_x    dw 35       ; Notepad
w3_y    dw 22
w4_x    dw 55       ; Paint
w4_y    dw 12
w5_x    dw 38       ; CMD
w5_y    dw 20

; ── Generic win_x/win_y temp used by draw_win_frame ────────
win_x   dw 0
win_y   dw 0
win_w   dw 0
win_h   dw 0

; ── Drag state ─────────────────────────────────────────────
drag_active     db 0        ; 1 = dragging a window
drag_win        db 0        ; which window (1-5)
drag_off_x      dw 0        ; mouse offset from window origin
drag_off_y      dw 0

; ── File explorer ──────────────────────────────────────────
selected_file   db 0        ; 0=notes.txt 1=data.bin 2=readme.txt

; ── Notepad state ──────────────────────────────────────────
np_focus        db 0        ; 1 = notepad has keyboard focus
np_cur_row      dw 0
np_cur_col      dw 0
notepad_buf:
    times (NP_LINE_W * NP_LINES) db 0

; ── Paint state ────────────────────────────────────────────
paint_color     db 4        ; currently selected color (palette index)
paint_down      db 0        ; 1 = mouse held down on canvas
; Memory loop counters for draw_paint_canvas (survive draw_rect clobber)
pc_row          dw 0
pc_col          dw 0
; Temp vars for handle_paint_click index calculation
hpc_col         dw 0
hpc_row         dw 0
paint_canvas:
    times (40 * 30) db 0xFF  ; 40x30 logical pixels, 0xFF=empty

; ── CMD / Lantch state ─────────────────────────────────────
cmd_focus       db 0
cmd_cur_row     dw CMD_ROWS-1
cmd_cur_col     dw 5        ; after "C:\> "
cmd_cursor_vis  db 1
cmd_input_buf:  times 40 db 0   ; current line being typed
cmd_input_len   dw 0
; Lantch variables (8 vars: A-H, each a 16-bit signed int)
lantch_vars:    times 8 dw 0
; Lantch program: up to 64 lines, each: linenum(2) + text(34) + null = 37 bytes
LANTCH_MAX_LINES equ 64
LANTCH_LINE_SZ   equ 37
lantch_prog_count dw 0          ; number of stored lines
lantch_running    db 0          ; 1 = RUN in progress
lantch_pc         dw 0          ; current line index during RUN
lantch_prog:
    times (64 * 37) db 0
list_linebuf:   times 40 db 0   ; temp buffer for LIST output
; cmd display screen: CMD_ROWS lines of CMD_COLS chars
cmd_screen:
    times (17 * 38) db 0


; ── File system stubs (unused but referenced) ─────────────
file_count          db 0
current_drive       db 0
file_table_buffer:  times (16*16) db 0
file_data_buffer:   times (16*16) db 0

; ── Embedded 6x8 modern pixel font (ASCII 32-126) ─────────────────
font8x8:
    db 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00  ;  
    db 0x30,0x70,0x70,0x30,0x30,0x00,0x30,0x00  ; !
    db 0x48,0x48,0x00,0x00,0x00,0x00,0x00,0x00  ; "
    db 0x48,0xFC,0x48,0xFC,0x48,0x00,0x00,0x00  ; #
    db 0x30,0x78,0xC0,0x70,0x0C,0xF0,0x30,0x00  ; $
    db 0xC0,0xC8,0x10,0x20,0x40,0x58,0x0C,0x00  ; %
    db 0x70,0x88,0x90,0x60,0xA8,0x88,0x74,0x00  ; &
    db 0x30,0x30,0x10,0x00,0x00,0x00,0x00,0x00  ; '
    db 0x10,0x20,0x40,0x40,0x40,0x20,0x10,0x00  ; (
    db 0x40,0x20,0x10,0x10,0x10,0x20,0x40,0x00  ; )
    db 0x00,0x48,0x30,0xFC,0x30,0x48,0x00,0x00  ; *
    db 0x00,0x30,0x30,0xFC,0x30,0x30,0x00,0x00  ; +
    db 0x00,0x00,0x00,0x00,0x30,0x30,0x20,0x00  ; ,
    db 0x00,0x00,0x00,0xFC,0x00,0x00,0x00,0x00  ; -
    db 0x00,0x00,0x00,0x00,0x00,0x30,0x30,0x00  ; .
    db 0x08,0x08,0x10,0x20,0x40,0x80,0x80,0x00  ; /
    db 0x78,0xCC,0xCC,0xCC,0xCC,0xCC,0x78,0x00  ; 0
    db 0x30,0x70,0x30,0x30,0x30,0x30,0xFC,0x00  ; 1
    db 0x78,0xCC,0x0C,0x38,0x60,0xC0,0xFC,0x00  ; 2
    db 0x78,0xCC,0x0C,0x38,0x0C,0xCC,0x78,0x00  ; 3
    db 0x18,0x38,0x58,0x98,0xFC,0x18,0x18,0x00  ; 4
    db 0xFC,0xC0,0xC0,0xF8,0x0C,0xCC,0x78,0x00  ; 5
    db 0x78,0xCC,0xC0,0xF8,0xCC,0xCC,0x78,0x00  ; 6
    db 0xFC,0x0C,0x18,0x30,0x60,0xC0,0xC0,0x00  ; 7
    db 0x78,0xCC,0xCC,0x78,0xCC,0xCC,0x78,0x00  ; 8
    db 0x78,0xCC,0xCC,0x7C,0x0C,0xCC,0x78,0x00  ; 9
    db 0x00,0x30,0x30,0x00,0x30,0x30,0x00,0x00  ; :
    db 0x00,0x30,0x30,0x00,0x30,0x30,0x20,0x00  ; ;
    db 0x08,0x10,0x20,0x40,0x20,0x10,0x08,0x00  ; <
    db 0x00,0x00,0xFC,0x00,0xFC,0x00,0x00,0x00  ; =
    db 0x40,0x20,0x10,0x08,0x10,0x20,0x40,0x00  ; >
    db 0x78,0xCC,0x0C,0x18,0x18,0x00,0x18,0x00  ; ?
    db 0x78,0xCC,0xDC,0xDC,0xD8,0xC0,0x78,0x00  ; @
    db 0x30,0x78,0xCC,0xCC,0xFC,0xCC,0xCC,0x00  ; A
    db 0xF8,0xCC,0xCC,0xF8,0xCC,0xCC,0xF8,0x00  ; B
    db 0x78,0xCC,0xC0,0xC0,0xC0,0xCC,0x78,0x00  ; C
    db 0xF0,0xC8,0xC4,0xC4,0xC4,0xC8,0xF0,0x00  ; D
    db 0xFC,0xC0,0xC0,0xF8,0xC0,0xC0,0xFC,0x00  ; E
    db 0xFC,0xC0,0xC0,0xF8,0xC0,0xC0,0xC0,0x00  ; F
    db 0x78,0xCC,0xC0,0xDC,0xCC,0xCC,0x78,0x00  ; G
    db 0xCC,0xCC,0xCC,0xFC,0xCC,0xCC,0xCC,0x00  ; H
    db 0x78,0x30,0x30,0x30,0x30,0x30,0x78,0x00  ; I
    db 0x3C,0x0C,0x0C,0x0C,0xCC,0xCC,0x78,0x00  ; J
    db 0xCC,0xD8,0xF0,0xE0,0xF0,0xD8,0xCC,0x00  ; K
    db 0xC0,0xC0,0xC0,0xC0,0xC0,0xC0,0xFC,0x00  ; L
    db 0xCC,0xFC,0xFC,0xCC,0xCC,0xCC,0xCC,0x00  ; M
    db 0xCC,0xEC,0xEC,0xDC,0xDC,0xCC,0xCC,0x00  ; N
    db 0x78,0xCC,0xCC,0xCC,0xCC,0xCC,0x78,0x00  ; O
    db 0xF8,0xCC,0xCC,0xF8,0xC0,0xC0,0xC0,0x00  ; P
    db 0x78,0xCC,0xCC,0xCC,0xDC,0xCC,0x7C,0x00  ; Q
    db 0xF8,0xCC,0xCC,0xF8,0xF0,0xCC,0xCC,0x00  ; R
    db 0x78,0xCC,0xC0,0x78,0x0C,0xCC,0x78,0x00  ; S
    db 0xFC,0x30,0x30,0x30,0x30,0x30,0x30,0x00  ; T
    db 0xCC,0xCC,0xCC,0xCC,0xCC,0xCC,0x78,0x00  ; U
    db 0xCC,0xCC,0xCC,0xCC,0x48,0x48,0x30,0x00  ; V
    db 0xCC,0xCC,0xCC,0xCC,0xFC,0xFC,0x48,0x00  ; W
    db 0xCC,0xCC,0x78,0x30,0x78,0xCC,0xCC,0x00  ; X
    db 0xCC,0xCC,0x48,0x30,0x30,0x30,0x30,0x00  ; Y
    db 0xFC,0x0C,0x18,0x30,0x60,0xC0,0xFC,0x00  ; Z
    db 0x70,0x60,0x60,0x60,0x60,0x60,0x70,0x00  ; [
    db 0x80,0x80,0x40,0x20,0x10,0x08,0x08,0x00  ; backslash
    db 0x38,0x18,0x18,0x18,0x18,0x18,0x38,0x00  ; ]
    db 0x30,0x78,0xCC,0x00,0x00,0x00,0x00,0x00  ; ^
    db 0x00,0x00,0x00,0x00,0x00,0x00,0xFC,0x00  ; _
    db 0x40,0x20,0x00,0x00,0x00,0x00,0x00,0x00  ; `
    db 0x00,0x00,0x78,0x0C,0x7C,0xCC,0x7C,0x00  ; a
    db 0xC0,0xC0,0xF8,0xCC,0xCC,0xCC,0xF8,0x00  ; b
    db 0x00,0x00,0x78,0xC0,0xC0,0xCC,0x78,0x00  ; c
    db 0x0C,0x0C,0x7C,0xCC,0xCC,0xCC,0x7C,0x00  ; d
    db 0x00,0x00,0x78,0xCC,0xFC,0xC0,0x78,0x00  ; e
    db 0x1C,0x30,0x30,0x7C,0x30,0x30,0x30,0x00  ; f
    db 0x00,0x00,0x7C,0xCC,0xCC,0x7C,0x0C,0x78  ; g
    db 0xC0,0xC0,0xF8,0xCC,0xCC,0xCC,0xCC,0x00  ; h
    db 0x30,0x00,0x30,0x30,0x30,0x30,0x30,0x00  ; i
    db 0x18,0x00,0x18,0x18,0x18,0xD8,0x70,0x00  ; j
    db 0xC0,0xC8,0xD0,0xF0,0xD0,0xC8,0xCC,0x00  ; k
    db 0x30,0x30,0x30,0x30,0x30,0x30,0x1C,0x00  ; l
    db 0x00,0x00,0xD8,0xFC,0xCC,0xCC,0xCC,0x00  ; m
    db 0x00,0x00,0xF8,0xCC,0xCC,0xCC,0xCC,0x00  ; n
    db 0x00,0x00,0x78,0xCC,0xCC,0xCC,0x78,0x00  ; o
    db 0x00,0x00,0xF8,0xCC,0xCC,0xF8,0xC0,0xC0  ; p
    db 0x00,0x00,0x7C,0xCC,0xCC,0x7C,0x0C,0x0C  ; q
    db 0x00,0x00,0xD8,0xE0,0xC0,0xC0,0xC0,0x00  ; r
    db 0x00,0x00,0x78,0xC0,0x78,0x0C,0x78,0x00  ; s
    db 0x30,0x30,0xFC,0x30,0x30,0x34,0x1C,0x00  ; t
    db 0x00,0x00,0xCC,0xCC,0xCC,0xCC,0x7C,0x00  ; u
    db 0x00,0x00,0xCC,0xCC,0x48,0x48,0x30,0x00  ; v
    db 0x00,0x00,0xCC,0xCC,0xCC,0xFC,0x48,0x00  ; w
    db 0x00,0x00,0xCC,0x78,0x30,0x78,0xCC,0x00  ; x
    db 0x00,0x00,0xCC,0xCC,0xCC,0x7C,0x0C,0x78  ; y
    db 0x00,0x00,0xFC,0x18,0x30,0x60,0xFC,0x00  ; z
    db 0x18,0x30,0x30,0x60,0x30,0x30,0x18,0x00  ; {
    db 0x30,0x30,0x30,0x30,0x30,0x30,0x30,0x00  ; |
    db 0x60,0x30,0x30,0x18,0x30,0x30,0x60,0x00  ; }
    db 0x60,0xEC,0x18,0x00,0x00,0x00,0x00,0x00  ; ~

; ╔══════════════════════════════════════════════════════════╗
; ║                   STRING TABLE                          ║
; ╚══════════════════════════════════════════════════════════╝

str_icon_pc:       db "My PC", 0
str_icon_files:    db "Files", 0
str_icon_trash:    db "Trash", 0
str_icon_notepad:  db "Notepad", 0
str_icon_paint:    db "Paint", 0
str_icon_cmd:      db "CMD", 0
str_fileexp:       db "File Explorer", 0
str_menu1:         db "File  Edit  View", 0
str_file2:         db "notes.txt", 0
str_file3:         db "data.bin", 0
str_file4:         db "readme.txt", 0
str_btn_open:      db "Open", 0
str_btn_cancel:    db "Cancel", 0
str_btn_clear:     db "Clear", 0
str_btn_save:      db "Save", 0
str_btn_ok:        db "OK", 0
str_about:         db "About SpigraOS", 0
str_name:          db "SpigraOS v3.0", 0
str_ver:           db "Version 3.0", 0
str_arch:          db "16-bit x86 Real Mode", 0
str_notepad_title: db "Notepad", 0
str_paint_title:   db "Paint", 0
str_paint_draw:    db "Draw", 0
str_cmd_title:     db "CMD - Lantch Shell", 0
str_tb_cmd:        db "CMD", 0
str_cmd_prompt:    db "C:\> ", 0
str_cmd_echo:      db "echo: ", 0
str_cmd_unknown:   db "Unknown command", 0
str_wp_title:      db "Wallpaper", 0
str_wp_solid:      db "Solid", 0
str_wp_gradient:   db "Gradient", 0
str_wp_pattern:    db "Pattern", 0
str_start:         db "Start", 0
str_tb_file:       db "File", 0
str_tb_about:      db "About", 0
str_shutdown_title: db "Shutdown SpigraOS", 0
str_shutdown_q:    db "Shut down?", 0
str_shutdown_y:    db "[Y] Yes", 0
str_shutdown_n:    db "[N] No", 0

; ── Notepad built-in file contents ────────────────────────
; notes.txt content (pre-loaded)
str_notes_content:
    db "Welcome to SpigraOS!", 0
    times (NP_LINE_W-22) db 0
    db "Edit this file freely.", 0
    times (NP_LINE_W-23) db 0
    times (NP_LINE_W*12) db 0   ; rest blank

; readme.txt content
str_readme_content:
    db "SpigraOS v3.0", 0
    times (NP_LINE_W-14) db 0
    db "Made in NASM assembly.", 0
    times (NP_LINE_W-23) db 0
    db "16-bit real mode OS.", 0
    times (NP_LINE_W-21) db 0
    times (NP_LINE_W*11) db 0
