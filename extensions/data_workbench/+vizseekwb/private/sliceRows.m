function [out,ref,m,d] = sliceRows(T,ref,m,p,mode,anchor,request)
% Registry is an immutable snapshot. SliceIndex tracks current memberships.
assert(~isfield(ref,'Slice') && ~iscell(ref.RowIDs),'VizSeek:Lineage', ...
    'Slice needs a pre-summary, unsliced source.');
n = height(T);
anchored = ~isempty(anchor);
allowed = {'Policy','Coverage','TimeFields','Units','SharedScope'};
switch mode
    case {'absolute','trial'}
        allowed = [allowed {'Bounds','SubjectID','TrialID'}];
    case {'event','relative'}
        allowed = [allowed {'TrialBounds'}];
        if strcmp(mode,'relative')
            allowed = [allowed {'Reference','Offsets','RelativeTime','Origin'}];
        end
    otherwise
        error('VizSeek:Mode','Unknown Slice mode.');
end
assert(all(ismember(fieldnames(p),allowed)) && isfield(p,'Policy'),'VizSeek:Parameters','Invalid Slice fields.');
policy = vizseekwb.DataAdapter.name(p.Policy);
assert(ismember(policy,{'clip','overlap','contained','onsetWithin','offsetWithin'}), ...
    'VizSeek:Policy','Invalid boundary policy.');
fields = timeNames(ref.SourceType,p);
times = timeValues(T,fields);
interval = numel(fields)==2;
good = all(isfinite(times),2);
d.InputRows = n;
d.MissingTemporalRows = nnz(~good);
d.InvalidIntervals = 0;
if interval
    bad = times(:,2)<=times(:,1);
    d.InvalidIntervals = nnz(good & bad);
    good = good & ~bad;
end
[R,win,origin] = windows(p,mode,anchor,m);
k = size(win,1);
alignmentPass = isfield(request,'AlignmentPass');
if alignmentPass && isfield(request,'CanonicalIDs')
    R.WindowID = request.CanonicalIDs;
else
    R.WindowID = (1:k)';
end
R.Requested = win;
R.Valid = validBounds(win);
if anchored, R.Valid = R.Valid & validBounds(R.AnchorTimes); end
if isfield(p,'TrialBounds')
    tb = boundsMatrix(p.TrialBounds,k);
    R.Valid = R.Valid & validBounds(tb) & R.AnchorTimes(:,1)>=tb(:,1) & R.AnchorTimes(:,2)<=tb(:,2);
    win = [max(win(:,1),tb(:,1)), min(win(:,2),tb(:,2))];
end
R.TrialClipped = any(win~=R.Requested,2) & all(isfinite(R.Requested),2);
R.Valid = R.Valid & validBounds(win);
win(~R.Valid,:) = NaN;
R.Effective = win;
R.RequestedDuration = diff(R.Requested,1,2);
R.EffectiveDuration = diff(win,1,2);
R.Coverage = nan(k,2);
if isfield(p,'Coverage')
    R.Coverage = boundsMatrix(p.Coverage,k);
    assert(all(validBounds(R.Coverage) | all(isnan(R.Coverage),2)), ...
        'VizSeek:Coverage','Use valid coverage or [NaN NaN].');
end
R.CoverageKnown = validBounds(R.Coverage);
R.CoveredSeconds = nan(k,1);
known = R.Valid & R.CoverageKnown;
R.CoveredSeconds(known) = max(0,min(win(known,2),R.Coverage(known,2))- ...
    max(win(known,1),R.Coverage(known,1)));
