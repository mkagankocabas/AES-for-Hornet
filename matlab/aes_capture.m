% aes_capture.m - Hornet yazilim AES'ten EM izi toplama (MATLAB tarafi)
%
% Her iz icin:  osiloskobu kur -> 'p'+16 B acik metin gonder -> kart JA1 tetigini
% kaldirir, AES calisir, tetigi indirir -> 16 B sifreli metni oku -> referansla
% karsilastir -> osiloskoptan dalga formunu oku -> kaydet.
%
% UART protokolu (firmware: sw/examples/aes-uart-fpga/aes_sca_main.c):
%   'v' -> 'H'     'k'+16B -> 'K'     'p'+16B -> 16B ct (tetikli)     diger -> 'E'
%
% OSILOSKOP KISMI LABA OZELDIR: scope_arm / scope_read fonksiyonlarini labin mevcut
% MATLAB koduyla doldurun (VISA kaynagi, kanal, ornekleme hizi). Geri kalan her sey
% bu haliyle calisir. Osiloskobu yokken denemek icin USE_SCOPE = false yapin.
%
% Gereken: MATLAB R2019b+ (serialport). Ciphertext kontrolu icin Python gerekmez.

%% Ayarlar
PORT      = "COM6";          % Aygit Yoneticisi'nde Nexys 4 DDR'in COM portu
BAUD      = 115200;
N_TRACES  = 1000;
KEY       = uint8(sscanf('2b7e151628aed2a6abf7158809cf4f3c', '%2x'))';
USE_SCOPE = false;           % osiloskop baglaninca true
OUT_FILE  = "aes_hornet_" + string(datetime('now','Format','yyyyMMdd_HHmmss')) + ".mat";

%% Seri port
s = serialport(PORT, BAUD, "Timeout", 2);
flush(s);
write(s, uint8('v'), "uint8");  assert(read(s,1,"uint8") == uint8('H'), "ping cevabi yok");
write(s, [uint8('k') KEY], "uint8");  assert(read(s,1,"uint8") == uint8('K'), "anahtar cevabi yok");
fprintf("Kart hazir, anahtar yuklendi.\n");

if USE_SCOPE, scope = scope_open(); end

%% Toplama dongusu
pts = zeros(N_TRACES,16,'uint8');  cts = zeros(N_TRACES,16,'uint8');
traces = [];  ok = false(N_TRACES,1);
logf = fopen(replace(OUT_FILE,".mat","_log.csv"), 'w');
fprintf(logf, "trace,plaintext,ciphertext,reference,ok\n");
for i = 1:N_TRACES
    pt = uint8(randi([0 255], 1, 16));
    if USE_SCOPE, scope_arm(scope); end            % 1) osiloskop tetik bekler (single)
    write(s, [uint8('p') pt], "uint8");            % 2) kart: tetik yukari, AES, tetik asagi
    ct = read(s, 16, "uint8");                     % 3) AES bitti -> ct geldi
    ref = aes128_ref(KEY, pt);
    ok(i) = isequal(ct, ref);
    if USE_SCOPE
        w = scope_read(scope);                     % 4) tetiklenen kaydi al
        if isempty(traces), traces = zeros(N_TRACES, numel(w), 'single'); end
        traces(i,:) = single(w);
    end
    pts(i,:) = pt;  cts(i,:) = ct;
    fprintf(logf, "%d,%s,%s,%s,%d\n", i-1, hexs(pt), hexs(ct), hexs(ref), ok(i));
    if ~ok(i), warning("iz %d: ciphertext uyusmadi", i-1); end
end
fclose(logf);
fprintf("%d iz, %d hata\n", N_TRACES, sum(~ok));
save(OUT_FILE, 'pts', 'cts', 'KEY', 'traces', 'ok', '-v7.3');
fprintf("kaydedildi: %s\n", OUT_FILE);

