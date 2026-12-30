function s = ruleText(c,aliases)
if isfield(c,'Args')
    parts = strings(1,numel(c.Args));
    for i=1:numel(parts), parts(i) = vizseekwb.ruleText(c.Args{i},aliases); end
    if strcmp(c.Op,'not'), s = "NOT ("+parts(1)+")";
    else, s = "("+strjoin(parts," "+upper(string(c.Op))+" ")+")"; end
    return
end
key = vizseekwb.fieldLabels(c.Column,aliases);
if strcmp(c.Op,'ismissing'), s = key+" is missing"; return; end
if ~isfield(c,'Value') || isempty(c.Value)
    value = "[Enter value]";
elseif iscell(c.Value)
    value = string(c.Value); value(strlength(value)==0) = "[Enter value]";
elseif isstring(c.Value) || ischar(c.Value)
    value = arrayfun(@(v)string(jsonencode(v)),string(c.Value));
else
    value = arrayfun(@(v)string(mat2str(v,15)),c.Value);
end
ops = struct('eq',"=",'ne',"≠",'gt',">",'ge',"≥",'lt',"<",'le',"≤");
switch c.Op
    case 'range'
        inc = [true true]; if isfield(c,'Inclusive'), inc = c.Inclusive; end
        signs = ["<","≤"];
        if numel(value)<2, value(2) = "[Enter value]"; end
        s = value(1)+" "+signs(1+inc(1))+" "+key+" "+signs(1+inc(2))+" "+value(2);
    case 'in'
        s = key+" in {"+strjoin(value(:)',", ")+"}";
    otherwise
        s = key+" "+ops.(c.Op)+" "+value;
end
end
