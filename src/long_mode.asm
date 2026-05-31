
[BITS 32]

section .entry progbits alloc exec nowrite

extern __bss_start
extern __bss_end

global start_protected_mode

start_protected_mode:
    ; immediately update registers to 32-bit data selector (0x10)
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov esp, 0x90000

    ; zero all .bss (page tables, static Rust vars, etc.) before use
    xor eax, eax
    mov edi, __bss_start
    mov ecx, __bss_end
    sub ecx, edi
    rep stosb

    mov dword [0xB8000], 0x076F0750 ; Prints 'Po' to screen (White on Black)

    ; link PM4 entry 0 to point to the PDPT
    mov eax, page_table_pdpt
    or eax, 0b11 ; set present + writable flags
    mov [page_table_pml4], eax

    ; link PDPT entry 0 to point to the PD
    mov eax, page_table_pd
    or eax, 0b11 ; set present + writable flags
    mov [page_table_pdpt], eax

    ; loop through page directory for 512 entries
    ; each entry maps out a 2MB page. bits 1, 2
    ; and 7 must be set, reprenting the present,
    ; writable and huge page flag respectively
    mov ecx, 0x00
loop_map_pages:
    mov eax, 0x200000                   ; 2MB
    mul ecx                             ; multiplies eax by the value in ecx
    or eax, 0b10000011                  ; set the flags
    mov [page_table_pd + ecx * 8], eax  ; store into 8-byte table entry

    inc ecx
    cmp ecx, 0x200 ; maps 512 entries, allowing for 1GB memory total
    jne loop_map_pages

    ; set CR3 to hold the physical memory address to the PML4 table.
    mov eax, page_table_pml4
    mov cr3, eax

    ; enable physical address extensions (PAE).
    ; this is done through setting the PAE bit
    ; (bit 5) in the CR4 register
    mov eax, cr4
    or eax, 0x20
    mov cr4, eax

    ; enable long mode in the extended feature enable register (EFER)
    ; in the model specific register (MSR). this is done through
    ; moving the hardware id of the EFER register (0xC0000080) into
    ; ECX register, then toggling bit 8 of the EFER register
    mov ecx, 0xC0000080
    rdmsr
    or eax, 0x100
    wrmsr

    ; enable paging in CR0. this is done via setting bit 31 in the
    ; register
    mov eax, cr0
    or eax, 0x80000000
    mov cr0, eax

    ; load the brand new 64-bit GDT, with the long bit enabled. 
    lgdt [gdtr64]

    ; jump into the 64-bit rust kernel
    jmp 0x08:start_long_mode

gdt64_start:
    dq 0x0000000000000000       ; null
    dq 0x00209A0000000000       ; 64-bit code
    dq 0x0000920000000000       ; 64-bit data
gdtr64:
    dw gdtr64 - gdt64_start - 1 ; size
    dd gdt64_start              ; pointer

[BITS 64]
start_long_mode:
    ; update data segments to 64-bit data selectors
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax

    ; setup a 64-bit safe stack pointer 
    mov rsp, 0x90000

    ; print '64' to the screen in green to prove assembly long-mode works
    mov eax, 0x0A340A36
    mov [0xB8004], eax

    extern _start
    call _start

    cli
halt:
    hlt

section .bss

align 4096
page_table_pml4:
    resb 4096
page_table_pdpt:
    resb 4096
page_table_pd:
    resb 4096