missingSource = flag(m,'SourceMissing');
assert(~missingSource || n==0,'VizSeek:Source','Missing source must be an empty snapshot.');
R.MissingSource = repmat(missingSource,k,1);
R.Selected = zeros(k,1);
R.Status = strings(k,1);
R.Overlapping = false(k,1);
shared = flag(p,'SharedScope');
ids = struct();
for key = ["SubjectID","TrialID"]
    src = identity(T,m,ref,key);
    if anchored
        a = anchor.Variable;
        target = identity(a.Data,a.Metadata,R.AnchorRef,key);
    elseif isfield(p,key)
        target = idVector(p.(key),k);
    else
        target = [];
    end
    isTrial = key=="TrialID";
    timeScoped = isTrial && (strcmp(mode,'trial') || isfield(p,'TrialBounds'));
    if k>0 && isempty(target) && ~isempty(src) && ~anchored && ~timeScoped
        assert(isscalar(unique(src)),'VizSeek:Identity','Specify %s for each window.',key);
        target = repmat(src(1),k,1);
    end
    if n==0 && k>0 && isfield(m,key) && isscalar(m.(key))
        fixed = idVector(m.(key),k);
        if isempty(target) && ~anchored && ~timeScoped
            target = fixed;
        elseif ~isempty(target)
            assert(isequal(fixed,target),'VizSeek:Identity','Empty source has incompatible %s.',key);
        end
    end
    if k>0 && n>0
        if isempty(src) && isempty(target)
            assert(~anchored || shared || timeScoped,'VizSeek:Identity', ...
                'Missing %s. Confirm a shared scope or supply keys.',key);
        elseif isempty(src)
            assert(timeScoped,'VizSeek:Identity','Source lacks %s.',key);
        elseif isempty(target)
            assert(isTrial && strcmp(mode,'trial') && k==1 && isscalar(unique(src)), ...
                'VizSeek:Identity','Missing window %s.',key);
            target = repmat(src(1),k,1);
        else
            assert(isstring(target)==isstring(src),'VizSeek:Identity','Incompatible key types.');
        end
    end
    if isTrial && anchored && isempty(target) && isfield(a.Metadata,'TrialTimesSec') && ...
            size(a.Metadata.TrialTimesSec,1)>1 && k>0
        assert(timeScoped,'VizSeek:Identity','Multiple anchor trials require verified bounds or keys.');
    end
    if isTrial && isempty(src) && isfield(m,'TrialTimesSec') && size(m.TrialTimesSec,1)>1
        assert(timeScoped,'VizSeek:Identity','Multi-trial source needs trial bounds or verified row IDs.');
        trials = boundsMatrix(m.TrialTimesSec);
        for j = find(R.Valid)'
            touched = validBounds(trials) & trials(:,1)<win(j,2) & trials(:,2)>win(j,1);
            assert(nnz(touched)==1 && trials(touched,1)<=win(j,1) && trials(touched,2)>=win(j,2), ...
                'VizSeek:Identity','Window must fit exactly one known trial.');
        end
    end
    ids.(key) = src;
    R.(key) = target;
end
if anchored, R = rmfield(R,'AnchorRef'); end
R.SubjectConflicts = zeros(k,1);
R.TrialConflicts = zeros(k,1);
parts = cell(k,1);
for i = 1:k
    parts{i} = zeros(0,1);
    if ~R.Valid(i)
        R.Status(i) = "invalid";
        continue
    end
    lo = win(i,1); hi = win(i,2);
    other = win(:,1)<hi & win(:,2)>lo;
    other(i) = false;
    for key = ["SubjectID","TrialID"]
        if ~isempty(R.(key)), other = other & R.(key)==R.(key)(i); end
    end
    % An empty workflow source cannot transfer observations across trials.
    if ~(alignmentPass && n==0) && isempty(ids.TrialID) && ~isempty(R.TrialID)
        ambiguous = win(:,1)<hi & win(:,2)>lo & R.TrialID~=R.TrialID(i);
        if ~isempty(R.SubjectID), ambiguous = ambiguous & R.SubjectID==R.SubjectID(i); end
        assert(~any(ambiguous),'VizSeek:Identity','Overlapping trial IDs need row-level trial keys.');
    end
    R.Overlapping(i) = any(other);
    x = times(:,1); y = times(:,end);
    if ~interval
        hit = x>=lo & x<hi;
    else
        switch policy
            case {'clip','overlap'}, hit = x<hi & y>lo;
            case 'contained', hit = x>=lo & y<=hi;
            case 'onsetWithin', hit = x>=lo & x<hi;
            case 'offsetWithin', hit = y>lo & y<=hi;
        end
    end
    hit = good & hit;
    for key = ["SubjectID","TrialID"]
        if isempty(ids.(key)), continue; end
        same = ids.(key)==R.(key)(i);
        if key=="SubjectID"
            R.SubjectConflicts(i) = nnz(hit & ~same);
        else
            R.TrialConflicts(i) = nnz(hit & ~same);
        end
        hit = hit & same;
    end
    parts{i} = find(hit);
    R.Selected(i) = nnz(hit);
    if missingSource
        R.Status(i) = "missingSource";
    elseif ~known(i)
        R.Status(i) = "unknownCoverage";
    elseif R.CoveredSeconds(i)==0
        R.Status(i) = "outsideCoverage";
    elseif ~any(hit)
        R.Status(i) = "empty";
    else
        R.Status(i) = "selected";
    end
