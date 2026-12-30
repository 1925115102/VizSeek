function x = readColumn(T,name)
name = vizseekwb.DataAdapter.name(name);
assert(ismember(name,T.Properties.VariableNames),'VizSeek:Columns','Unknown column: %s',name);
x = T.(name);
assert(~ischar(x),'VizSeek:Type','Use a string column.');
x = vectorValue(x);
end
