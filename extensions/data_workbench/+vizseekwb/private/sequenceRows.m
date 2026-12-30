function [out,ref,m,d] = sequenceRows(T,ref,m,p,mode,parent)
% A relationship snapshot maps result rows to both parent roles.
assert(~isfield(ref,'Sequence') && ~iscell(ref.RowIDs),'VizSeek:Lineage', ...
    'Use unsummarized input without existing Sequence links.');
allowed = {'Order','OrderBy','Partition','SingleScope','TimeFields','Units'};
switch mode
    case {'previous','next'}
        allowed = [allowed {'Offset','Columns','Names'}];
    case 'pair'
        allowed = [allowed {'Columns','Names'}];
    case 'gap'
        allowed = [allowed {'Difference','Name'}];
    case 'transition'
        allowed = [allowed {'Category','Missing','ExcludeSelf'}];
    case 'run'
        allowed = [allowed {'Category','Missing','MaxGap'}];
    otherwise, error('VizSeek:Mode','Unknown Sequence mode.');
end
assert(all(ismember(fieldnames(p),allowed)) && isfield(p,'Order'),'VizSeek:Parameters','Invalid fields or missing Order.');
[T,ord,seq,pos,time,fields,d,keys] = sequenceOrder(T,m,ref,p);
n = height(T);
d.InputRows = n;
step = 1;
if isfield(p,'Offset')
    validateattributes(p.Offset,{'numeric'},{'scalar','real','finite','integer','positive'});
    step = double(p.Offset);
end
a = ord(1:max(0,numel(ord)-step),:);
b = ord(step+1:end,:);
same = seq(a)==seq(b);
a = a(same,:);
b = b(same,:);
d.MissingPrevious = n-numel(a);
d.MissingNext = n-numel(b);
d.MissingCategories = 0;
d.ExcludedPairs = 0;
d.OverlappingEvents = 0;
d.NegativeGaps = 0;
d.ZeroGaps = 0;
if size(time,2)==2
    d.OverlappingEvents = nnz(all(isfinite([time(a,:) time(b,:)]),2) & ...
        max(time(a,1),time(b,1))<min(time(a,2),time(b,2)));
end
current = (1:n)';
related = nan(n,1);
related(a) = b;
if ismember(mode,{'pair','transition','gap'})
    current = a;
    related = b;
elseif strcmp(mode,'previous')
    related(:) = NaN;
    related(b) = a;
end
if ismember(mode,{'transition','run'})
    assert(all(isfield(p,{'Category','Missing'})),'VizSeek:Parameters','Supply Category and Missing.');
    category = column(T,p.Category);
    missingCat = ismissing(category);
    d.MissingCategories = nnz(missingCat);
    policy = vizseekwb.DataAdapter.name(p.Missing);
    assert(ismember(policy,{'include','break','error'}),'VizSeek:Policy','Unknown missing policy.');
    assert(~strcmp(policy,'error') || ~any(missingCat),'VizSeek:Category','Missing category.');
    equal = category(a)==category(b) | (missingCat(a) & missingCat(b));
    unknown = missingCat(a) | missingCat(b);
    if strcmp(mode,'transition')
        keep = true(size(a));
        if strcmp(policy,'break'), keep(unknown) = false; end
        if isfield(p,'ExcludeSelf')
            assert(islogical(p.ExcludeSelf) && isscalar(p.ExcludeSelf),'VizSeek:Parameters','Expected logical ExcludeSelf.');
            if p.ExcludeSelf, keep(equal) = false; end
        end
        current = a(keep,:);
        related = b(keep,:);
        d.ExcludedPairs = nnz(~keep);
    end
end
out = T(current,:);
out = append(out,'SequenceID',seq(current,:));
out = append(out,'SequencePosition',pos(current,:));
S = struct('ParentID',parent,'Mode',mode,'Parameters',p,'Keys',{keys}, ...
    'InputSourceRows',ref.RowIDs,'Partition',seq,'Position',pos, ...
    'Current',current,'Related',related);
if isfield(ref,'SliceIndex')
    S.InputSliceIndex = ref.SliceIndex;
    ref.SliceIndex = ref.SliceIndex(current,:);
