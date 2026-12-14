// hornet_aes_top'u Verilator ile calistirip UART'i sanal bir seri porta (pty) baglar.
// Boylece aes_collect.py karta baglanir gibi bu simulasyona baglanabilir.
// 1 saat cevrimi = 100 ns (10 MHz), UART 115200 baud.

#include "Vhornet_aes_top.h"
#include "verilated.h"

#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <string>
#include <chrono>
#include <fcntl.h>
#include <termios.h>
#include <unistd.h>

static volatile std::sig_atomic_t stop_flag = 0;
static void on_signal(int) { stop_flag = 1; }

static const int RX_BIT = 87;  // PC -> kart, 10e6/115200 = 86.8
static const int TX_BIT = 86;  // kart -> PC, uart_wb bolucusu 10e6/115200 = 86

int main(int argc, char **argv) {
    std::string log_path = "cosim.log", pty_file;
    double max_sec = 600.0;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--log") && i + 1 < argc) log_path = argv[++i];
        else if (!strcmp(argv[i], "--pty-file") && i + 1 < argc) pty_file = argv[++i];
        else if (!strcmp(argv[i], "--max-sec") && i + 1 < argc) max_sec = atof(argv[++i]);
    }
    std::signal(SIGTERM, on_signal);
    std::signal(SIGINT, on_signal);

    int master = posix_openpt(O_RDWR | O_NOCTTY);
    if (master < 0 || grantpt(master) || unlockpt(master)) { perror("pty"); return 1; }
    const char *slave_name = ptsname(master);
    int slave = open(slave_name, O_RDWR | O_NOCTTY);
    struct termios t;
    tcgetattr(slave, &t); cfmakeraw(&t); tcsetattr(slave, TCSANOW, &t);
    fcntl(master, F_SETFL, fcntl(master, F_GETFL) | O_NONBLOCK);

    FILE *lg = fopen(log_path.c_str(), "w");
    if (!lg) { perror("log"); return 1; }
    if (!pty_file.empty()) { FILE *f = fopen(pty_file.c_str(), "w"); fprintf(f, "%s\n", slave_name); fclose(f); }
    printf("PTY %s\n", slave_name); fflush(stdout);

    Verilated::commandArgs(argc, argv);
    Vhornet_aes_top *top = new Vhornet_aes_top;
    top->M100_clk_i = 0; top->rst_ni = 0; top->rx_i = 1;
    top->eval();

    unsigned long long cyc = 0;
    std::deque<uint8_t> rxq;
    int rx_state = -1, rx_cnt = 0; uint16_t rx_shift = 0;  // PC -> kart
    int tx_state = -1, tx_cnt = 0; uint8_t tx_byte = 0;     // kart -> PC
    unsigned long long rx_bytes = 0, tx_bytes = 0;
    int last_trig = 0; unsigned long long t_rise = 0;
    unsigned long long pulses = 0, wmin = ~0ull, wmax = 0, errors = 0, uart_during_trig = 0;
    auto t0 = std::chrono::steady_clock::now();

    fprintf(lg, "hornet_aes_top Verilator cosim, 10 MHz, UART 115200, pty %s\n", slave_name);
    fflush(lg);

    while (!stop_flag) {
        if (cyc == 20) top->rst_ni = 1;

        if ((cyc & 63) == 0) {
            uint8_t buf[256];
            ssize_t n = read(master, buf, sizeof buf);
            for (ssize_t i = 0; i < n; i++) rxq.push_back(buf[i]);
            if ((cyc & 0xFFFFF) == 0) {
                double s = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
                if (s > max_sec) { fprintf(lg, "zaman siniri (%.0f s)\n", max_sec); break; }
            }
        }

        // PC -> kart seri hat
        if (rx_state < 0 && !rxq.empty()) {
            rx_shift = (uint16_t)(0x200 | (rxq.front() << 1));  // start(0) + 8 veri + stop(1)
            rxq.pop_front(); rx_state = 0; rx_cnt = RX_BIT; rx_bytes++;
        }
        if (rx_state >= 0) {
            top->rx_i = (rx_shift >> rx_state) & 1;
            if (--rx_cnt == 0) { rx_cnt = RX_BIT; if (++rx_state == 10) { rx_state = -1; top->rx_i = 1; } }
        } else top->rx_i = 1;

        top->M100_clk_i = 0; top->eval();
        top->M100_clk_i = 1; top->eval();
        cyc++;

        // kart -> PC seri hat
        if (tx_state < 0) {
            if (top->tx_o == 0) { tx_state = 0; tx_cnt = TX_BIT + TX_BIT / 2; tx_byte = 0; }
        } else if (--tx_cnt == 0) {
            if (tx_state < 8) { tx_byte |= (uint8_t)(top->tx_o << tx_state); tx_state++; tx_cnt = TX_BIT; }
            else {
                if (top->tx_o != 1) { fprintf(lg, "[HATA] stop biti, cevrim %llu\n", cyc); errors++; }
                if (write(master, &tx_byte, 1) != 1) { fprintf(lg, "[HATA] pty yazilamadi\n"); errors++; }
                tx_bytes++; tx_state = -1;
            }
        }

        // tetik
        int trig = top->trigger;
        if (top->trigger_ja1 != trig) { errors++; }
        if (trig && !last_trig) {
            t_rise = cyc; pulses++;
        } else if (!trig && last_trig) {
            unsigned long long w = cyc - t_rise;
            if (w < wmin) wmin = w;
            if (w > wmax) wmax = w;
        }
        if (trig && (top->rx_i == 0 || top->tx_o == 0)) uart_during_trig++;
        last_trig = trig;
    }

    double s = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
    fprintf(lg, "simulasyon: %llu cevrim (%.3f s kart zamani), %.1f s gercek zaman\n", cyc, cyc * 1e-7, s);
    fprintf(lg, "UART: PC->kart %llu bayt, kart->PC %llu bayt\n", rx_bytes, tx_bytes);
    if (pulses)
        fprintf(lg, "tetik: %llu darbe, genislik %.1f - %.1f us\n", pulses, wmin * 0.1, wmax * 0.1);
    else
        fprintf(lg, "tetik: darbe yok\n");
    fprintf(lg, "tetik sirasinda UART hareketi: %llu cevrim\n", uart_during_trig);
    fprintf(lg, "hata: %llu\n", errors);
    fprintf(lg, "COSIM_RESULT: %s\n", (errors == 0 && uart_during_trig == 0 && pulses > 0) ? "PASS" : "FAIL");
    fclose(lg);
    top->final();
    delete top;
    close(slave); close(master);
    return 0;
}
