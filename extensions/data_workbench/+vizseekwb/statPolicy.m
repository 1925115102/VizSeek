function text = statPolicy(method)
switch method
    case 'countRows', text = 'All member rows, including missing. Empty = 0.';
    case 'countMissing', text = 'Only missing values contribute. Empty = 0.';
    case {'countValid','countDistinct'}, text = 'Skip missing. No valid rows = 0.';
    case 'weightedMean', text = 'Skip missing and zero weights. Negative or infinite weight invalidates group. Zero or nonfinite sum → NaN.';
    case 'proportion', text = 'Binary ones / rows (includes missing) or valid (excludes missing). Zero denominator → NaN.';
    case {'std','variance'}, text = 'Skip missing. Sample n−1 or population n. Zero denominator → NaN.';
    case 'quantile', text = 'MATLAB quantile(x,p) on valid values. Empty → NaN.';
    case 'iqr', text = 'MATLAB Q(.75) − Q(.25) on valid values. Empty → NaN.';
    case 'mad', text = 'Unscaled median |x − median(x)| on valid values. Empty → NaN.';
    case 'sum', text = 'Skip missing. Empty → NaN. Duration sum can count overlapping time twice.';
    otherwise, text = 'Skip missing. No valid observations → NaN.';
end
end
