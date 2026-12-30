function [out,next,d] = summarizeRows(T,p,ref,parentID,d)
fieldsRequired(p,{'Expressions'});
expr = p.Expressions;
assert(iscell(expr) && isvector(expr) && ~isempty(expr),'VizSeek:Parameters','Expected expression cell vector.');
n = height(T);
if isfield(ref,'Group')
    g = ref.Group;
    out = T(g.First,g.Keys);
    d.Group = rmfield(g,{'ID','First'});
    [~,order] = sort(g.ID);
    order = order(g.ExcludedRows+1:end);
else
    g.Count = 1;
    g.Sizes = n;
    order = (1:n)';
    out = table('Size',[1 0],'VariableTypes',{});
    d.Group = struct('Count',1,'Sizes',n,'MissingRows',0,'ExcludedRows',0);
end
edges = [0;cumsum(g.Sizes)];
next = struct('SourceID',ref.SourceID,'SourceName',ref.SourceName, ...
    'SourceType',ref.SourceType,'Context',struct(),'ParentID',parentID);
next.RowFields = {};
next.Members = cell(g.Count,1);
next.RowIDs = cell(g.Count,1);
if isfield(ref,'Match')
    next.Match = ref.Match;
    next.MatchIndex = cell(g.Count,1);
end
if isfield(ref,'Sequence')
    next.Sequence = ref.Sequence;
    next.SequenceIndex = cell(g.Count,1);
end
if isfield(ref,'Slice')
    next.Slice = ref.Slice;
    next.SliceIndex = cell(g.Count,1);
end
for i = 1:g.Count
    rows = order(edges(i)+1:edges(i+1),:);
    next.Members{i} = struct('ParentRows',rows,'Contributes',struct());
    ids = ref.RowIDs(rows,:);
    if iscell(ids)
        next.Members{i}.SourceLengths = cellfun(@numel,ids);
        ids = vertcat(ids{:});
    end
    next.RowIDs{i} = ids(:);
    if isfield(ref,'Match')
        links = ref.MatchIndex(rows,:);
        if iscell(links), links = vertcat(links{:}); end
        next.MatchIndex{i} = links(:);
    end
    if isfield(ref,'Sequence')
        links = ref.SequenceIndex(rows,:);
        if iscell(links), links = vertcat(links{:}); end
        next.SequenceIndex{i} = links(:);
    end
    if isfield(ref,'Slice')
        index = ref.SliceIndex(rows,:);
        if iscell(index), index = vertcat(index{:}); end
        next.SliceIndex{i} = index(:);
    end
end
for j = 1:numel(expr)
    a = expr{j};
    assert(isstruct(a) && isscalar(a) && all(isfield(a,{'Name','Method'})), ...
        'VizSeek:Parameters','Missing expression name or method.');
    name = vizseekwb.DataAdapter.name(a.Name);
    assert(isvarname(name) && ~ismember(name,out.Properties.VariableNames), ...
        'VizSeek:Columns','Invalid or duplicate output column.');
    [method,x,w] = prepare(T,a);
    y = nan(g.Count,1);
    s = struct('Method',method,'Valid',zeros(g.Count,1),'Missing',zeros(g.Count,1), ...
        'InvalidWeights',zeros(g.Count,1),'MissingWeights',zeros(g.Count,1), ...
        'Denominator',y,'Numerator',y,'Contributors',zeros(g.Count,1));
    for i = 1:g.Count
        rows = next.Members{i}.ParentRows;
        z = x(rows,:);
        valid = ~ismissing(z);
        s.Valid(i) = nnz(valid);
        s.Missing(i) = nnz(~valid);
        use = valid;
        if strcmp(method,'weightedMean')
            weights = w(rows,:);
            invalid = weights<0 | isinf(weights);
            s.InvalidWeights(i) = nnz(invalid);
            s.MissingWeights(i) = nnz(isnan(weights));
            use = valid & weights>0 & isfinite(weights);
            den = sum(weights(use));
            s.Denominator(i) = den;
            if any(invalid)
                use(:) = false;
                s.Denominator(i) = NaN;
            elseif den>0 && isfinite(den)
                y(i) = sum(z(use).*(weights(use)/den));
            end
        elseif strcmp(method,'proportion')
            if strcmp(a.Denominator,'rows'), use(:) = true; end
            s.Numerator(i) = nnz(z==1);
            s.Denominator(i) = nnz(use);
            if any(use), y(i) = s.Numerator(i)/nnz(use); end
        elseif strcmp(method,'countMissing')
            use = ~valid;
            y(i) = nnz(use);
        elseif ismember(method,{'countRows','countValid'})
            y(i) = nnz(use);
        elseif strcmp(method,'countDistinct')
            y(i) = numel(unique(z(use)));
        elseif any(use)
            [y(i),s.Denominator(i)] = statistic(z(use),method,a);
        elseif ismember(method,{'mean','std','variance'})
            s.Denominator(i) = 0;
        end
        next.Members{i}.Contributes.(name) = use;
        s.Contributors(i) = nnz(use);
    end
    s.Undefined = isnan(y);
    s.Nonfinite = ~isfinite(y);
    d.Statistics.(name) = s;
    out.(name) = y;
