function [i,j,d] = matchCandidates(A,B,p)
% Encode composite keys together. Size each bucket before expanding it.
n = height(A); m = height(B);
d.LeftRows = n; d.RightRows = m;
keys = strings(0,2);
if isfield(p,'Keys')
    keys = p.Keys;
    assert(isstring(keys) && ismatrix(keys) && size(keys,2)==2 && ~isempty(keys), ...
        'VizSeek:Columns','Keys must be N by 2 string names.');
end
codes = zeros(n+m,size(keys,1));
for k=1:size(keys,1)
    codes(:,k) = encode(A,B,keys(k,:));
end
bad = any(codes==0,2);
d.MissingKeys = [nnz(bad(1:n)) nnz(bad(n+1:end))];
if strcmp(p.MissingKey,'error'), assert(~any(bad),'VizSeek:Key','Missing key.'); end
if strcmp(p.MissingKey,'exclude'), codes(bad,:) = -repmat(find(bad),1,size(codes,2)); end
base = [ones(n+m,1) codes];
[~,~,id] = unique(base,'rows');
d.DuplicateKeys = [0 0];
if ~isempty(keys)
    d.DuplicateKeys = [n-numel(unique(id(1:n))) m-numel(unique(id(n+1:end)))];
end
before = countPairs(id,n);
if isfield(p,'Time')
    for key = ["SubjectID","TrialID","WindowID"]
        present = [ismember(key,A.Properties.VariableNames),ismember(key,B.Properties.VariableNames)];
        if ~any(present)
            assert(key=="WindowID" || p.SingleScope,'VizSeek:Identity','Confirm shared %s scope.',key);
            continue
        end
        assert(all(present),'VizSeek:Identity','One-sided %s.',key);
        for side = {A,B}
            v = side{1}.(key);
            assert(~isnumeric(v) || all(isfinite(v),'all'),'VizSeek:Identity','Nonfinite identity.');
        end
        c = encode(A,B,[key key]);
        assert(all(c>0),'VizSeek:Identity','Incomplete %s.',key);
        base(:,end+1) = c; %#ok<AGROW>
    end
    [~,~,id] = unique(base,'rows');
else
    assert(~isempty(keys),'VizSeek:Keys','Non-temporal Match requires explicit keys.');
    if ismember('SubjectID',A.Properties.VariableNames) && ismember('SubjectID',B.Properties.VariableNames) && ...
            ~any(all(keys=="SubjectID",2))
        c = encode(A,B,["SubjectID","SubjectID"]);
        assert(all(c>0),'VizSeek:Identity','Missing participant identity.');
        [~,~,id] = unique([base c],'rows');
    end
end
[total,L,R] = countPairs(id,n);
d.IdentityConflicts = before-total;
d.CandidatePairs = total;
assert(total<=p.Limit,'VizSeek:Limit','Candidate limit exceeded before expansion.');
i = zeros(total,1); j = i;
if ~total, return; end
[~,left] = sort(id(1:n)); [~,right] = sort(id(n+1:end));
lo = cumsum(L)-L; ro = cumsum(R)-R;
at = 0;
for g = find(L & R)'
    range = at+(1:L(g)*R(g));
    i(range) = repelem(left(lo(g)+(1:L(g))),R(g));
    j(range) = repmat(right(ro(g)+(1:R(g))),L(g),1);
    at = at+numel(range);
end
end

function c = encode(A,B,key)
a = matchColumn(A,key(1)); b = matchColumn(B,key(2));
assert(isstring(a)==isstring(b),'VizSeek:Type','Incompatible key types.');
x = [a;b];
ok = ~ismissing(x);
[~,~,rank] = unique(x(ok));
c = zeros(size(x)); c(ok) = rank;
end

function [n,L,R] = countPairs(id,k)
s = [numel(id) 1];
L = accumarray(id(1:k,:),1,s);
R = accumarray(id(k+1:end,:),1,s);
n = sum(L.*R);
end


