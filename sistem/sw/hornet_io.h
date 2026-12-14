#ifndef HORNET_IO_H
#define HORNET_IO_H
#include <stdint.h>

#define UART_REG (*(volatile uint32_t *)0x20008010u)
#define UART_RX_BYTE (*(volatile uint8_t *)0x20008011u)
#define UART_STATUS  (*(volatile uint8_t *)0x20008012u)
#define GPIO_REG (*(volatile uint32_t *)0x20008020u)

#define UART_TX_BUSY 0x02u

#define IRQ_ON()  __asm__ volatile ("csrsi mstatus, 8")
#define IRQ_OFF() __asm__ volatile ("csrci mstatus, 8")

static inline void trig_high(void) { GPIO_REG = 1u; }
static inline void trig_low (void) { GPIO_REG = 0u; }

void    uart_init(void);
void    uart_putc(uint8_t c);
uint8_t uart_getc(void);

#endif
