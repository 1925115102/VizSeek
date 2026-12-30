function [t,notes,n] = diagnosticPage(s,id,key,page,group)
% Reuse stored indices. Never run a predicate, match or transformation.
r = s.Engine.History(id); d = r.Diagnostics.Handler; w = s.Workspace;

if strcmp(key,'Rejected') && strcmp(r.Request.Operator,'Filter')
    ids = d.Rejected.RowIDs; n = size(ids,1); i = at(page,n);
    notes = "Source "+string(d.Rejected.SourceName)+" · rejected source references, not reasons";
    if iscell(ids)
        source = strings(numel(i),1);
        for j=1:numel(i)
            v = ids{i(j)}; source(j) = string(mat2str(v(1:min(end,12))'))+" / "+numel(v)+" refs";
        end
    else
        source = ids(i,:);
    end
    t = table(i,source,'VariableNames',{'RejectedIndex','SourceRow'});
    if isnumeric(source) && w.has(d.Rejected.SourceName)
        original = w.get(d.Rejected.SourceName);
        if original.ID==d.Rejected.SourceID
            chunk = original.Variable.Data(source,:);
            chunk.Properties.VariableNames = matlab.lang.makeUniqueStrings(chunk.Properties.VariableNames,t.Properties.VariableNames);
            t = [t chunk];
        end
    end
    return
end
e = w.get(r.Output); assert(e.ID==r.OutputID,'Unavailable result.');
T = e.Variable.Data; ref = e.Variable.Metadata.Workbench;
n = height(T); i = at(page,n);
switch r.Request.Operator
    case 'Group'
        if strcmp(key,'Assignments')
            g = ref.Group;
            t = T(i,g.Keys);
            names = matlab.lang.makeUniqueStrings({'ResultRow','GroupID'},g.Keys);
            t = [table(i,g.ID(i),'VariableNames',names) t];
            notes = "Group ID 0 = excluded. Inspect keys for missing values.";
        else
            [t,notes,n] = vizseekwb.analysisPage(e,d,key,0,page);
        end
    case 'Aggregate'
        [t,notes,n] = vizseekwb.analysisPage(e,d,key,group,page);
    case 'Mutate'
        t = T(i,{d.Transform.Column});
        name = matlab.lang.makeUniqueStrings('ResultRow',t.Properties.VariableNames);
        t = [table(i,'VariableNames',{name}) t];
        notes = "Output values · no invalid-cause index recorded";
    otherwise
        if strcmp(key,'Reused right rows')
            n = numel(d.ReusedRights); k = d.ReusedRights(at(page,n));
            t = table(k,'VariableNames',{'RightRow'});
            notes = string(ref.Match.Right.InputName)+" · reused input positions";
        else
            [t,notes,n] = vizseekwb.temporalPage(e,d,key,page);
        end
end
end

function i = at(page,n)
i = ((page-1)*50+1:min(page*50,n))';
end
