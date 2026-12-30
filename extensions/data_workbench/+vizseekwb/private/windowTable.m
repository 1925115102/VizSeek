function [value,d] = windowTable(entry,ws)
m = entry.Variable.Metadata;
assert(~entry.Original && isfield(m,'Workbench') && isfield(m.Workbench,'Slice'), ...
    'VizSeek:Registry','Expected a Slice registry.');
old = m.Workbench;
R = old.Slice.Registry;
T = table(R.WindowID,'VariableNames',{'WindowID'});
for key = string(fieldnames(R))'
    if ismember(key,["WindowID","AnchorID","AnchorSourceID","AnchorName"]), continue; end
    if ~isempty(R.(key)) || size(R.(key),2)>0, T.(key) = R.(key); end
end
n = height(T);
if ~isempty(R.AnchorID)
    T.AnchorID = repmat(R.AnchorID,n,1);
    T.AnchorSourceID = repmat(R.AnchorSourceID,n,1);
    T.AnchorName = repmat(string(R.AnchorName),n,1);
end
ref.SourceID = old.SourceID;
ref.SourceName = old.SourceName;
ref.SourceType = 'table';
ref.RowIDs = repmat({zeros(0,1)},n,1);
if ~isempty(R.AnchorSourceID)
    ref.SourceID = R.AnchorSourceID;
    inventory = ws.list();
    ref.SourceName = char(inventory.Name(inventory.ID==R.AnchorSourceID));
    ref.RowIDs = num2cell(R.AnchorRows(:));
end
ref.Registry = R;
ref.RowFields = {};
ref.Context = struct('WindowID',R.WindowID);
value = vizseekwb.DataAdapter('table',T,struct('Workbench',ref));
d = struct('InputRows',height(entry.Variable.Data),'OutputRows',n);
end


