function [T,ordered,seq,pos,time,fields,d,keys] = sequenceOrder(T,m,ref,p)
% Sort indices only. Required identities cannot be replaced by Group keys.
n = height(T);
scope = false;
if isfield(p,'SingleScope')
    scope = p.SingleScope;
    assert(islogical(scope) && isscalar(scope),'VizSeek:Identity','SingleScope must be logical.');
end
keys = {};
for key = ["SubjectID","TrialID","WindowID"]
    id = [];
    if isfield(ref.Context,key), id = ref.Context.(key); end
    if isfield(m,key) && ~isempty(m.(key))
        v = m.(key);
        if isscalar(v), v = repmat(v,n,1); end
        assert(numel(v)==n,'VizSeek:Identity','Invalid identity length.');
        id = reconcile(id,v(:));
    end
    if isfield(ref,'Slice')
        win = ref.Slice.WindowID(ref.SliceIndex,:);
        if key=="WindowID"
            id = reconcile(id,win);
        elseif ~isempty(ref.Slice.Registry.(key))
            id = reconcile(id,ref.Slice.Registry.(key)(win,:));
        end
    end
    if ismember(key,T.Properties.VariableNames)
        reconcile(id,T.(key));
    elseif ~isempty(id)
        T.(key) = id;
    end
    if ismember(key,T.Properties.VariableNames)
        v = T.(key);
        assert(~any(ismissing(v),'all') && (~isnumeric(v) || all(isfinite(v),'all')), ...
            'VizSeek:Identity','Missing or invalid identity.');
        keys{end+1} = char(key); %#ok<AGROW>
    elseif n>0 && key~="WindowID"
        byTrial = key=="TrialID" && isfield(ref,'Slice') && ...
            ~isempty(ref.Slice.Registry.TrialRows);
        assert(byTrial || (scope && ~(key=="TrialID" && isfield(m,'TrialTimesSec') && ...
            size(m.TrialTimesSec,1)>1)),'VizSeek:Identity','Missing %s. Confirm SingleScope if justified.',key);
    end
end
if isfield(p,'Partition')
    extra = names(p.Partition);
    keys = unique([keys extra],'stable');
end
eligible = true(n,1);
if isfield(ref,'Group')
    eligible = ref.Group.ID>0;
    keys = unique([keys ref.Group.Keys],'stable');
end
if isempty(keys)
    code = ones(n,1);
else
    groups = partitionRows(T,struct('Keys',{keys},'Missing','include'));
    code = groups.ID;
end
use = find(eligible);
[~,~,number] = unique(code(use),'stable');
seq = zeros(n,1);
seq(use) = number;
d.SequenceSizes = zeros(0,1);
if ~isempty(use), d.SequenceSizes = accumarray(number,1); end
d.SequenceCount = numel(d.SequenceSizes);
d.Singletons = nnz(d.SequenceSizes==1);
d.ExcludedRecords = nnz(~eligible);
d.IdentityConflicts = 0;
fields = {};
switch ref.SourceType
    case {'event','cevent'}, fields = {'OnsetSec','OffsetSec'};
    case {'cont','cstream'}, fields = {'TimeSec'};
end
if strcmp(ref.SourceType,'table')
    if isfield(p,'TimeFields') || isfield(p,'Units')
        assert(isfield(p,'TimeFields') && isfield(p,'Units') && ...
            strcmp(vizseekwb.DataAdapter.name(p.Units),'s'),'VizSeek:Time','Declare TimeFields and Units=s.');
        fields = names(p.TimeFields);
        assert(numel(fields)<=2,'VizSeek:Time','Declare a point or an interval.');
    end
else
    assert(~isfield(p,'TimeFields') && ~isfield(p,'Units'),'VizSeek:Time','Fixed behavioral fields.');
end
time = nan(n,numel(fields));
for j=1:numel(fields)
    k = fields{j};
    if ~ismember(k,T.Properties.VariableNames) && ~strcmp(ref.SourceType,'table'), continue; end
    assert(ismember(k,T.Properties.VariableNames) && isnumeric(T.(k)),'VizSeek:Time','Invalid time field.');
    units = T.Properties.VariableUnits;
    if ~isempty(units)
        u = units{strcmp(T.Properties.VariableNames,k)};
        assert(isempty(u) || ismember(lower(u),{'s','sec','second','seconds'}), ...
            'VizSeek:Time','Conflicting time units.');
    end
    time(:,j) = vectorValue(T.(k));
end
time(~isfinite(time)) = NaN;
available = ismember(fields,T.Properties.VariableNames);
d.UnavailableTimeFields = fields(~available);
d.MissingTimestamps = nnz(isnan(time(:,available)));
order = vizseekwb.DataAdapter.name(p.Order);
switch order
    case 'input', cols = {};
    case {'onset','offset','timestamp'}
        assert(numel(fields)==1+~strcmp(order,'timestamp'),'VizSeek:Time','Incompatible order.');
        cols = fields(1+strcmp(order,'offset'));
    case 'columns'
        assert(isfield(p,'OrderBy'),'VizSeek:Parameters','Supply OrderBy.');
        cols = names(p.OrderBy);
    otherwise, error('VizSeek:Order','Unknown ordering.');
end
assert(~isfield(p,'OrderBy') || strcmp(order,'columns'),'VizSeek:Order','Unexpected OrderBy.');
ranks = zeros(n,numel(cols));

for j=1:numel(cols)
    k = cols{j};
    assert(ismember(k,T.Properties.VariableNames),'VizSeek:Columns','Missing ordering field.');
    x = T.(k);
    if ismember(k,fields), x = time(:,strcmp(fields,k)); end
    assert(ismatrix(x) && size(x,2)==1 && (isstring(x) || iscategorical(x) || ...
        islogical(x) || (isnumeric(x) && isreal(x))),'VizSeek:Type','Invalid ordering column.');
    ok = ~ismissing(x);
    [~,~,rank] = unique(x(ok));
    ranks(ok,j) = rank;
    ranks(~ok,j) = Inf;
end
d.MissingOrderRows = nnz(eligible & any(isinf(ranks),2));
[~,permutation] = sortrows([number ranks(use,:) use]);
ordered = use(permutation,:);
pos = nan(n,1);
starts = cumsum(d.SequenceSizes)-d.SequenceSizes;
pos(ordered) = (1:numel(use))'-starts(seq(ordered),:);
d.DuplicateOrdering = 0;
if ~isempty(cols)
    a = [seq(ordered) ranks(ordered,:)];
    d.DuplicateOrdering = size(a,1)-size(unique(a,'rows'),1);
end
d.DuplicateTimestamps = zeros(1,numel(fields));
for j=1:numel(fields)
    ok = eligible & isfinite(time(:,j));
    d.DuplicateTimestamps(j) = nnz(ok)-size(unique([seq(ok) time(ok,j)],'rows'),1);
end
d.AmbiguousOrder = d.DuplicateOrdering>0 || d.MissingOrderRows>0;
end

function x = reconcile(x,y)
if isempty(x), x = y; return; end
if isnumeric(x) && isnumeric(y)
    assert(isequal(vectorValue(x),vectorValue(y)),'VizSeek:Identity','Conflicting numeric identities.');
else
    assert(isequal(x,y),'VizSeek:Identity','Conflicting identities.');
end
end

function c = names(x)
if ischar(x), x = string(x); end
assert(isstring(x) && isvector(x) && ~isempty(x) && ~any(ismissing(x)) && ...
    numel(unique(x))==numel(x),'VizSeek:Columns','Use unique string names.');
c = cellstr(x(:))';
end


