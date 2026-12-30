function [t,n,txt] = groupPage(e,view,id,page,aliases,selection)
% Reuse stored group membership. Read records for one visible page only.
g = e.Variable.Metadata.Workbench.Group;
T = e.Variable.Data;
lo = (page-1)*50+1;
if strcmp(view,'Group Summary')
    if nargin<6
        [t,~,n] = vizseekwb.analysisPage(e,struct(),'',0,page);
        rows = lo:min(n,lo+49);
    else
        rows = selection(:); n = g.Count;
        names = matlab.lang.makeUniqueStrings({'GroupID','Records'},g.Keys);
        t = [table(rows,g.Sizes(rows),'VariableNames',names) T(g.First(rows),g.Keys)];
    end
    k = matlab.lang.makeUniqueStrings('ShareOfAll',t.Properties.VariableNames);
    t.(k) = g.Sizes(rows(:))/max(1,height(T));
    k = matlab.lang.makeUniqueStrings('MissingKey',t.Properties.VariableNames);
    missingKey = false(numel(rows),1);
    for key = g.Keys, missingKey = missingKey | ismissing(T.(key{1})(g.First(rows(:)),:)); end
    t.(k) = missingKey;
    txt = n+" groups · share of all "+height(T)+" rows · "+g.ExcludedRows+" excluded";
    if g.ExcludedRows, txt = txt+" (view ID 0)"; end
    return
end
if id==0 || ~g.Count
    id = 0; n = g.ExcludedRows; txt = "Excluded · missing key";
else
    n = g.Sizes(id); parts = strings(1,numel(g.Keys));
    for j=1:numel(parts)
        key = g.Keys{j};
        displayKey = vizseekwb.groupDisplay(T(g.First(id),{key}),true);
        value = string(displayKey.(key));
        parts(j) = vizseekwb.fieldLabels(key,aliases)+" = "+value;
    end
    txt = strjoin(parts," · ");
end
txt = txt+" · "+n+" records";
if g.ExcludedRows && id~=0, txt = txt+" · ID 0 excluded"; end
% Bound temporary indices even for a million-row group.
rows = zeros(0,1); skip = lo-1;
for start=1:8192:numel(g.ID)
    hits = find(g.ID(start:min(start+8191,end),:)==id);
    take = min(skip,numel(hits)); skip = skip-take;
    rows = [rows;start-1+hits(take+1:min(end,take+50-numel(rows)))]; %#ok<AGROW>
    if numel(rows)==50, break; end
end
t = T(rows,:);
k = matlab.lang.makeUniqueStrings('StoredRow',t.Properties.VariableNames);
t = addvars(t,rows,'Before',1,'NewVariableNames',k);
end
