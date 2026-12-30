function [chosen,d] = matchSelect(B,i,j,info,p,d)
% Stable greedy assignment in left snapshot order, never global optimization.
n = d.LeftRows; m = d.RightRows;
lc = accumarray(i,1,[n 1]); rc = accumarray(j,1,[m 1]);
d.QualifyingPerAnchor = lc;
d.QualifyingPairs = numel(i);
d.ConditionRejected = d.CandidatePairs-numel(i);
d.CompetingRights = find(rc>1);
d.CompetingAnchors = unique(i(rc(j)>1));
d.CardinalityViolation = (any(lc>1) && ismember(p.Cardinality,{'oneToOne','manyToOne'})) || ...
    (any(rc>1) && ismember(p.Cardinality,{'oneToOne','oneToMany'}));
assert(~d.CardinalityViolation || strcmp(p.Violation,'report'),'VizSeek:Cardinality','Candidate cardinality exceeded.');
limit = 1;
switch p.Selection
    case 'all'
        rank = j;
        limit = Inf;
    case {'first','last','topK'}
        x = matchColumn(B,p.OrderBy);
        assert(isnumeric(x) && all(isfinite(x(j))),'VizSeek:Rank','Need finite numeric ranking.');
        rank = x(j,:);
        if strcmp(p.Selection,'last'), rank = -rank; end
        if strcmp(p.Selection,'topK')
            validateattributes(p.K,{'numeric'},{'scalar','positive','integer','finite'});
            limit = double(p.K);
        end
    case 'nearest'
        assert(isfield(p,'Time'),'VizSeek:Rank','Nearest needs Time.');
        rank = abs(info.SignedDistance);
    case 'maxOverlap'
        assert(ismember('OverlapSeconds',info.Properties.VariableNames),'VizSeek:Rank','Intervals required.');
        rank = -info.OverlapSeconds;
end
assert(all(isfinite(rank)),'VizSeek:Rank','Nonfinite score.');
[sorted,order] = sortrows([i rank j]);
d.Ties = nnz(all(diff(sorted(:,1:2),1,1)==0,2));
taken = zeros(m,1);
selected = zeros(n,1);
chosen = zeros(numel(i),1);
d.ExclusiveRejected = zeros(n,1);
d.SelectionRejected = zeros(n,1);
h = 0;
for k=order(:)'
    l = i(k); r = j(k);
    if selected(l)>=limit
        d.SelectionRejected(l) = d.SelectionRejected(l)+1;
    elseif strcmp(p.Reuse,'exclusive') && taken(r)>0
        d.ExclusiveRejected(l) = d.ExclusiveRejected(l)+1;
    else
        h = h+1;
        chosen(h) = k;
        taken(r) = taken(r)+1;
        selected(l) = selected(l)+1;
    end
end
chosen = chosen(1:h,:);
d.SelectedPairs = h;
d.SelectedPerAnchor = selected;
d.MatchedAnchors = nnz(selected);
d.UnmatchedAnchors = n-d.MatchedAnchors;
d.UnmatchedRight = find(taken==0);
d.ReusedRights = find(taken>1);
d.AssignmentOrder = (1:n)';
end
