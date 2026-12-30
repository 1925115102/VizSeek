function out = fieldLabels(names,aliases)
% Only column references with verified behavioral ancestry receive aliases.
out = string(names);
if nargin<2 || isempty(aliases), return; end
[ok,j] = ismember(out,aliases(:,1));
out(ok) = aliases(j(ok),2);
end
