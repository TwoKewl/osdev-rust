ENTRY(start_protected_mode)

SECTIONS
{
    /* 1. Force our custom assembly transition stage to sit exactly at 0x7E00 */
    . = 0x7E00;
    .entry :
    {
        KEEP(*(.entry))
    }

    /* 2. Place Rust code after the transition stage to avoid overlap */
    . = ALIGN(16);

    .text :
    {
        *(.text .text.*)
    }

    .rodata : { *(.rodata .rodata.*) }
    .data   : { *(.data .data.*) }
    .bss (NOLOAD) : {
        __bss_start = .;
        *(.bss .bss.*)
        __bss_end = .;
    }
}