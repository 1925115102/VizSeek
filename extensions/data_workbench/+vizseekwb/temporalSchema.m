function s = temporalSchema(entry)
v = entry.Variable; m = v.Metadata;
T = v.Data([],:); cols = T.Properties.VariableNames;
s.Columns = cols; s.Type = v.Type;
if isfield(m,'Workbench'), s.Type = m.Workbench.SourceType; end
s.Text = cols(cellfun(@(k)isstring(T.(k)) || iscategorical(T.(k)),cols));
s.Times = strings(1,0);
kind = "no standard time";
if all(ismember({'OnsetSec','OffsetSec'},cols))
    s.Times = ["OnsetSec","OffsetSec"]; kind = "interval";
elseif ismember('TimeSec',cols)
    s.Times = "TimeSec"; kind = "point";
end
s.HasSlice = isfield(m,'Workbench') && isfield(m.Workbench,'Slice');
ids = intersect({'SubjectID','TrialID','WindowID'},cols);
for key = {'SubjectID','TrialID','WindowID'}
    if isfield(m,key{1}) && ~isempty(m.(key{1})), ids = union(ids,key); end
end
if isfield(m,'Workbench')
    ids = union(ids,intersect({'SubjectID','TrialID','WindowID'},fieldnames(m.Workbench.Context)'));
end
s.EntryName = entry.Name; s.Aliases = [];
if s.HasSlice
    ids = union(ids,{'WindowID'});
    for key = {'SubjectID','TrialID'}
        if ~isempty(m.Workbench.Slice.Registry.(key{1})), ids = union(ids,key); end
    end
end
s.Scope = "Protected: "+strjoin(string(ids),", ");
if isempty(ids), s.Scope = "No known identity fields"; end
absent = setdiff({'SubjectID','TrialID'},ids);
if ~isempty(absent), s.Scope = s.Scope+" · verify absent "+strjoin(string(absent),", "); end
s.Label = string(entry.Name)+" · "+v.Type+" · "+kind+" · "+height(v.Data)+" rows"+newline+"Identity: "+strjoin(string(ids),", ");
s.Label = splitlines(s.Label);
end


