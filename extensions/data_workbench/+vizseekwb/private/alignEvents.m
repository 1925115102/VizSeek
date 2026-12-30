function [v,d] = alignEvents(w,q)
% One transaction. Slice against an empty probe establishes the shared keys.
clock = tic;
p = q.Parameters;
assert(numel(q.Parents)>=2 && numel(unique(q.ParentIDs(2:end)))==numel(q.Parents)-1, ...
    'VizSeek:Inputs','Select distinct dependent variables.');
assert(isequal(sort(fieldnames(p)),sort({'Window';'Origin';'Offsets';'Policy';'Categories'})), ...
    'VizSeek:Parameters','Expected Window, Origin, Offsets, Policy and Categories.');
kind = vizseekwb.DataAdapter.name(p.Window);
zero = vizseekwb.DataAdapter.name(p.Origin);
assert(ismember(zero,{'onset','offset'}),'Choose onset or offset for zero.');
validateattributes(p.Offsets,{'numeric'},{'real','finite','size',[1 2]});
a = w.get(q.Parents{1});
checkSource(a,{'event','cevent'});
n = height(a.Variable.Data);
meta = a.Variable.Metadata;
rows = (1:n)';
if ~isempty(p.Categories)
    assert(strcmp(a.Variable.Type,'cevent'),'Categories require CEVENT.');
    validateattributes(p.Categories,{'numeric'},{'vector','real','finite'});
    c = struct('Op','in','Column','Code','Value',p.Categories);
    f = struct('Operator','Filter','Mode','where','Parameters',struct('Condition',c));
    a.Variable = runOperator(a,f,[]);
    a.Original = false;
    rows = a.Variable.Metadata.Workbench.RowIDs;
end
k = numel(rows);
r = struct('AlignmentPass',true,'Operator','Slice','Mode','relative','Parameters',struct('Policy',p.Policy));
if strcmp(kind,'original')
    assert(all(p.Offsets==0),'Original interval requires zero offsets.');
    r.Mode = 'event';
else
    r.Parameters.Reference = kind;
    r.Parameters.Offsets = p.Offsets;
end
tb = nan(k,2);
if isfield(meta,'AlignmentTrialBounds')
    tb = pairs(meta.AlignmentTrialBounds,n,rows);
    r.Parameters.TrialBounds = tb;
end
probe = struct('Name','WindowProbe','ID',0,'Original',true,'Variable',vizseekwb.DataAdapter('event',[]));
v0 = runOperator(probe,r,a);
R = v0.Metadata.Workbench.Slice.Registry;
r.CanonicalIDs = R.WindowID;
if k>0 && isfield(r.Parameters,'TrialBounds')
    keys = table(R.SubjectID,R.TrialID);
    [~,first,group] = unique(keys);
    assert(isequaln(tb,tb(first(group),:)),'VizSeek:Identity','Conflicting limits for one subject and trial.');
end
z = R.AnchorTimes(:,1+strcmp(zero,'offset'));
W = table(R.WindowID,reshape(R.SubjectID,[],1),reshape(R.TrialID,[],1), ...
    repmat(string(a.Name),k,1),repmat(a.ID,k,1),R.AnchorRows,R.AnchorTimes(:,1),R.AnchorTimes(:,2), ...
    repmat(string(zero),k,1),z,R.Requested(:,1),R.Requested(:,2),R.Effective(:,1),R.Effective(:,2), ...
    R.Valid,tb(:,1),tb(:,2),R.TrialClipped,R.Overlapping,'VariableNames', ...
    {'WindowID','SubjectID','TrialID','BaseName','BaseID','BaseRow','OnsetSec','OffsetSec', ...
    'Origin','ReferenceSec','RequestedStart','RequestedEnd','EffectiveStart','EffectiveEnd', ...
    'Valid','TrialStart','TrialEnd','TrialClipped','Overlapping'});
