function s = editorPreview(x)
% Descriptive only. Format the exact request, including vector boundaries.
if isstruct(x)
    if isfield(x,'Args')
        parts = cellfun(@vizseekwb.editorPreview,x.Args,'UniformOutput',false);
        s = "("+join(string(parts(:)), " "+upper(string(x.Op))+" ")+")";
        if strcmp(x.Op,'not'), s = "NOT "+s; end
    elseif isfield(x,'Op')
        op = string(x.Op);
        if op=="ge", op = ">="; end
        s = string(x.Column)+" "+op;
        if isfield(x,'Value'), s = s+" "+vizseekwb.editorPreview(x.Value); end
        if isfield(x,'Inclusive'), s = s+" inclusive "+vizseekwb.editorPreview(x.Inclusive); end
    else
        keys = string(fieldnames(x));
        parts = strings(size(keys));
        for i=1:numel(keys)
            parts(i) = keys(i)+" = "+vizseekwb.editorPreview(x.(keys(i)));
        end
        s = join(parts,", ");
        if isscalar(keys) && keys=="Column", s = "("+s+")"; end
    end
elseif ischar(x)
    s = string(x);
elseif isstring(x)
    s = string(jsonencode(x));
elseif islogical(x)
    s = string(jsonencode(x));
else
    s = string(mat2str(x,17));
    if isscalar(x) && str2double(string(x))==x, s = string(x); end
end
end

