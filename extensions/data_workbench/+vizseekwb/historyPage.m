function [rows,more] = historyPage(s,filter,page,times)
% Scan scalar history fields only. Fetch at most one visible page plus lookahead.
if nargin<4, times = []; end
limit = 20; skip = (page-1)*limit;
ids = zeros(1,limit); n = 0; more = false;
start = 1;
if all(strlength(filter)==0), start = skip+1; skip = 0; end
for i=start:numel(s.Engine.History)
    r = s.Engine.History(i); q = r.Request;
    parents = "";
    if isfield(q,'Parents'), parents = strjoin(string(q.Parents),", "); end
    if ~all(containsEach([string(q.Operator) string(q.Mode) parents+" "+string(r.Output) string(r.Status)],filter)), continue; end
    if skip>0, skip = skip-1; continue; end
    if n==limit, more = true; break; end
    n = n+1; ids(n) = i;
end
ids = ids(1:n); nav = s.recent(limit,ids);
rows = cell(n,10);
for j=1:n
    id = ids(j); r = s.Engine.History(id); q = r.Request;
    input = ""; duration = "Unavailable"; summary = string(r.ErrorID);
    if isfield(q,'Parents'), input = strjoin(string(q.Parents),", "); end
    if id<=numel(times) && isfinite(times(id)), duration = compose("%.4f",times(id)); end
    if isfield(r.Diagnostics,'Handler')
        d = r.Diagnostics.Handler;
        if isfield(d,'OutputRows'), summary = d.OutputRows+" output rows"; end
        if isfield(d,'RejectedRows'), summary = d.RejectedRows+" rejected"; end
        if isfield(d,'CandidatePairs'), summary = d.SelectedPairs+" / "+d.CandidatePairs+" selected"; end
        if isfield(d,'EmptyWindows'), summary = d.EmptyWindows+" empty windows"; end
    end
    rows(j,:) = {id,q.Operator,q.Mode,r.Status,nav{j,5},r.Output,char(input),char(string(r.StartedUTC)),char(duration),char(summary)};
end
end

function out = containsEach(values,filter)
out = true(1,4);
for j=1:4
    if strlength(filter(j))>0, out(j) = contains(values(j),filter(j),'IgnoreCase',true); end
end
end