if ismember('Code',a.Variable.Data.Properties.VariableNames), W.BaseCategoryID = a.Variable.Data.Code; end
d.WindowSec = toc(clock);
d.ExtractionSec = 0;
d.RelativeSec = 0;
d.Windows = k;
d.Invalid = nnz(~R.Valid);
d.Filtered = n-k;
for j=1:numel(q.Parents)-1
    clock = tic;
    e = w.get(q.Parents{j+1});
    checkSource(e,{'event','cevent','cont','cstream'});
    request = r;
    m = e.Variable.Metadata;
    if isfield(m,'AlignmentCoverage')
        request.Parameters.Coverage = pairs(m.AlignmentCoverage,n,rows);
    end
    [part,diag] = runOperator(e,request,a);
    S = part.Metadata.Workbench.Slice;
    L = S.Registry;
    % Local membership indices are usable only after exact anchor validation.
    for key = ["AnchorID","AnchorRows","AnchorTimes","SubjectID","TrialID","Requested","Effective","Valid","WindowID"]
        assert(isequaln(L.(key),R.(key)),'VizSeek:Lineage','Window mismatch.');
    end
    b.Name = e.Name;
    b.SourceID = e.ID;
    b.Type = e.Variable.Type;
    b.WindowID = S.WindowID;
    b.SourceRow = S.SourceRows;
    b.Clipped = S.Clipped;
    hits = accumarray(S.SourceRows,1,[height(e.Variable.Data) 1]);
    b.Uses = hits(S.SourceRows);
    b.Count = L.Selected;
    b.First = 1+cumsum(b.Count)-b.Count;
    b.Available = ~L.MissingSource;
    b.Coverage = L.Coverage;
    assert(~any(L.MissingSource & L.CoverageKnown),'Missing sources cannot declare observed coverage.');
    b.CoveredSeconds = L.CoveredSeconds;
    b.Status = L.Status;
    b.Extent = repmat("unknown",k,1);
    known = R.Valid & L.CoverageKnown;
    b.Extent(known) = "partial";
    b.Extent(known & L.CoveredSeconds==R.EffectiveDuration) = "full";
    b.Extent(known & L.CoveredSeconds==0) = "outside";
    b.Extent(L.MissingSource) = "unavailable";
    b.Extent(~R.Valid) = "invalid";
    b.Conflict = L.CoverageConflict;
    actual = S.OriginalTimes;
    if size(actual,2)==2 && strcmp(p.Policy,'clip')
        actual = [max(actual(:,1),R.Effective(b.WindowID,1)),min(actual(:,2),R.Effective(b.WindowID,2))];
    end
    outside = actual(:,1)<L.Coverage(b.WindowID,1) | actual(:,end)>L.Coverage(b.WindowID,2);
    if size(actual,2)==1, outside = outside | actual>=L.Coverage(b.WindowID,2); end
    b.Conflict(b.WindowID(outside)) = true;
    d.ExtractionSec = d.ExtractionSec+toc(clock);
    clock = tic;
    b.Relative = actual-z(b.WindowID);
    if size(actual,2)==2, b.Effective = actual; else, b.Effective = []; end
    d.RelativeSec = d.RelativeSec+toc(clock);
    series(j) = b; %#ok<AGROW>
    diag.Name = e.Name;
    diag.SourceID = e.ID;
    d.Sources(j) = rmfield(diag,'Registry');
end
ref = struct('SourceID',a.ID,'SourceName',a.Name,'SourceType','table','RowIDs',rows, ...
    'Context',struct('SubjectID',W.SubjectID,'TrialID',W.TrialID,'WindowID',W.WindowID));
ref.RowFields = {};
v = vizseekwb.DataAdapter('table',W,struct('Workbench',ref,'Alignment',series));
end

function checkSource(e,types)
assert(e.Original && ismember(e.Variable.Type,types),'Expected an original behavioral variable.');
T = e.Variable.Data;
for key = ["SubjectID","TrialID"]
    if height(T)>0
        assert(ismember(key,string(T.Properties.VariableNames)) && ~any(ismissing(T.(key))) ...
            && (~isstring(T.(key)) || all(strlength(strtrim(T.(key)))>0)),'VizSeek:Identity','Supply explicit %s for %s.',key,e.Name);
    end
end
assert(~isfield(e.Variable.Metadata,'TrialTimesSec'), ...
    'VizSeek:Identity','Resolve TrialTimesSec into verified row scopes before alignment.');
end

function B = pairs(B,n,rows)
validateattributes(B,{'numeric'},{'real','2d','ncols',2});
assert(size(B,1)==n || size(B,1)==1,'Use one pair or one pair per original base event.');
if size(B,1)==1, B = repmat(B,numel(rows),1); else, B = B(rows,:); end
end


