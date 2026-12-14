/* uart.c - GSTL uart_wb surucusu.
 * uart_wb'de "bayt geldi" durumu yalnizca 1 saat cevrimi surer, yoklama ile
 * yakalanamaz. Bu yuzden alim hizli kesme 0 ile yapilir ve kuyruga yazilir. */
#include "hornet_io.h"

static volatile uint8_t  rx_q[64];
static volatile uint32_t rx_head, rx_tail;

__attribute__((interrupt("machine"))) void uart_rx_isr(void)
{
    uint32_t h = rx_head;
    rx_q[h & 63u] = UART_RX_BYTE;
    rx_head = h + 1u;
}

void uart_init(void)
{
    uint32_t m = 1u << 16;                        /* mie: hizli kesme 0 */
    __asm__ volatile ("csrw mie, %0" :: "r"(m));
    IRQ_ON();
}

void uart_putc(uint8_t c)
{
    while (UART_STATUS & UART_TX_BUSY)
        ;
    UART_REG = c;
    __asm__ volatile ("nop\nnop");                /* mesgul biti 2 cevrim sonra kalkar */
}

uint8_t uart_getc(void)
{
    uint32_t t = rx_tail;
    while (rx_head == t)
        ;
    uint8_t c = rx_q[t & 63u];
    rx_tail = t + 1u;
    return c;
}
