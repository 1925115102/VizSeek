function x = matchColumn(T,name)
name = vizseekwb.DataAdapter.name(name);
assert(ismember(name,T.Properties.VariableNames),'VizSeek:Columns','Missing column %s.',name);
x = T.(name);
assert(ismatrix(x) && size(x,2)==1 && (isstring(x) || iscategorical(x) || ...
    islogical(x) || (isnumeric(x) && isreal(x))),'VizSeek:Type','Expected scalar-valued column.');
if iscategorical(x)
    bad = ismissing(x);
    x = string(x);
    x(bad) = missing;
else
    x = vectorValue(x);
end
end
