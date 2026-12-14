    .section .init, "ax"
    .global _start
_start:
    .option push
    .option norelax
    la   gp, __global_pointer$
    .option pop
    la   sp, __stack_top
    la   t0, __vectors
    ori  t0, t0, 1
    csrw mtvec, t0
    la   a0, __bss_start
    la   a1, __bss_end
1:  bgeu a0, a1, 2f
    sw   zero, 0(a0)
    addi a0, a0, 4
    j    1b
2:  call main
3:  j    3b

    .balign 128
__vectors:
    .rept 16
    j    __unexpected
    .endr
    j    uart_rx_isr
__unexpected:
    j    __unexpected