end
switch mode
    case {'previous','next','pair'}
        assert(all(isfield(p,{'Columns','Names'})),'VizSeek:Parameters','Supply Columns and Names.');
        cols = list(p.Columns); names = list(p.Names);
        assert(numel(cols)==numel(names),'VizSeek:Columns','Expected one name per referenced field.');
        for j=1:numel(cols)
            x = column(T,cols(j));
            if ismember(mode,{'previous','next'})
                if isnumeric(x) || islogical(x), x = vectorValue(x); end
                y = x;
                ok = ~isnan(related);
                y(ok) = x(related(ok));
                y(~ok) = missing;
            else
                y = x(related,:);
            end
            out = append(out,names(j),y);
        end
    case 'transition'
        out = append(out,'From',category(current,:));
        out = append(out,'To',category(related,:));
    case 'gap'
        assert(all(isfield(p,{'Difference','Name'})),'VizSeek:Parameters','Supply Difference and Name.');
        f = list(p.Difference);
        assert(numel(f)==2 && all(ismember(f,string(fields))) && ...
            all(ismember(f,T.Properties.VariableNames)),'VizSeek:Time','Expected [currentField nextField] in seconds.');
        delta = time(b,strcmp(fields,f(2)))-time(a,strcmp(fields,f(1)));
        d = reportGap(d,delta);
        out = append(out,p.Name,delta);
    case 'run'
        cont = false(n,1);
        if strcmp(policy,'break'), equal(unknown) = false; end
        if isfield(p,'MaxGap')
            validateattributes(p.MaxGap,{'numeric'},{'scalar','real','finite','nonnegative'});
            assert(~isempty(fields) && all(ismember(fields,T.Properties.VariableNames)), ...
                'VizSeek:Time','MaxGap requires declared temporal fields.');
            delta = time(b,1)-time(a,end);
            d = reportGap(d,delta);
            equal = equal & delta<=double(p.MaxGap);
        end
        cont(b) = equal;
        first = find(~cont(ord));
        last = [first(2:end)-1;numel(ord)];
        if isempty(first), last = zeros(0,1); end
        len = last-first+1;
        info = nan(n,5);
        info(ord,1) = cumsum(~cont(ord));
        info(ord,2) = (1:numel(ord))'-first(info(ord,1),:)+1;
        info(ord,3) = len(info(ord,1),:);
        info(ord,4) = ord(first(info(ord,1)),:);
        info(ord,5) = ord(last(info(ord,1)),:);
        S.First = info(:,4);
        S.Last = info(:,5);
        d.RunCount = numel(first);
        out = append(out,'RunID',info(:,1));
        out = append(out,'RunPosition',info(:,2));
        out = append(out,'RunLength',info(:,3));
end
ref.RowIDs = ref.RowIDs(current,:);
for key = string(fieldnames(ref.Context))'
    ref.Context.(key) = ref.Context.(key)(current,:);
end
for key = ref.RowFields
    m.(key{1}) = reshape(m.(key{1})(current),[],1);
end
ref.Sequence = S;
ref.SequenceIndex = (1:height(out))';
end

function x = column(T,k)
k = vizseekwb.DataAdapter.name(k);
assert(ismember(k,T.Properties.VariableNames),'VizSeek:Columns','Missing column %s.',k);
x = T.(k);
assert(ismatrix(x) && size(x,2)==1 && (islogical(x) || isstring(x) || ...
    iscategorical(x) || (isnumeric(x) && isreal(x))),'VizSeek:Type','Unsupported column.');
end

function names = list(x)
if ischar(x), x = string(x); end
assert(isstring(x) && isvector(x) && ~isempty(x) && ~any(ismissing(x)), ...
    'VizSeek:Columns','Expected column names.');
names = x;
end

function T = append(T,k,x)
k = vizseekwb.DataAdapter.name(k);
assert(isvarname(k) && ~ismember(k,T.Properties.VariableNames),'VizSeek:Columns','Invalid or occupied output %s.',k);
T.(k) = x;
end

function d = reportGap(d,x)
d.NegativeGaps = nnz(x<0);
d.ZeroGaps = nnz(x==0);
d.MissingGaps = nnz(isnan(x));
end

