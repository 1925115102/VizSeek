function g = partitionRows(T,p)
% Stable integer codes avoid sentinel collisions for missing keys.
fieldsRequired(p,{'Keys','Missing'});
keys = p.Keys;
if ischar(keys), keys = {keys}; end
if isstring(keys), keys = num2cell(keys); end
assert(iscell(keys) && isvector(keys) && ~isempty(keys),'VizSeek:Columns','Expected grouping keys.');
policy = vizseekwb.DataAdapter.name(p.Missing);
assert(ismember(policy,{'include','exclude','error'}),'VizSeek:Policy','Invalid missing key policy.');
n = height(T);
codes = zeros(n,numel(keys));
for j = 1:numel(keys)
    k = vizseekwb.DataAdapter.name(keys{j});
    keys{j} = k;
    assert(ismember(k,T.Properties.VariableNames),'VizSeek:Columns','Unknown key %s.',k);
    x = T.(k);
    assert(ismatrix(x) && size(x,2)==1 && (islogical(x) || isstring(x) || ...
        iscategorical(x) || (isnumeric(x) && isreal(x))),'VizSeek:Type','Invalid key type.');
    ok = ~ismissing(x);
    [~,~,id] = unique(x(ok));
    codes(ok,j) = id;
end
assert(numel(unique(keys))==numel(keys),'VizSeek:Columns','Repeated key.');
bad = any(codes==0,2);
assert(~strcmp(policy,'error') || ~any(bad),'VizSeek:MissingKey','Missing grouping key.');
use = find(~bad | ~strcmp(policy,'exclude'));
[~,first,id] = unique(codes(use,:),'rows','stable');
g.Keys = reshape(keys,1,[]);
g.Missing = policy;
g.MissingByKey = sum(codes==0,1);
g.MissingRows = nnz(bad);
g.ID = zeros(n,1);
g.ID(use) = id;
g.First = use(first);
g.Count = numel(first);
g.Sizes = zeros(g.Count,1);
if g.Count, g.Sizes = accumarray(id,1); end
g.ExcludedRows = nnz(g.ID==0);
end
