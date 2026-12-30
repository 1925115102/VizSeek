function map = categoryAliases(w,e)
% Follow schema changes only. No row scans or substitutions inside literals.
map = strings(0,2);
cols = string(e.Variable.Data.Properties.VariableNames);
if e.Original
    if ismember(e.Variable.Type,{'cevent','cstream'}) && any(cols=="Code")
        map = ["Code","CategoryID"];
    end
    return
end
q = e.Provenance; p = q.Parameters;
if strcmp(q.Operator,'Match') && strcmp(q.Mode,'registry'), return; end
for side=1:numel(q.Parents)
    if side>1 && ~strcmp(q.Operator,'Match'), break; end
    if side==2 && ismember(p.Join,{'semi','anti'}), break; end
    parent = w.get(q.Parents{side});
    if parent.ID~=q.ParentIDs(side), continue; end
    a = vizseekwb.categoryAliases(w,parent);
    if isempty(a), continue; end
    if strcmp(q.Operator,'Match')
        overrides = {'LeftNames','RightNames'};
        if isfield(p,overrides{side}), continue; end
        prefix = ["L_","R_"];
        if isfield(p,'Prefixes'), prefix = p.Prefixes; end
        a = prefix(side)+a;
    elseif strcmp(q.Operator,'Aggregate')
        ref = parent.Variable.Metadata.Workbench;
        if ~isfield(ref,'Group'), continue; end
        a = a(ismember(a(:,1),string(ref.Group.Keys)),:);
    end
    map = [map;a(ismember(a(:,1),cols),:)]; %#ok<AGROW>
end
for j=1:size(map,1)
    if any(cols==map(j,2))
        candidate = map(j,2)+" (behavior)";
        while any(cols==candidate), candidate = candidate+"*"; end
        map(j,2) = candidate;
    end
end
end