end
end

function [method,x,w] = prepare(T,a)
method = vizseekwb.DataAdapter.name(a.Method);
names = {'Method','Name','Column'};
w = [];
switch method
    case 'countRows'
        fieldsRequired(a,{'Method','Name'});
        x = ones(height(T),1);
        return
    case {'std','variance'}
        names{end+1} = 'Normalization';
    case 'quantile'
        names{end+1} = 'Probability';
    case 'weightedMean'
        names{end+1} = 'Weight';
    case 'proportion'
        names{end+1} = 'Denominator';
    case {'sum','mean','median','min','max','iqr','mad','countValid','countMissing','countDistinct'}
    otherwise
        error('VizSeek:Method','Unknown summary method.');
end
fieldsRequired(a,names);
k = vizseekwb.DataAdapter.name(a.Column);
assert(ismember(k,T.Properties.VariableNames),'VizSeek:Columns','Unknown summary column.');
x = T.(k);
assert(ismatrix(x) && size(x,2)==1 && (isstring(x) || iscategorical(x) || ...
    islogical(x) || (isnumeric(x) && isreal(x))),'VizSeek:Type','Invalid summary column.');
if startsWith(method,'count'), return; end
assert(isnumeric(x) || islogical(x),'VizSeek:Type','Numeric values required.');
x = vectorValue(x);
switch method
    case {'std','variance'}
        assert(ismember(vizseekwb.DataAdapter.name(a.Normalization),{'sample','population'}), ...
            'VizSeek:Policy','Expected sample or population.');
    case 'quantile'
        validateattributes(a.Probability,{'numeric'},{'scalar','real','>=',0,'<=',1});
    case 'weightedMean'
        w = readColumn(T,a.Weight);
        assert(isnumeric(w),'VizSeek:Type','Expected numeric weights.');
    case 'proportion'
        assert(ismember(vizseekwb.DataAdapter.name(a.Denominator),{'rows','valid'}) && ...
            all(isnan(x) | x==0 | x==1),'VizSeek:Policy','Specify rows or valid and a binary indicator.');
end
end

function [v,den] = statistic(x,method,a)
den = NaN;
switch method
    case 'sum', v = sum(x);
    case 'mean', den = numel(x); v = mean(x);
    case 'median', v = median(x);
    case 'min', v = min(x);
    case 'max', v = max(x);
    case 'mad', v = median(abs(x-median(x)));
    case 'quantile', v = quantile(x,double(a.Probability));
    case 'iqr', v = diff(quantile(x,[.25 .75]));
    case {'variance','std'}
        pop = strcmp(a.Normalization,'population');
        den = numel(x)-double(~pop);
        if den==0
            v = NaN;
        elseif strcmp(method,'std')
            v = std(x,double(pop));
        else
            v = var(x,double(pop));
        end
end
end




