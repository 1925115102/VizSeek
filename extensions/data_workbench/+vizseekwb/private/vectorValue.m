function x = vectorValue(x)
% Normalize supported scalar-per-row values for comparisons and arithmetic.
if ischar(x) && isrow(x), x = string(x); end
assert(ismatrix(x) && size(x,2)==1 && (isstring(x) || islogical(x) || ...
    (isnumeric(x) && isreal(x))),'VizSeek:Type','Expected numeric, logical or string column.');
if ~isstring(x)
    if isinteger(x)
        assert(all(abs(double(x))<flintmax),'VizSeek:Precision','Integer may lose precision.');
    end
    x = double(x);
end
end
