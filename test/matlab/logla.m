function logla(fid, varargin)
% Ekrana ve log dosyasina ayni satiri yazar.
m = sprintf(varargin{:});
fprintf('%s\n', m);
if fid > 0
    fprintf(fid, '%s\n', m);
end
end
