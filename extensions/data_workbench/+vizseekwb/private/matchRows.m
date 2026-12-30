function [v,d] = matchRows(left,right,r)
p = parameters(r.Mode,r.Parameters);
[A,L] = side(left,isfield(p,'Time'));
[B,R] = side(right,isfield(p,'Time'));
windowKey = isfield(p,'Keys') && isstring(p.Keys) && size(p.Keys,2)==2 && any(all(p.Keys=="WindowID",2));
if (windowKey || isfield(p,'Time')) && ismember('WindowID',A.Properties.VariableNames) && ...
        isfield(L,'Registry') && isfield(R,'Registry')
    assert(isequaln(L.Registry,R.Registry),'VizSeek:Identity','Different Slice registries.');
end
% Hidden SubjectID restricts pairing without changing the visible projection.
guardA = A; guardB = B;
if ~isfield(p,'Time')
    if isfield(L,'SubjectID'), guardA = addID(A,'SubjectID',L.SubjectID); end
    if isfield(R,'SubjectID'), guardB = addID(B,'SubjectID',R.SubjectID); end
end
[i,j,d] = matchCandidates(guardA,guardB,p);
[ok,info,d] = matchConditions(A,B,i,j,p,d);
i = i(ok,:); j = j(ok,:); info = info(ok,:);
[chosen,d] = matchSelect(B,i,j,info,p,d);
i = i(chosen,:); j = j(chosen,:); info = info(chosen,:);
if ismember('OverlapSeconds',info.Properties.VariableNames), d.OverlapSeconds = info.OverlapSeconds; end
d = anchorStatus(A,B,L,R,p,d);
[T,M] = construct(A,B,i,j,info,p,d);
d.OutputRows = height(T);
d.Expansion = height(T)/max(1,height(A));
M.Left = L; M.Right = R;
M.Mode = r.Mode;
M.Parameters = p;
% Legacy fields describe the left role. MatchIndex resolves both sides.
ref.SourceID = L.SourceID; ref.SourceName = L.SourceName; ref.SourceType = 'table';
ref.RowFields = {}; ref.Context = struct();
ref.Match = M;
ref.MatchIndex = (1:height(T))';
ref.RowIDs = repmat({zeros(0,1)},height(T),1);
present = ~isnan(M.LeftRows);
ids = L.SourceRows(M.LeftRows(present),:);
if ~iscell(ids), ids = num2cell(ids); end
ref.RowIDs(present) = ids;
v = vizseekwb.DataAdapter('table',T,struct('Workbench',ref));
end

function p = parameters(mode,p)
required = {'Join','Reuse'};
optional = {'Limit','Selection','Cardinality','Violation','Prefixes','SingleScope','Keys', ...
    'Category','Time','Coverage','MissingKey','LeftNames','RightNames'};
assert(all(isfield(p,required)) && ismember(mode,{'key','category','temporal'}),'VizSeek:Parameters','Expected family, Join and Reuse.');
switch mode
    case 'key', field = 'Keys';
    case 'category', field = 'Category';
    case 'temporal', field = 'Time';
end
assert(isfield(p,field),'VizSeek:Parameters','Missing family condition.');
p = choice(p,'Join','',{'inner','left','right','full','semi','anti'});
p = choice(p,'Reuse','',{'allow','exclusive'});
p = choice(p,'Selection','all',{'all','first','last','nearest','maxOverlap','topK'});
p = choice(p,'Cardinality','manyToMany',{'oneToOne','oneToMany','manyToOne','manyToMany'});
p = choice(p,'Violation','error',{'error','report'});
p = choice(p,'MissingKey','exclude',{'exclude','equal','error'});
if strcmp(p.Reuse,'exclusive')
    required{end+1} = 'Assignment';
    assert(isfield(p,'Assignment') && strcmp(vizseekwb.DataAdapter.name(p.Assignment),'leftInput'), ...
        'VizSeek:Parameters','Declare Assignment=leftInput.');
end
if ismember(p.Selection,{'first','last','topK'}), required{end+1} = 'OrderBy'; end
if strcmp(p.Selection,'topK'), required{end+1} = 'K'; end
assert(all(isfield(p,required)) && all(ismember(fieldnames(p),[required optional])), ...
    'VizSeek:Parameters','Unexpected or missing parameter.');