end
R.Empty = R.Valid & R.Selected==0;
rows = reshape(vertcat(parts{:}),[],1);
id = repelem(R.WindowID,R.Selected);
id = id(:);
out = T(rows,:);
assert(~ismember('WindowID',T.Properties.VariableNames),'VizSeek:Columns','WindowID already exists.');
out.WindowID = id;
original = times(rows,:);
actual = original;
if interval && strcmp(policy,'clip')
    actual(:,1) = max(original(:,1),win(id,1));
    actual(:,2) = min(original(:,2),win(id,2));
    for j=1:2, out.(fields{j}) = actual(:,j); end
end
if flag(p,'RelativeTime')
    names = {'RelativeTimeSec'};
    if interval, names = {'RelativeOnsetSec','RelativeOffsetSec'}; end
    assert(~any(ismember(names,T.Properties.VariableNames)),'VizSeek:Columns','Relative columns exist.');
    for j=1:numel(names), out.(names{j}) = actual(:,j)-origin(id); end
end
ref.RowIDs = ref.RowIDs(rows,:);
for key = string(fieldnames(ref.Context))'
    ref.Context.(key) = ref.Context.(key)(rows,:);
end
for f = ref.RowFields
    m.(f{1}) = reshape(m.(f{1})(rows),[],1);
end
ref.Context.WindowID = id;
R.CoverageConflict = known & R.CoveredSeconds==0 & R.Selected>0;
S.Registry = R;
S.WindowID = id;
S.OriginalTimes = original;
S.Clipped = any(original~=actual,2);
S.SourceRows = ref.RowIDs;
S.Origin = origin;
ref.Slice = S;
ref.SliceIndex = (1:numel(rows))';
d.RequestedWindows = k;
d.ValidWindows = nnz(R.Valid);
d.InvalidWindows = k-d.ValidWindows;
d.EmptyWindows = nnz(R.Empty);
d.ClippedEvents = nnz(S.Clipped);
d.ReusedSourceRows = nnz(accumarray(rows,1,[n 1])>1);
d.OverlappingWindows = nnz(R.Overlapping);
d.SubjectConflicts = sum(R.SubjectConflicts);
d.TrialConflicts = sum(R.TrialConflicts);
d.Registry = R;
end

function fields = timeNames(kind,p)
if strcmp(kind,'table')
    assert(isfield(p,'Units') && strcmp(vizseekwb.DataAdapter.name(p.Units),'s') && ...
        isfield(p,'TimeFields'),'VizSeek:Time','Declare TimeFields and Units=s.');
    f = p.TimeFields;
    if ischar(f), f = string(f); end
    assert(isstring(f) && isvector(f) && ismember(numel(f),[1 2]) && ~any(ismissing(f)) && ...
        numel(unique(f))==numel(f),'VizSeek:Time','Use one timestamp or two interval fields.');
    fields = cellstr(f);
    assert(~any(ismember(fields,{'SubjectID','TrialID'})),'VizSeek:Time','Keys cannot be time fields.');
else
    assert(~isfield(p,'TimeFields') && ~isfield(p,'Units'),'VizSeek:Time','Fixed behavioral time fields.');
    fields = {'TimeSec'};
    if ismember(kind,{'event','cevent'}), fields = {'OnsetSec','OffsetSec'}; end
end
end

function v = timeValues(T,names)
v = zeros(height(T),numel(names));
for j=1:numel(names)
    k = names{j};
    assert(ismember(k,T.Properties.VariableNames) && isnumeric(T.(k)), ...
        'VizSeek:Time','Missing or nonnumeric time column.');
    units = T.Properties.VariableUnits;
    if ~isempty(units) && ~isempty(units{strcmp(T.Properties.VariableNames,k)})
        assert(ismember(lower(units{strcmp(T.Properties.VariableNames,k)}), ...
            {'s','sec','second','seconds'}),'VizSeek:Time','Conflicting table time units.');
    end
    v(:,j) = vectorValue(T.(k));
end
end

function x = flag(s,key)
x = false;
if isfield(s,key), x = s.(key); end
assert(islogical(x) && isscalar(x),'VizSeek:Parameters','Expected logical scalar.');
end

function b = boundsMatrix(b,n)
assert(isnumeric(b) && isreal(b) && ismatrix(b) && size(b,2)==2, ...
    'VizSeek:Bounds','Expected numeric N-by-2 bounds.');
