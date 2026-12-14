/* GSTL HORNET-RV32IM: tek bellek (komut + veri), 64 KB, reset vektoru 0x1000_0000 */
OUTPUT_ARCH(riscv)
ENTRY(_start)

MEMORY { RAM (rwx) : ORIGIN = 0x10000000, LENGTH = 64K }

SECTIONS
{
    .text : { KEEP(*(.init)) *(.text .text.*) } > RAM
    .rodata : { . = ALIGN(4); *(.rodata .rodata.* .srodata .srodata.*) } > RAM
    .data : {
        . = ALIGN(4);
        __global_pointer$ = . + 0x800;
        *(.data .data.* .sdata .sdata.*)
    } > RAM
    .bss (NOLOAD) : {
        . = ALIGN(4);
        __bss_start = .;
        *(.sbss .sbss.* .bss .bss.* COMMON)
        . = ALIGN(4);
        __bss_end = .;
    } > RAM
    __stack_top = ORIGIN(RAM) + LENGTH(RAM);
    ASSERT(__bss_end + 0x1000 <= __stack_top, "bellek yetersiz")
    /DISCARD/ : { *(.eh_frame .eh_frame_hdr .comment .note .note.*) }
}
