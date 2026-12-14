function ct = aes128_sifrele(key, pt)
% AES-128 sifreleme (FIPS-197), ciphertext kontrolu icin referans.
%   key, pt: 16 elemanli uint8 satir vektoru
%   ct     : 16 elemanli uint8 satir vektoru
% Bayt sirasi Hornet'teki C kodu ile ayni (state = 16 bayt, sutun sutun).

persistent SBOX
if isempty(SBOX)
    SBOX = uint8([
         99 124 119 123 242 107 111 197  48   1 103  43 254 215 171 118
        202 130 201 125 250  89  71 240 173 212 162 175 156 164 114 192
        183 253 147  38  54  63 247 204  52 165 229 241 113 216  49  21
          4 199  35 195  24 150   5 154   7  18 128 226 235  39 178 117
          9 131  44  26  27 110  90 160  82  59 214 179  41 227  47 132
         83 209   0 237  32 252 177  91 106 203 190  57  74  76  88 207
        208 239 170 251  67  77  51 133  69 249   2 127  80  60 159 168
         81 163  64 143 146 157  56 245 188 182 218  33  16 255 243 210
        205  12  19 236  95 151  68  23 196 167 126  61 100  93  25 115
         96 129  79 220  34  42 144 136  70 238 184  20 222  94  11 219
        224  50  58  10  73   6  36  92 194 211 172  98 145 149 228 121
        231 200  55 109 141 213  78 169 108  86 244 234 101 122 174   8
        186 120  37  46  28 166 180 198 232 221 116  31  75 189 139 138
        112  62 181 102  72   3 246  14  97  53  87 185 134 193  29 158
        225 248 152  17 105 217 142 148 155  30 135 233 206  85  40 223
        140 161 137  13 191 230  66 104  65 153  45  15 176  84 187  22
    ]);
    SBOX = reshape(SBOX.', 1, 256);
end

key = uint8(key(:).');
s   = uint8(pt(:).');
rk  = anahtar_genislet(key, SBOX);

s = bitxor(s, rk(1:16));
for tur = 1:10
    s = SBOX(double(s) + 1);                      % SubBytes
    s = s([1 6 11 16 5 10 15 4 9 14 3 8 13 2 7 12]); % ShiftRows
    if tur < 10
        s = sutun_karistir(s);                    % MixColumns
    end
    s = bitxor(s, rk(16*tur + (1:16)));           % AddRoundKey
end
ct = s;
end

function rk = anahtar_genislet(key, SBOX)
rcon = uint8([1 2 4 8 16 32 64 128 27 54]);
rk = zeros(1, 176, 'uint8');
rk(1:16) = key;
for i = 4:43
    t = rk(4*(i-1) + (1:4));
    if mod(i, 4) == 0
        t = SBOX(double(t([2 3 4 1])) + 1);
        t(1) = bitxor(t(1), rcon(i/4));
    end
    rk(4*i + (1:4)) = bitxor(rk(4*(i-4) + (1:4)), t);
end
end

function s = sutun_karistir(s)
for c = 0:3
    a = s(4*c + (1:4));
    h = bitxor(bitxor(a(1), a(2)), bitxor(a(3), a(4)));
    s(4*c + 1) = bitxor(bitxor(a(1), h), xt(bitxor(a(1), a(2))));
    s(4*c + 2) = bitxor(bitxor(a(2), h), xt(bitxor(a(2), a(3))));
    s(4*c + 3) = bitxor(bitxor(a(3), h), xt(bitxor(a(3), a(4))));
    s(4*c + 4) = bitxor(bitxor(a(4), h), xt(bitxor(a(4), a(1))));
end
end

function y = xt(x)
% GF(2^8) icinde 2 ile carpma
y = bitshift(x, 1);   % uint8: tasan bit atilir
if x >= 128
    y = bitxor(y, uint8(27));
end
end
