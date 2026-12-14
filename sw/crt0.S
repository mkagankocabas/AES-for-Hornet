# crt0.S - GSTL HORNET-RV32IM baslangic kodu: yigin, gp, mtvec, .bss temizligi, main
    .section .init, "ax"
    .global _start
_start:
    .option push
    .option norelax
    la   gp, __global_pointer$
    .option pop
    la   sp, __stack_top
    la   t0, __vectors
    ori  t0, t0, 1            # vektorlu kip
    csrw mtvec, t0
    la   a0, __bss_start      # reset dugmesinden sonra da temiz baslasin
    la   a1, __bss_end
1:  bgeu a0, a1, 2f
    sw   zero, 0(a0)
    addi a0, a0, 4
    j    1b
2:  call main
3:  j    3b

# Vektor tablosu: adres = mtvec + 4*neden. Hornet'te hizli kesme 0 (UART RX) neden 16.
    .balign 128
__vectors:
    .rept 16
    j    __unexpected
    .endr
    j    uart_rx_isr          # 16: UART RX
__unexpected:
    j    __unexpected