if ~isfield(p,'Limit'), p.Limit = 100000; end
validateattributes(p.Limit,{'numeric'},{'scalar','positive','integer','finite'});
if ~isfield(p,'SingleScope'), p.SingleScope = false; end
assert(islogical(p.SingleScope) && isscalar(p.SingleScope),'VizSeek:Identity','Expected logical scope.');
if ~isfield(p,'Prefixes'), p.Prefixes = ["L_","R_"]; end
assert(isstring(p.Prefixes) && numel(p.Prefixes)==2 && ~any(ismissing(p.Prefixes)), ...
    'VizSeek:Columns','Expected two prefixes.');
end

function p = choice(p,k,default,allowed)
if ~isfield(p,k), p.(k) = default; end
p.(k) = vizseekwb.DataAdapter.name(p.(k));
assert(ismember(p.(k),allowed),'VizSeek:Parameters','Invalid %s.',k);
end

function [T,s] = side(e,temporal)
T = e.Variable.Data;
m = e.Variable.Metadata;
n = height(T);
s = struct('InputID',e.ID,'InputName',e.Name,'SourceID',e.ID,'SourceName',e.Name, ...
    'SourceRows',(1:n)','SourceMissing',false);
ref = struct('Context',struct());
if ~e.Original
    assert(isfield(m,'Workbench'),'VizSeek:Lineage','Missing parent row mapping.');
    ref = m.Workbench;
    s.SourceID = ref.SourceID; s.SourceName = ref.SourceName; s.SourceRows = ref.RowIDs;
    assert(isequal(size(ref.RowIDs),[n 1]),'VizSeek:Lineage','Invalid parent mapping.');
    for k = ["SliceIndex","SequenceIndex","MatchIndex","Registry"]
        if isfield(ref,k), s.(k) = ref.(k); end
    end
    if isfield(ref,'Slice'), s.Registry = ref.Slice.Registry; end
    if temporal
        assert(~isfield(ref,'Match') && ~isfield(ref,'Members'), ...
            'VizSeek:Identity','Temporal Match requires unaggregated, single-source rows.');
    end
end
if isfield(m,'SourceMissing')
    assert(islogical(m.SourceMissing) && isscalar(m.SourceMissing) && (~m.SourceMissing || n==0), ...
        'VizSeek:Source','Missing source requires empty table.');
    s.SourceMissing = m.SourceMissing;
end
for key = ["SubjectID","TrialID","WindowID"]
    if temporal
        if isfield(ref.Context,key), T = addID(T,key,ref.Context.(key)); end
        if isfield(m,key) && ~isempty(m.(key)), T = addID(T,key,m.(key)); end
        if isfield(ref,'Slice') && ~iscell(ref.SliceIndex)
            win = ref.Slice.WindowID(ref.SliceIndex,:);
            T = addID(T,'WindowID',win);
            if ~isempty(s.Registry.(key)), T = addID(T,key,s.Registry.(key)(win,:)); end
        end
        if key=="TrialID" && isfield(m,'TrialTimesSec') && size(m.TrialTimesSec,1)>1
            assert(ismember(key,T.Properties.VariableNames) || isfield(ref,'Slice'), ...
                'VizSeek:Identity','Known multiple trials need identity.');
        end
    end
    if ~temporal && key=="SubjectID"
        check = T;
        if isfield(ref.Context,key), check = addID(check,key,ref.Context.(key)); end
        if isfield(m,key) && ~isempty(m.(key)), check = addID(check,key,m.(key)); end
        if ismember(key,check.Properties.VariableNames), s.(key) = check.(key); end
    elseif ismember(key,T.Properties.VariableNames)
        s.(key) = T.(key);
    end
end
end

function T = addID(T,key,x)
if isscalar(x), x = repmat(x,height(T),1); end
assert(numel(x)==height(T),'VizSeek:Identity','Identity length mismatch.');
if ismember(key,T.Properties.VariableNames)
    assert(isequaln(T.(key),x(:)),'VizSeek:Identity','Conflicting %s.',key);
else
    T.(key) = x(:);
end
end

function d = anchorStatus(A,B,L,R,p,d)
n = height(A);
status = repmat("noCandidate",n,1);
if isfield(p,'Time')
    status(:) = "unknownCoverage";
end
if isfield(p,'Coverage')
    c = p.Coverage;
    assert(islogical(c) && (isscalar(c) || numel(c)==n),'VizSeek:Coverage','Supply verified full coverage per anchor.');
    if isscalar(c), c = repmat(c,n,1); end
    status(:) = "unknownCoverage";
    status(c(:)) = "observedEmpty";
    if isfield(d,'InvalidRight') && any(d.InvalidRight)
        status(c(:)) = "unknownCoverage";
    end
end
if isfield(L,'Registry') && ismember('WindowID',A.Properties.VariableNames) && ~isfield(p,'Time')
    q = L.Registry; idx = A.WindowID;
    status(:) = "unknownCoverage";
    status(q.CoverageKnown(idx) & q.CoveredSeconds(idx)==q.EffectiveDuration(idx) & q.Selected(idx)==0) = "observedEmpty";
    status(q.MissingSource(idx)) = "missingSource";
    d.InvalidAnchor = d.InvalidAnchor | ~q.Valid(idx);
end
status(d.QualifyingPerAnchor>0) = "rejected";
status(d.SelectedPerAnchor>0) = "matched";
if R.SourceMissing, status(:) = "missingSource"; end
status(d.InvalidAnchor) = "invalidAnchor";
d.AnchorStatus = status;
d.EmptyRight = height(B)==0;
end

function [T,M] = construct(A,B,i,j,info,p,d)
% Take rows by role, padding absent sides with typed missing values.
semi = ismember(p.Join,{'semi','anti'});
if semi
    rows = find((d.SelectedPerAnchor>0)==strcmp(p.Join,'semi'));
    M.RightSets = cell(numel(rows),1);
    edge = [0;cumsum(d.SelectedPerAnchor)];
    for k=1:numel(rows)
        M.RightSets{k} = j(edge(rows(k))+1:edge(rows(k)+1),:);
    end
    i = rows; j = nan(size(rows));
else
    extraL = zeros(0,1); extraR = zeros(0,1);
    if ismember(p.Join,{'left','full'}), extraL = find(d.SelectedPerAnchor==0); end
    if ismember(p.Join,{'right','full'}), extraR = d.UnmatchedRight; end
    i = [i;extraL;nan(size(extraR))];
    j = [j;nan(size(extraL));extraR];
    if strcmp(p.Join,'right'), [~,ord] = sort(j); else, [~,ord] = sort(i); end
    i = i(ord,:); j = j(ord,:);
end
assert(numel(i)<=p.Limit,'VizSeek:Limit','Output row limit exceeded.');
M.LeftRows = i; M.RightRows = j;
status = repmat("unmatchedRight",numel(i),1);
present = ~isnan(i);
status(present) = d.AnchorStatus(i(present));
T = table(status,'VariableNames',{'MatchStatus'});
T = addFields(T,A,i,outputNames(A,p,'LeftNames',1));
if ~semi
    T = addFields(T,B,j,outputNames(B,p,'RightNames',2));
    idx = double(ord);
    idx(idx>height(info)) = NaN;
    T = addFields(T,info,idx,string(info.Properties.VariableNames));
end
end

function names = outputNames(source,p,field,side)
names = p.Prefixes(side)+string(source.Properties.VariableNames);
if isfield(p,field)
    names = p.(field);
    assert(isstring(names) && numel(names)==width(source) && ~any(ismissing(names),'all'), ...
        'VizSeek:Columns','Provide a name for every output column of the side.');
end
end

function T = addFields(T,source,rows,names)
for k=1:width(source)
    name = char(names(k));
    assert(isvarname(name) && ~ismember(name,T.Properties.VariableNames),'VizSeek:Columns','Invalid or duplicate output %s.',name);
    x = source.(k);
    assert(ismatrix(x) && (isnumeric(x) || islogical(x) || iscategorical(x) || isstring(x)), ...
        'VizSeek:Type','Unsupported output column.');
    valid = ~isnan(rows);
    if all(valid)
        y = x(rows,:);
    else
        if isnumeric(x) || islogical(x)
            assert(~isinteger(x) || all(abs(double(x(:)))<flintmax),'VizSeek:Precision','Unsafe outer join integer conversion.');
            x = double(x);
            y = nan(numel(rows),size(x,2));
        elseif isstring(x)
            y = strings(numel(rows),size(x,2)); y(:) = missing;
        else
            y = categorical(nan(numel(rows),size(x,2)),1:numel(categories(x)),categories(x),'Ordinal',isordinal(x));
        end
        y(valid,:) = x(rows(valid),:);
    end
    T.(name) = y;
end
end



