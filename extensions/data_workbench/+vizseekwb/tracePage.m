function [links,total,context] = tracePage(w,name,row,stat,page)
% One hop at a time. Never infer a role from equal timestamps or category values.
e = w.get(name); T = e.Variable.Data;
validateattributes(page,{'numeric'},{'scalar','positive','integer'});
context = string(name)+" #"+e.ID+" · "+height(T)+" rows";
if e.Original
    context = context+" · original";
else
    q = e.Provenance;
    context = context+" · "+q.Operator+" / "+q.Mode+" ← "+strjoin(string(q.Parents),", ");
end
if height(T)==0
    total = 0; links = table(); context = context+" · no result rows"; return
end
validateattributes(row,{'numeric'},{'scalar','positive','integer','<=',height(T)});
if e.Original
    roles = "Original"; sides = 1; positions = row;
else
    m = e.Variable.Metadata.Workbench;
    roles = "Parent"; sides = 1; positions = row;
    if isfield(m,'Group'), context = context+" · Group ID "+m.Group.ID(row); end
    switch q.Operator
        case 'Workflow'
            assert(strcmp(q.Mode,'eventAlignment'),'Unsupported workflow.');
            positions = m.RowIDs(row);
            roles = "Base event";
        case 'Aggregate'
            member = m.Members{row};
            assert(isfield(member.Contributes,stat),'Select an existing statistic.');
            total = numel(member.ParentRows); i = portion(page,total);
            parent = checked(w,q,1);
            links = details(w,parent,member.ParentRows(i),repmat("Member",numel(i),1));
            links.Contributes = member.Contributes.(stat)(i);
            links = movevars(links,'Contributes','After','Role');
            context = context+" · "+stat+" · contribution applies to parent rows only";
            return
        case 'Sequence'
            s = m.Sequence; k = m.SequenceIndex(row);
            role = "Next"; if strcmp(q.Mode,'previous'), role = "Previous"; end
            positions = [s.Current(k);s.Related(k)]; roles = ["Current";role]; sides = [1;1];
            if strcmp(q.Mode,'run')
                positions = [positions;s.First(k);s.Last(k)]; roles = [roles;"Run first";"Run last"]; sides = ones(4,1);
            end
        case 'Slice'
            src = checked(w,q,1);
            positions = locate(src,m,row); roles = "Event";
            if numel(q.Parents)==2
                positions(2,1) = m.Slice.WindowID(m.SliceIndex(row));
                sides = [1;2]; roles(2,1) = "Anchor";
            end
        case 'Filter'
            positions = locate(checked(w,q,1),m,row);
        case 'Match'
            if strcmp(q.Mode,'registry')
                r = m.Registry; window = T.WindowID(row);
                context = context+" · request "+window+" · "+r.Status(window);
                parent = checked(w,q,1);
                old = parent.Variable.Metadata.Workbench;
                idx = find(old.Slice.WindowID(old.SliceIndex)==window);
                hasAnchor = ~isempty(r.AnchorID);
                total = numel(idx)+hasAnchor;
                i = portion(page,total);
                hit = i(i<=numel(idx));
                links = details(w,parent,idx(hit),repmat("Membership",numel(hit),1));
                if hasAnchor && any(i>numel(idx))
                    anchor = w.get(r.AnchorName);
                    assert(anchor.ID==r.AnchorID,'Stale anchor.');
                    links = [links;details(w,anchor,window,"Anchor")];
                end
                return
            end
            a = m.Match; k = m.MatchIndex(row);
            right = a.RightRows(k);
            if isfield(a,'RightSets'), right = a.RightSets{k}; end
            total = 1+numel(right); i = portion(page,total);
            j = i(i>1)-1;
            links = details(w,checked(w,q,2),right(j),repmat("Right",numel(j),1));
            if any(i==1), links = [details(w,checked(w,q,1),a.LeftRows(k),"Left");links]; end
            return
        case {'Group','Mutate','Select'}
            % Row-preserving operators.
        otherwise
            error('VizSeek:Lineage','No certified parent row rule.');
    end
end
total = numel(positions); i = portion(page,total);
links = table();
for j=i'
    parent = e;
    if ~e.Original, parent = checked(w,q,sides(j)); end
    one = details(w,parent,positions(j),roles(j));
    if ~e.Original && strcmp(q.Operator,'Workflow')
        one.WindowID = string(T.WindowID(row));
        one.EffectiveStart = T.EffectiveStart(row);
        one.EffectiveEnd = T.EffectiveEnd(row);
    end
    if ~e.Original && strcmp(q.Operator,'Slice') && j==1
        one.WindowID = string(m.Slice.WindowID(m.SliceIndex(row)));
        one = effective(one,e,row);
    end
    links = [links;one]; %#ok<AGROW>
