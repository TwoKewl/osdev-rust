[BITS 16]
[ORG 0x7C00]

%ifndef KERNEL_SECTORS
%define KERNEL_SECTORS 64
%endif

section .boot

global start

start:
    xor ax, ax     ; zero out ax
    mov ds, ax     ; set ds to 0
    mov es, ax     ; set es to 0
    
    mov [boot_drive], dl

    mov ax, 0x0003 ; enable text mode
    int 0x10
read_sectors:
    mov bx, 0x7E00 ; memory pointer for data (ES is 0)
    mov ch, 0x00   ; cylinder number
    mov cl, 0x02   ; first sector after boot sector
    mov dh, 0x00   ; drive head
    xor si, si     ; sectors read

read_next_sector:
    cmp si, KERNEL_SECTORS
    je sector_read_success

    mov ah, 0x02   ; read sectors function
    mov al, 0x01   ; read one sector at a time
    mov dl, [boot_drive]
    int 0x13
    jc disk_read_failed

    add bx, 512
    jnc no_seg_adjust
    mov ax, es
    add ax, 0x1000          ; compensate: ES += 64KB / 16
    mov es, ax
no_seg_adjust:
    inc si

    ; advance CHS: sectors are 1..18 on a 1.44MB floppy
    inc cl
    cmp cl, 19
    jne read_next_sector

    mov cl, 1
    inc dh
    cmp dh, 2
    jne read_next_sector

    mov dh, 0
    inc ch
    jmp read_next_sector

disk_read_failed:
    jmp $          ; stay in loop on disk error
sector_read_success:
    cli            ; clear the interrupt flag
    lgdt [gdtr32]  ; load the gdt for 32-bit protected mode

    mov eax, cr0   ; set bit 1 of cr0 to 1
    or eax, 0x01
    mov cr0, eax

    jmp 0x08:0x7E00

gdt32_start:
    dq 0x0000000000000000       ; null
    dq 0x00CF9A000000FFFF       ; 32-bit code
    dq 0x00CF92000000FFFF       ; 32-bit data
gdtr32:
    dw gdtr32 - gdt32_start - 1 ; size
    dd gdt32_start              ; pointer

boot_drive: db 0x00

times 510-($-$$) db 0
dw 0xAA55