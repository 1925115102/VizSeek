function [v,d] = runOperator(entry,r,anchor)
T = entry.Variable.Data;
m = entry.Variable.Metadata;
if isfield(m,'Alignment') && ~entry.Original && strcmp(entry.Provenance.Operator,'Workflow')
    m = rmfield(m,'Alignment');
end
n = height(T);
p = r.Parameters;
if entry.Original
    assert(~isfield(m,'Workbench'),'VizSeek:Lineage','Reserved metadata field Workbench.');
    ref = struct('SourceID',entry.ID,'SourceName',entry.Name, ...
        'SourceType',entry.Variable.Type,'RowIDs',(1:n)','Context',struct());
    ref.RowFields = {};
    for key = {'SubjectID','TrialID'}
        id = key{1};
        if isfield(m,id) && isvector(m.(id)) && numel(m.(id))==n && n>1
            ref.RowFields{end+1} = id;
        end
    end
    for col = intersect(T.Properties.VariableNames, ...
            {'SubjectID','TrialID','WindowID','TimeSec','OnsetSec','OffsetSec'})
        ref.Context.(col{1}) = T.(col{1});
    end
else
    assert(isfield(m,'Workbench') && isequal(size(m.Workbench.RowIDs),[n 1]), ...
        'VizSeek:Lineage','Derived input needs a source row mapping.');
    ref = m.Workbench;
end
d.InputRows = n;
switch r.Operator
    case 'Sequence'
        [T,ref,m,d] = sequenceRows(T,ref,m,p,r.Mode,entry.ID);
    case 'Slice'
        assert(~isfield(ref,'Sequence'),'VizSeek:Lineage','Apply Slice before Sequence.');
        if ~isempty(anchor) && isfield(anchor.Variable.Metadata,'Workbench')
            assert(~isfield(anchor.Variable.Metadata.Workbench,'Sequence'), ...
                'VizSeek:Lineage','Use original event anchors, not Sequence results.');
        end
        [T,ref,m,d] = sliceRows(T,ref,m,p,r.Mode,anchor,r);
    case 'Group'
        switch r.Mode
            case 'by'
                ref.Group = partitionRows(T,p);
            case 'ungroup'
                assert(isempty(fieldnames(p)),'VizSeek:Parameters','Ungroup expects no fields.');
                if isfield(ref,'Group'), ref = rmfield(ref,'Group'); end
            otherwise
                error('VizSeek:Mode','Unknown Group mode.');
        end
    case 'Aggregate'
        assert(strcmp(r.Mode,'summary'),'VizSeek:Mode','Expected summary.');
        [T,ref,d] = summarizeRows(T,p,ref,entry.ID,d);
        if isfield(m,'Workbench'), m = rmfield(m,'Workbench'); end
        m = struct('SourceMetadata',m);
    case 'Select'
        fieldsRequired(p,{'Columns'});
        cols = p.Columns;
        if ischar(cols), cols = {cols}; end
        if isstring(cols), cols = num2cell(cols); end
        assert(iscell(cols) && isvector(cols) && ~isempty(cols), ...
            'VizSeek:Columns','Expected a nonempty column list.');
        names = T.Properties.VariableNames;
        for i = 1:numel(cols)
            cols{i} = vizseekwb.DataAdapter.name(cols{i});
        end
        assert(numel(unique(cols))==numel(cols) && all(ismember(cols,names)), ...
            'VizSeek:Columns','Unknown or repeated column.');
        switch r.Mode
            case 'include'
                T = T(:,cols);
            case 'exclude'
                T = T(:,~ismember(names,cols));
            case 'reorder'
                assert(numel(cols)==width(T),'VizSeek:Columns','Expected every column.');
                T = T(:,cols);
            otherwise
                error('VizSeek:Mode','Unknown Select mode.');
        end
        d.Columns = T.Properties.VariableNames;
    case 'Filter'
        assert(strcmp(r.Mode,'where'),'VizSeek:Mode','Expected where.');
        fieldsRequired(p,{'Condition'});
        [mask,d.Condition] = predicate(T,p.Condition);
        keep = mask==1;
        d.RejectedRows = nnz(~keep);
        d.Rejected = struct('SourceID',ref.SourceID,'SourceName',ref.SourceName, ...
            'RowIDs',{ref.RowIDs(~keep,:)});
        T = T(keep,:);
        ref.RowIDs = ref.RowIDs(keep,:);
        if isfield(ref,'MatchIndex')
            d.Rejected.MatchIndex = ref.MatchIndex(~keep,:);
            ref.MatchIndex = ref.MatchIndex(keep,:);
        end
        if isfield(ref,'SequenceIndex')
            d.Rejected.SequenceIndex = ref.SequenceIndex(~keep,:);
            ref.SequenceIndex = ref.SequenceIndex(keep,:);
        end
        if isfield(ref,'SliceIndex')
            d.Rejected.SliceIndex = ref.SliceIndex(~keep,:);
            ref.SliceIndex = ref.SliceIndex(keep,:);
        end
        if isfield(ref,'Members'), ref.Members = ref.Members(keep,:); end
        for key = string(fieldnames(ref.Context))'
            ref.Context.(key) = ref.Context.(key)(keep,:);
        end
        for field = ref.RowFields
            key = field{1};
            m.(key) = m.(key)(keep);
        end
    case 'Mutate'
        [T,d.Transform] = transform(T,p,r.Mode,ref.Context);
end
if isfield(ref,'Group')
    g = ref.Group;
    if ~all(ismember(g.Keys,T.Properties.VariableNames))
        ref = rmfield(ref,'Group');
        d.GroupCleared = true;
    else
        if ismember(r.Operator,{'Filter','Slice','Sequence'})
            ref.Group = partitionRows(T,struct('Keys',{g.Keys},'Missing',g.Missing));
        end
        d.Group = rmfield(ref.Group,{'ID','First'});
    end
end
d.OutputRows = height(T);
m.Workbench = ref;
v = vizseekwb.DataAdapter('table',T,m);
end