end
end

function v = checked(w,q,k)
v = w.get(q.Parents{k});
assert(v.ID==q.ParentIDs(k),'Parent ID mismatch.');
end

function i = portion(p,n)
i = ((p-1)*50+1:min(n,50*p))';
end

function pos = locate(parent,m,r)
pos = NaN;
if parent.Original, pos = m.RowIDs(r); return; end
b = parent.Variable.Metadata.Workbench;
if isfield(m,'Members')
    key = m.Members{r}.ParentRows;
    candidates = find(cellfun(@(x)isequal(x.ParentRows,key),b.Members),2);
elseif isfield(m,'Registry')
    if isfield(m.Context,'WindowID') && isfield(b.Context,'WindowID')
        candidates = find(b.Context.WindowID==m.Context.WindowID(r),2);
    else
        return
    end
else
    key = 'RowIDs';
    for field = {'MatchIndex','SequenceIndex','SliceIndex'}
        if isfield(b,field{1}), key = field{1}; break; end
    end
    candidates = find(b.(key)==m.(key)(r),2);
end
if isscalar(candidates), pos = candidates; end
end

function t = details(w,e,rows,roles)
rows = rows(:); n = numel(rows);
txt = strings(n,1); txt(:) = missing;
z = nan(n,1); idx = find(isfinite(rows));
t = table(roles(:),repmat(string(e.Name),n,1),rows,repmat(e.ID,n,1),txt,z,z,txt,txt,txt,txt,z,z,z,z,z,...
    'VariableNames',{'Role','Parent','ParentRow','ParentID','Source','SourceID','OriginalRow','SubjectID',...
    'TrialID','WindowID','Code','OriginalStart','OriginalEnd','EffectiveStart','EffectiveEnd','TimeSec'});
if isempty(idx), return; end
src = e; raw = rows;
if ~e.Original
    m = e.Variable.Metadata.Workbench;
    if isfield(m.Context,'WindowID'), t.WindowID(idx) = string(m.Context.WindowID(rows(idx))); end
    if isfield(m,'Members') || isfield(m,'Match')
        t.Source(idx) = "Follow parent"; return
    end
    if isfield(m,'Registry')
        for j=idx'
            ids = m.RowIDs{rows(j)};
            if isscalar(ids), raw(j) = ids; else, raw(j) = NaN; end
        end
        idx = find(isfinite(raw));
        if isempty(idx), return; end
    else
        raw(idx) = m.RowIDs(rows(idx));
    end
    src = w.get(m.SourceName);
    assert(src.ID==m.SourceID && src.Original,'Unresolved source identity.');
end
t.Source(idx) = string(src.Name); t.SourceID(idx) = src.ID; t.OriginalRow(idx) = raw(idx);
T = src.Variable.Data;
for key = ["SubjectID","TrialID","Code"]
    if ismember(key,T.Properties.VariableNames) && size(T.(key),2)==1
        x = T.(key)(raw(idx)); t.(key)(idx) = string(x);
        t.(key)(idx(ismissing(x))) = missing;
    end
end
if ismember(src.Variable.Type,{'event','cevent'})
    t.OriginalStart(idx) = T.OnsetSec(raw(idx)); t.OriginalEnd(idx) = T.OffsetSec(raw(idx));
    t.EffectiveStart = t.OriginalStart; t.EffectiveEnd = t.OriginalEnd;
    if ~e.Original && isfield(m,'Slice')
        edge = e;
        while ~edge.Original && ~strcmp(edge.Provenance.Operator,'Slice')
            edge = checked(w,edge.Provenance,1);
        end
        assert(~edge.Original,'Missing Slice parent.');
        t = effective(t,edge,m.SliceIndex(rows(idx)));
    end
elseif ismember(src.Variable.Type,{'cont','cstream'})
    t.TimeSec(idx) = T.TimeSec(raw(idx));
end
end

function t = effective(t,e,k)
T = e.Variable.Data; i = find(isfinite(t.ParentRow));
if ismember(e.Variable.Metadata.Workbench.SourceType,{'event','cevent'})
    t.EffectiveStart(i) = T.OnsetSec(k); t.EffectiveEnd(i) = T.OffsetSec(k);
end
end


