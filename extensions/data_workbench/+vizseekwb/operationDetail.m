function x = operationDetail(s,id)
r = s.Engine.History(id); q = r.Request; w = s.Workspace;
x.Output = ~isempty(r.OutputID) && w.has(r.Output) && w.get(r.Output).ID==r.OutputID;
x.Parents = strings(1,0); x.Inputs = false(1,0);
x.Title = "#"+id+"  "+q.Operator+" / "+q.Mode+"  ·  "+r.Status;
x.Info = ["Started UTC  "+string(r.StartedUTC);"Output  "+string(r.Output)+"  "+label(x.Output,r.OutputID)];
if isfield(q,'Parents')
    x.Parents = reshape(string(q.Parents),1,[]);
    for j=1:numel(x.Parents)
        name = x.Parents(j); uid = [];
        if isfield(q,'ParentIDs'), uid = q.ParentIDs(j); end
        x.Inputs(j) = ~isempty(uid) && w.has(name) && w.get(name).ID==uid;
        x.Info(end+1) = "Input  "+name+"  "+label(x.Inputs(j),uid);
    end
end
x.Revise = strcmp(r.Status,'succeeded') && ~isempty(x.Inputs) && all(x.Inputs);
x.Technical = ""; x.Error = "";
if strcmp(r.Status,'failed')
    if isempty(r.ErrorID)
        x.Error = "Unexpected failure · "+string(r.Message);
    else
        e = vizseekwb.describeError(r);
        x.Error = upper(e.Category)+" · "+e.Detail+newline+e.Hint;
    end
    x.Technical = string(r.ErrorID)+newline+string(r.Message);
end
x.Views = strings(1,0); x.Metrics = strings(0,1);
if ~isfield(r.Diagnostics,'Handler')
    x.Metrics = "No handler diagnostics recorded."; return
end
d = r.Diagnostics.Handler;
x.Metrics = ["EXECUTION  /  "+q.Operator;fields(d,0)];
if ~x.Output, x.Metrics(end+1) = "Output unavailable. Only saved diagnostics are shown."; end
switch q.Operator
    case 'Select'
        if x.Inputs(1)
            before = w.get(x.Parents(1)).Variable.Data.Properties.VariableNames;
            x.Metrics(end+1) = "Removed  "+strjoin(string(setdiff(before,d.Columns,'stable')),", ");
            x.Metrics(end+1) = "Retained in order  "+strjoin(string(d.Columns),", ");
        end
        if x.Output
            ref = w.get(r.Output).Variable.Metadata.Workbench;
            x.Metrics(end+1) = "Protected context  "+strjoin(string(fieldnames(ref.Context)),", ");
        end
    case 'Filter'
        if isfield(d,'Rejected'), x.Views = "Rejected"; end
        x.Metrics(end+1) = "Only true survives. Unknown is excluded. Per-row reasons are not recorded.";
    case 'Mutate'
        if x.Output, x.Views = "New column"; end
        x.Metrics(end+1) = "Missing output alone cannot identify an invalid operation.";
    case 'Group'
        if x.Output && isfield(d,'Group'), x.Views = ["Groups","Assignments"]; end
        x.Metrics(end+1) = "Grouping does not establish independence.";
    case 'Aggregate'
        if x.Output, x.Views = reshape(string(fieldnames(d.Statistics)),1,[]); end
        x.Metrics(end+1) = "Members and contributors differ. Duration sums may double-count overlap.";
    case 'Slice'
        if x.Output, x.Views = ["Windows","Window links"]; end
        x.Metrics(end+1) = "Empty does not imply full observation.";
    case 'Match'
        if x.Output && isfield(d,'LeftRows')
            x.Views = ["Anchors","Match links","Reused right rows"];
            x.Metrics(end+1) = "Limit  "+w.get(r.Output).Variable.Metadata.Workbench.Match.Parameters.Limit;
            x.Metrics(end+1) = "Check coverage before interpreting unmatched rows.";
        end
    case 'Sequence'
        if x.Output, x.Views = "Sequence links"; end
        x.Metrics(end+1) = "Ties use input position. Tied row IDs are not stored separately.";
end
end

function text = label(ok,id)
text = "unavailable";
if ok, text = "available"; end
if ~isempty(id), text = "#"+id+" · "+text; end
end

function lines = fields(d,depth)
lines = strings(0,1);
for k = string(fieldnames(d))'
    v = d.(k); prefix = "  ";
    if isstruct(v) && isscalar(v) && depth<2
        lines = [lines;upper(k);fields(v,depth+1)]; %#ok<AGROW>
        continue
    end
    value = string(class(v))+" "+mat2str(size(v));
    if ischar(v), value = string(v);
    elseif iscellstr(v) && ~isempty(v), value = strjoin(string(v(:)),", ");
    elseif (isnumeric(v) || islogical(v)) && numel(v)<=8, value = string(mat2str(v));
    elseif isstring(v) && numel(v)<=8 && ~isempty(v), value = strjoin(v(:),", ");
    end
    if ismember(k,["InvalidWeights","InvalidDomain","InvalidIntervals","ZeroDenominators","InvalidWindows","DuplicateOrdering","CardinalityViolation","MissingOrderRows","NegativeGaps","IdentityConflicts"]) ...
            && isscalar(v) && v>0
        prefix = "Check · ";
    end
    lines(end+1,1) = prefix+k+"   "+value; %#ok<AGROW>
    if numel(lines)>=120, lines(end+1) = "See record pages for further detail."; break; end %#ok<AGROW>
end
end
