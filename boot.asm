; ============================================================
;  SpigraOS - Bootloader (MBR, 512 bytes)
;  Fake boot screen for ~3 seconds, then loads kernel
; ============================================================

[BITS 16]
[ORG 0x7C00]

start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    sti

    ; Save boot drive
    mov [boot_drive], dl

    ; Set 80x25 text mode for boot screen
    mov ax, 0x0003
    int 0x10

    ; Hide cursor
    mov ah, 0x01
    mov cx, 0x2607
    int 0x10

    ; Clear screen to black
    mov ax, 0xB800
    mov es, ax
    xor di, di
    mov cx, 2000
    mov ax, 0x0720
    rep stosw

    ; Draw "SpigraOS" banner at row 8, col 28
    mov ax, 0xB800
    mov es, ax
    mov di, 8*160 + 28*2
    mov si, banner
    mov cx, 8
.banner_loop:
    lodsb
    mov ah, 0x0A
    stosw
    loop .banner_loop

    ; Draw version at row 10, col 30
    mov di, 10*160 + 30*2
    mov si, version_str
    mov cx, 13
.ver_loop:
    lodsb
    mov ah, 0x07
    stosw
    loop .ver_loop

    ; Draw "Loading..." at row 14, col 30
    mov di, 14*160 + 30*2
    mov si, loading_str
    mov cx, 10
.load_loop:
    lodsb
    mov ah, 0x0F
    stosw
    loop .load_loop

    ; Draw progress bar frame at row 16, col 12
    mov di, 16*160 + 12*2
    mov al, '['
    mov ah, 0x07
    stosw
    mov cx, 56
    mov al, ' '
    rep stosw
    mov al, ']'
    stosw

    ; Animate progress bar (~3 seconds total)
    mov cx, 3
.outer_delay:
    push cx
    mov bx, 18
.progress_loop:
    push bx
    mov ah, 0x86
    xor cx, cx
    mov dx, 22222
    int 0x15

    mov ax, 0xB800
    mov es, ax
    mov di, 16*160 + 13*2
    mov cx, 19
    sub cx, bx
    shl cx, 1
    add di, cx
    mov al, 0xDB
    mov ah, 0x0A
    stosw

    pop bx
    dec bx
    jnz .progress_loop
    pop cx
    loop .outer_delay

    ; Final half-second delay
    mov ah, 0x86
    xor cx, cx
    mov dx, 50000
    int 0x15

    ; Restore ES for disk load
    xor ax, ax
    mov es, ax

    ; Load kernel via INT 13h Extended LBA Read (AH=42h)
    ; ISO layout: boot sector at LBA 20, kernel at LBA 21
    ; CD-ROM INT 13h uses 2048-byte sectors (ISO sectors)
    ; We read from ISO LBA 21 into 0x1000:0000
    ; Each ISO sector = 2048 bytes, kernel fits in ~8 ISO sectors
    mov ax, 0x1000
    mov es, ax
    xor bx, bx

    ; DAP on stack (16 bytes, built in reverse)
    push dword 0x00000000   ; LBA bits 32-63
    push dword 21           ; LBA bits  0-31 = ISO sector 21 = kernel start
    push word  0x1000       ; buffer segment
    push word  0x0000       ; buffer offset
    push word  32           ; read 32 ISO sectors = 32*2048 = 64KB
    push word  0x0010       ; packet size=16, reserved=0

    mov ah, 0x42
    mov dl, [boot_drive]
    mov si, sp
    int 0x13
    add sp, 16
    jc disk_error

    jmp 0x1000:0x0000

disk_error:
    mov ax, 0xB800
    mov es, ax
    mov di, 12*160 + 28*2
    mov si, err_msg
.print:
    lodsb
    test al, al
    jz .halt
    mov ah, 0x0C
    stosw
    jmp .print
.halt:
    cli
    hlt

boot_drive db 0
banner     db "SpigraOS"
version_str db "Version 3.0  "
loading_str db "Loading..."
err_msg    db "DISK ERROR", 0

times 510-($-$$) db 0
dw 0xAA55
