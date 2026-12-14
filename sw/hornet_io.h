/* hornet_io.h - GSTL HORNET-RV32IM UART ve tetik erisimi (rtl/soc/hornet_aes_top.v) */
#ifndef HORNET_IO_H
#define HORNET_IO_H
#include <stdint.h>

#define UART_REG (*(volatile uint32_t *)0x20008010u)
#define UART_RX_BYTE (*(volatile uint8_t *)0x20008011u)  /* son alinan bayt */
#define UART_STATUS  (*(volatile uint8_t *)0x20008012u)  /* bit 1: TX mesgul */
#define GPIO_REG (*(volatile uint32_t *)0x20008020u)

/* UART_REG yazma: [7:0] gonder. Durum bayt olarak okunur: hic bayt alinmadan once
   RX yazmaci tanimsizdir, 32 bit okumak bunu kosula tasir. */
#define UART_TX_BUSY 0x02u

#define IRQ_ON()  __asm__ volatile ("csrsi mstatus, 8")
#define IRQ_OFF() __asm__ volatile ("csrci mstatus, 8")

/* Tetik: GPIO bit 0 -> PMOD JA8 (JA1 ve LED0 ayna) */
static inline void trig_high(void) { GPIO_REG = 1u; }
static inline void trig_low (void) { GPIO_REG = 0u; }

void    uart_init(void);          /* RX kesmesini acar */
void    uart_putc(uint8_t c);
uint8_t uart_getc(void);          /* bayt gelene kadar bekler */

#endif
