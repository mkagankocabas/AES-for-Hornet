function out = osk(v, cfg, islem)
% Osiloskop komutlari (SCPI, visadev uzerinden).
%   osk(v, cfg, 'kur')   : dalga formu aktarim ayarlari, bir kez
%   osk(v, cfg, 'arm')   : tek cekim, trigger bekleyecek duruma gelene kadar bekler
%   osk(v, cfg, 'bekle') : cekim bitene kadar bekler (trigger gelmezse hata)
%   y = osk(v, cfg, 'oku'): son cekimi volt olarak dondurur (satir vektoru)
%
% Kanal olcegi, zaman ekseni, trigger kaynagi/seviyesi on panelden ayarlanir:
%   trigger: JA1'in bagli oldugu giris, yukselen kenar, ~1.6 V
%   zaman ekseni: tum AES icin >= 520 us, sadece 1. tur icin ~80 us
% Komutlar Keysight InfiniiVision ve Tektronix MSO/DPO serisine gore yazildi,
% lab'daki modelin programlama kilavuzu ile kontrol edilmeli.

out = [];
tip = lower(char(cfg.osk_tip));
ch  = cfg.osk_kanal;

switch tip
case 'keysight'
    switch islem
    case 'kur'
        writeline(v, '*CLS');
        writeline(v, sprintf(':WAVeform:SOURce CHANnel%d', ch));
        writeline(v, ':WAVeform:FORMat BYTE');
        writeline(v, ':WAVeform:UNSigned ON');
        writeline(v, ':WAVeform:POINts:MODE RAW');
        writeline(v, sprintf(':WAVeform:POINts %d', cfg.osk_nokta));
    case 'arm'
        writeread(v, ':TER?');                 % eski trigger bayragini temizle
        writeline(v, ':SINGle');
        bekle_kosul(@() str2double(writeread(v, ':AER?')) == 1, cfg.osk_zaman_asimi, 'osiloskop arm olmadi');
    case 'bekle'
        bekle_kosul(@() str2double(writeread(v, ':TER?')) == 1, cfg.osk_zaman_asimi, 'osiloskop tetiklenmedi');
        writeread(v, '*OPC?');
    case 'oku'
        pre = str2double(strsplit(strtrim(char(writeread(v, ':WAVeform:PREamble?'))), ','));
        % format, type, points, count, xinc, xorig, xref, yinc, yorig, yref
        writeline(v, ':WAVeform:DATA?');
        raw = double(readbinblock(v, 'uint8'));
        flush(v);
        out = (raw - pre(10)) * pre(8) + pre(9);
    end

case 'tektronix'
    switch islem
    case 'kur'
        writeline(v, '*CLS');
        writeline(v, 'HEADer OFF');
        writeline(v, sprintf('DATa:SOUrce CH%d', ch));
        writeline(v, 'DATa:ENCdg RIBinary');
        writeline(v, 'WFMOutpre:BYT_Nr 1');
        writeline(v, 'DATa:STARt 1');
        writeline(v, sprintf('DATa:STOP %d', cfg.osk_nokta));
        writeline(v, 'ACQuire:STOPAfter SEQuence');
    case 'arm'
        writeline(v, 'ACQuire:STATE RUN');
        bekle_kosul(@() startsWith(strtrim(upper(char(writeread(v, 'TRIGger:STATE?')))), 'READY'), ...
                    cfg.osk_zaman_asimi, 'osiloskop arm olmadi');
    case 'bekle'
        bekle_kosul(@() str2double(writeread(v, 'ACQuire:STATE?')) == 0, cfg.osk_zaman_asimi, 'osiloskop tetiklenmedi');
    case 'oku'
        ymult = str2double(writeread(v, 'WFMOutpre:YMUlt?'));
        yoff  = str2double(writeread(v, 'WFMOutpre:YOFf?'));
        yzero = str2double(writeread(v, 'WFMOutpre:YZEro?'));
        writeline(v, 'CURVe?');
        raw = double(readbinblock(v, 'int8'));
        flush(v);
        out = (raw - yoff) * ymult + yzero;
    end

otherwise
    error('osk_tip "keysight" ya da "tektronix" olmali');
end

if ~isempty(out)
    out = reshape(out, 1, []);
end
end

function bekle_kosul(f, zaman_asimi, mesaj)
t0 = tic;
while ~f()
    if toc(t0) > zaman_asimi
        error(mesaj);
    end
    pause(0.001);
end
end