%% ---- osiloskop (LABIN KODUYLA DOLDURUN) -------------------------------
function scope = scope_open()
    % Ornek: scope = visadev("USB0::0x0699::...::INSTR");
    %        writeline(scope, "TRIGger:A:EDGE:SOUrce AUX"); writeline(scope, "TRIGger:A:EDGE:SLOpe RISe");
    error("scope_open: labin osiloskop baglanti kodunu buraya ekleyin");
end
function scope_arm(scope)
    % Ornek: writeline(scope, "ACQuire:STOPAfter SEQuence"); writeline(scope, "ACQuire:STATE RUN");
    error("scope_arm: labin kodunu ekleyin");
end
function w = scope_read(scope)
    % Ornek: tetiklenen kaydin bitmesini bekle, sonra CURVe? ile kanali oku
    error("scope_read: labin kodunu ekleyin");
end

%% ---- yardimcilar --------------------------------------------------------
function h = hexs(b), h = lower(reshape(dec2hex(b,2)',1,[])); end

function ct = aes128_ref(key, pt)
    % Saf MATLAB AES-128 (FIPS-197), firmware ile ayni bayt sirasi
    persistent SB
    if isempty(SB), SB = sbox(); end
    rk = expand(key, SB);
    st = bitxor(pt, rk(1,:));
    for r = 1:10
        st = SB(double(st)+1);                       % SubBytes
        st = st([1 6 11 16 5 10 15 4 9 14 3 8 13 2 7 12]);  % ShiftRows
        if r < 10, st = mixcols(st); end
        st = bitxor(st, rk(r+1,:));
    end
    ct = uint8(st);
end
function rk = expand(key, SB)
    rcon = uint8([1 2 4 8 16 32 64 128 27 54]);
    w = zeros(44,4,'uint8');  w(1:4,:) = reshape(key,4,4)';
    for i = 5:44
        t = w(i-1,:);
        if mod(i-1,4) == 0
            t = SB(double(t([2 3 4 1]))+1);  t(1) = bitxor(t(1), rcon((i-1)/4));
        end
        w(i,:) = bitxor(w(i-4,:), t);
    end
    rk = zeros(11,16,'uint8');
    for r = 1:11, rk(r,:) = reshape(w(4*r-3:4*r,:)',1,16); end
end
function o = mixcols(s)
    o = s;
    for c = 0:3
        a = s(4*c+1:4*c+4);
        x = xt(a);
        o(4*c+1) = bitxor(bitxor(x(1), bitxor(x(2),a(2))), bitxor(a(3),a(4)));
        o(4*c+2) = bitxor(bitxor(a(1), x(2)), bitxor(bitxor(x(3),a(3)), a(4)));
        o(4*c+3) = bitxor(bitxor(a(1), a(2)), bitxor(x(3), bitxor(x(4),a(4))));
        o(4*c+4) = bitxor(bitxor(bitxor(x(1),a(1)), a(2)), bitxor(a(3), x(4)));
    end
end
function y = xt(a)
    y = bitand(bitshift(uint16(a),1), 255);
    y = uint8(bitxor(y, uint16(bitand(a,128)>0)*27));
end
function SB = sbox()
    SB = uint8(sscanf(['637c777bf26b6fc53001672bfed7ab76ca82c97dfa5947f0add4a2af9ca472c0' ...
        'b7fd9326363ff7cc34a5e5f171d8311504c723c31896059a071280e2eb27b275' ...
        '09832c1a1b6e5aa0523bd6b329e32f8453d100ed20fcb15b6acbbe394a4c58cf' ...
        'd0efaafb434d338545f9027f503c9fa851a3408f929d38f5bcb6da2110fff3d2' ...
        'cd0c13ec5f974417c4a77e3d645d197360814fdc222a908846eeb814de5e0bdb' ...
        'e0323a0a4906245cc2d3ac629195e479e7c8376d8dd54ea96c56f4ea657aae08' ...
        'ba78252e1ca6b4c6e8dd741f4bbd8b8a703eb5664803f60e613557b986c11d9e' ...
        'e1f8981169d98e949b1e87e9ce5528df8ca1890dbfe6426841992d0fb054bb16'], '%2x'))';
end