b = double(b);
if nargin>1
    assert(size(b,1)==n,'VizSeek:Bounds','Supply one pair per window.');
end
end

function ok = validBounds(b)
ok = all(isfinite(b),2) & b(:,1)<b(:,2);
end

function x = idVector(x,n)
assert((isnumeric(x) || isstring(x)) && (isvector(x) || isempty(x)) && ...
    (isscalar(x) || numel(x)==n),'VizSeek:Identity','Invalid identity shape.');
x = vectorValue(x(:));
assert(~any(ismissing(x)) && (isstring(x) || all(isfinite(x))), ...
    'VizSeek:Identity','Missing or invalid identity.');
if isscalar(x), x = repmat(x,n,1); end
end

function x = identity(T,m,ref,key)
x = [];
if isfield(m,key) && ~isempty(m.(key)), x = idVector(m.(key),height(T)); end
if isfield(ref,'Context') && isfield(ref.Context,key)
    v = idVector(ref.Context.(key),height(T));
    assert(isempty(x) || isequal(x,v),'VizSeek:Identity','Metadata and source identity disagree.');
    x = v;
end
if ismember(key,T.Properties.VariableNames)
    v = idVector(T.(key),height(T));
    assert(isempty(x) || isequal(x,v),'VizSeek:Identity','Table and metadata disagree.');
    x = v;
end
end

function [R,b,origin] = windows(p,mode,anchor,m)
R = struct('AnchorID',[],'AnchorName','','AnchorSourceID',[],'AnchorRows',[], ...
    'TrialRows',[],'AnchorTimes',[]);
origin = [];
if isempty(anchor)
    if strcmp(mode,'trial') && ~isfield(p,'Bounds')
        assert(isfield(m,'TrialTimesSec'),'VizSeek:Bounds','Missing TrialTimesSec.');
        b = boundsMatrix(m.TrialTimesSec);
        if isfield(m,'ValidTrialRows')
            assert(numel(m.ValidTrialRows)==size(b,1),'VizSeek:Bounds','Trial metadata mismatch.');
            R.TrialRows = m.ValidTrialRows(:);
        end
    else
        assert(isfield(p,'Bounds'),'VizSeek:Bounds','Supply Bounds.');
        b = boundsMatrix(p.Bounds);
    end
    return
end
v = anchor.Variable;
assert(~flag(v.Metadata,'SourceMissing'),'VizSeek:Source','Anchor source is missing.');
R.AnchorID = anchor.ID;
R.AnchorName = anchor.Name;
if anchor.Original
    ar = struct('SourceType',v.Type,'SourceID',anchor.ID,'RowIDs',(1:height(v.Data))');
else
    assert(isfield(v.Metadata,'Workbench'),'VizSeek:Lineage','Missing anchor provenance.');
    ar = v.Metadata.Workbench;
end
assert(ismember(ar.SourceType,{'event','cevent'}) && ~iscell(ar.RowIDs) && ...
    ~isfield(ar,'Slice'),'VizSeek:Time','Expected unsliced event anchors.');
R.AnchorRef = ar;
R.AnchorSourceID = ar.SourceID;
R.AnchorRows = ar.RowIDs;
b = timeValues(v.Data,{'OnsetSec','OffsetSec'});
R.AnchorTimes = b;
if strcmp(mode,'event'), return; end
assert(isfield(p,'Reference') && isfield(p,'Offsets'),'VizSeek:Parameters','Supply Reference and Offsets.');
base = vizseekwb.DataAdapter.name(p.Reference);
delta = boundsMatrix(p.Offsets,1);
switch base
    case 'onset', origin = b(:,1);
    case 'offset', origin = b(:,2);
    case 'interval'
        if flag(p,'RelativeTime')
            assert(isfield(p,'Origin'),'VizSeek:Origin','Supply interval Origin.');
            switch vizseekwb.DataAdapter.name(p.Origin)
                case 'onset', origin = b(:,1);
                case 'offset', origin = b(:,2);
                otherwise, error('VizSeek:Origin','Expected onset or offset.');
            end
        end
    otherwise, error('VizSeek:Parameters','Invalid Reference.');
end
assert(~isfield(p,'Origin') || (strcmp(base,'interval') && flag(p,'RelativeTime')), ...
    'VizSeek:Origin','Unexpected Origin.');
if ~strcmp(base,'interval'), b = [origin origin]; end
b = b+delta;
end




