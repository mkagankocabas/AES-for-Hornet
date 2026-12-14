% aes_capture.m
% Hornet uzerindeki yazilim AES'ten osiloskop ile iz toplama.
% UART ve osiloskop ayni dongude: her iz icin
%   1) osiloskop tek cekime kurulur ve trigger beklemeye gecer
%   2) 'p' + 16 bayt plaintext gonderilir -> kart trigger'i kaldirir, AES calisir
%   3) 16 bayt ciphertext okunur, referans AES ile kontrol edilir
%   4) osiloskoptan dalga formu okunur ve kaydedilir
% Ciktilar: loglar/<tarih_saat>/ altinda run.log, traces.csv, izler.mat
%
% Gerekenler: MATLAB R2021a+ (serialport, visadev), Instrument Control Toolbox.
% Osiloskopsuz denemek icin cfg.osk_kullan = false (sadece UART + AES kontrolu).

clear; clc;

%% Ayarlar
cfg.port      = 'COM6';
cfg.baud      = 115200;
cfg.n         = 10000;     % iz sayisi
cfg.key       = '2b7e151628aed2a6abf7158809cf4f3c';
cfg.key_her   = 0;         % 0: hep ayni key. >0: her key_her izde bir yeni rastgele key
cfg.kayit_her = 1000;      % bu kadar izde bir izler.mat ara kaydi

cfg.osk_kullan      = true;
cfg.osk_adres       = 'USB0::0x0957::0x1796::XXXXXXXX::0::INSTR';  % visadevlist ile bak
cfg.osk_tip         = 'keysight';   % 'keysight' ya da 'tektronix'
cfg.osk_kanal       = 1;            % guc izinin bagli oldugu kanal
cfg.osk_nokta       = 5000;         % iz basina ornek sayisi
cfg.osk_zaman_asimi = 2;            % s

%% Hazirlik
hex2u8 = @(x) uint8(sscanf(x, '%2x').');
u82hex = @(x) sprintf('%02x', x);

klasor = fullfile('loglar', datestr(now, 'yyyymmdd_HHMMSS'));
mkdir(klasor);
lg  = fopen(fullfile(klasor, 'run.log'), 'w');
csv = fopen(fullfile(klasor, 'traces.csv'), 'w');
fprintf(csv, 'trace,t_s,key,plaintext,ciphertext,reference,ok\n');

logla(lg, 'aes_capture.m  %s', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
logla(lg, 'port=%s baud=%d n=%d key_her=%d osiloskop=%d', cfg.port, cfg.baud, cfg.n, cfg.key_her, cfg.osk_kullan);

s = serialport(cfg.port, cfg.baud, 'Timeout', 2);
pause(0.1);
flush(s);

write(s, uint8('v'), 'uint8');
r = uint8(read(s, 1, 'uint8'));
if ~isequal(r, uint8('H'))
    error('kart cevap vermiyor (ping). COM portu ve bitstream yuklu mu?');
end
logla(lg, 'ping ''v'' -> ''H'' OK');

if cfg.osk_kullan
    v = visadev(cfg.osk_adres);
    v.Timeout = 5;
    logla(lg, 'osiloskop: %s', strtrim(char(writeread(v, '*IDN?'))));
    osk(v, cfg, 'kur');
    izler = zeros(cfg.n, cfg.osk_nokta, 'single');
else
    izler = [];
end

pt  = zeros(cfg.n, 16, 'uint8');
ct  = zeros(cfg.n, 16, 'uint8');
key = zeros(cfg.n, 16, 'uint8');
ok  = false(cfg.n, 1);

k = hex2u8(cfg.key);
kayit = {'izler', 'pt', 'ct', 'key', 'ok', 'cfg', 'n_kayit'};

%% Toplama
t0 = tic;
for i = 1:cfg.n
    if i == 1 || (cfg.key_her > 0 && mod(i - 1, cfg.key_her) == 0)
        if i > 1
            k = uint8(randi([0 255], 1, 16));
        end
        write(s, [uint8('k') k], 'uint8');
        r = uint8(read(s, 1, 'uint8'));
        if ~isequal(r, uint8('K'))
            error('key yuklenemedi (iz %d)', i);
        end
        logla(lg, 'key ''k'' -> ''K'' OK  key=%s', u82hex(k));
    end

    p = uint8(randi([0 255], 1, 16));

    if cfg.osk_kullan
        osk(v, cfg, 'arm');
    end

    write(s, [uint8('p') p], 'uint8');
    c = uint8(read(s, 16, 'uint8'));
    if numel(c) ~= 16
        logla(lg, 'HATA: iz %d, 16 bayt gelmedi (%d)', i - 1, numel(c));
        break;
    end

    ref = aes128_sifrele(k, p);
    ok(i) = isequal(c, ref);
    if ~ok(i)
        logla(lg, '[HATA] iz %d ct uyusmadi', i - 1);
    end

    if cfg.osk_kullan
        osk(v, cfg, 'bekle');
        y = osk(v, cfg, 'oku');
        m = min(numel(y), cfg.osk_nokta);
        izler(i, 1:m) = single(y(1:m));
    end

    pt(i, :) = p; ct(i, :) = c; key(i, :) = k;
    fprintf(csv, '%d,%.4f,%s,%s,%s,%s,%d\n', i - 1, toc(t0), u82hex(k), u82hex(p), u82hex(c), u82hex(ref), ok(i));

    if mod(i, 100) == 0
        logla(lg, '%d / %d iz, %d hata, %.1f s', i, cfg.n, sum(~ok(1:i)), toc(t0));
    end
    if mod(i, cfg.kayit_her) == 0 && i < cfg.n
        n_kayit = i;
        if exist('OCTAVE_VERSION', 'builtin')
            save('-v7', fullfile(klasor, 'izler.mat'), kayit{:});
        else
            save(fullfile(klasor, 'izler.mat'), kayit{:}, '-v7.3');
        end
    end
end

n_ok = i;
if numel(c) ~= 16
    n_ok = i - 1;
end
n_kayit = n_ok;
if exist('OCTAVE_VERSION', 'builtin')
    save('-v7', fullfile(klasor, 'izler.mat'), kayit{:});
else
    save(fullfile(klasor, 'izler.mat'), kayit{:}, '-v7.3');
end
logla(lg, '%d iz, %d hata, %.1f s', n_ok, sum(~ok(1:n_ok)), toc(t0));
if n_ok == cfg.n && all(ok)
    logla(lg, 'SONUC: PASS');
else
    logla(lg, 'SONUC: FAIL');
end
logla(lg, 'log klasoru: %s', klasor);

fclose(csv);
fclose(lg);
clear s v;
