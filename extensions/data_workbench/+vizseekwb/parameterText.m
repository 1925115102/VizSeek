function text = parameterText(v)
% Human-readable typed snapshot, not executable input.
if isstruct(v) && isscalar(v)
    if isempty(fieldnames(v)), text = "struct()"; return; end
    keys = string(fieldnames(v)); lines = strings(size(keys));
    for i=1:numel(keys)
        lines(i) = keys(i)+" = "+vizseekwb.parameterText(v.(keys(i)));
    end
    text = "{"+newline+join(lines,newline)+newline+"}";
elseif iscell(v)
    items = cellfun(@vizseekwb.parameterText,v,'UniformOutput',false);
    text = "cell "+mat2str(size(v))+" ["+join(string(items(:)),newline)+"]";
elseif ischar(v) || isstring(v)
    text = string(class(v))+" "+mat2str(size(v))+" "+string(jsonencode(v));
elseif isnumeric(v) || islogical(v)
    text = string(class(v))+" "+string(mat2str(v,17));
else
    text = string(class(v))+" "+mat2str(size(v));
end
end
