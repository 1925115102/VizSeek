function [t,lines,n] = temporalPage(entry,d,view,page)
% Bounded projections of the stored registry and relationship indices.
v = entry.Variable; ref = v.Metadata.Workbench;
n = height(v.Data);
if strcmp(view,'Windows'), n = numel(ref.Slice.Registry.WindowID); end
if strcmp(view,'Anchors'), n = d.LeftRows; end
i = ((page-1)*50+1:min(page*50,n))';
lines = string(entry.Name)+" · "+view+" · "+n;
switch view
    case 'Windows'
        r = ref.Slice.Registry;
        t = table(r.WindowID(i),r.Status(i),r.Selected(i),r.Valid(i),r.Empty(i), ...
            'VariableNames',{'WindowID','Status','Selected','Valid','Empty'});
        if ~isempty(r.AnchorName), lines(1) = lines(1)+" · anchor "+r.AnchorName; end
        for key = ["SubjectID","TrialID","AnchorRows","Requested","Effective","EffectiveDuration",...
                "RequestedDuration","CoverageKnown","Coverage","CoveredSeconds","CoverageConflict",...
                "MissingSource","TrialClipped","Overlapping","AnchorTimes","TrialRows"]
            if isfield(r,key) && ~isempty(r.(key))
                if size(r.(key),2)==2
                    t.(key+"Start") = r.(key)(i,1); t.(key+"End") = r.(key)(i,2);
                else
                    t.(key) = r.(key)(i,:);
                end
            end
        end
    case 'Window links'
        s = ref.Slice; k = ref.SliceIndex(i);
        t = table(i,s.WindowID(k),s.SourceRows(k),s.Clipped(k),s.OriginalTimes(k,1),s.OriginalTimes(k,end),...
            'VariableNames',{'ResultRow','WindowID','OriginalRow','Clipped','OriginalStart','OriginalEnd'});
    case 'Sequence links'
        s = ref.Sequence; k = ref.SequenceIndex(i);
        a = s.Current(k); b = s.Related(k);
        t = table(i,s.Partition(a),s.Position(a),a,b,s.InputSourceRows(a),source(s.InputSourceRows,b),...
            'VariableNames',{'ResultRow','Partition','Position','Current','Related','CurrentSource','RelatedSource'});
        for field = intersect({'From','To','RunID','RunPosition','RunLength'},v.Data.Properties.VariableNames)
            t.(field{1}) = v.Data.(field{1})(i);
        end
        if isfield(s,'First'), t.RunFirst = s.First(k); t.RunLast = s.Last(k); end
        if isfield(s.Parameters,'OrderBy'), lines(end+1) = "OrderBy "+join(string(s.Parameters.OrderBy),", "); end
        lines(end+1) = "Order "+s.Parameters.Order+" · keys "+strjoin(string(s.Keys),", ")+" · RunLength counts records";
    case 'Anchors'
        t = table(i,d.AnchorStatus(i),d.QualifyingPerAnchor(i),d.SelectedPerAnchor(i),d.SelectionRejected(i),d.ExclusiveRejected(i),...
            'VariableNames',{'LeftRow','Status','Qualifying','Selected','RankRejected','ReuseRejected'});
    case 'Match links'
        m = ref.Match; k = ref.MatchIndex(i); a = m.LeftRows(k); b = m.RightRows(k);
        t = table(i,a,b,source(m.Left.SourceRows,a),source(m.Right.SourceRows,b),...
            'VariableNames',{'ResultRow','LeftRow','RightRow','LeftSource','RightSource'});
        if isfield(m,'RightSets')
            t.RightSet = strings(numel(i),1); t.RightSetSource = strings(numel(i),1);
            for j=1:numel(i)
                subset = m.RightSets{k(j)};
                short = subset(1:min(end,12));
                t.RightSet(j) = string(mat2str(short'))+" / "+numel(subset)+" total";
                t.RightSetSource(j) = join(string(source(m.Right.SourceRows,short(:))),", ");
            end
        end
        if ismember('MatchStatus',v.Data.Properties.VariableNames), t.Status = v.Data.MatchStatus(i); end
        lines(end+1) = "Left "+m.Left.InputName+" · right "+m.Right.InputName+" · row IDs per role";
end
for key = ["InputRows","RequestedWindows","ClippedEvents","ReusedSourceRows","InvalidWindows","SequenceCount",...
        "MissingPrevious","MissingNext","DuplicateOrdering","MissingOrderRows","NegativeGaps","ZeroGaps",...
        "LeftRows","RightRows","CandidatePairs","QualifyingPairs","SelectedPairs","MatchedAnchors","UnmatchedAnchors",...
        "Ties","CardinalityViolation","Expansion","DuplicateKeys","MissingTemporalValues","IdentityConflicts"]
    if isfield(d,key), lines(1) = lines(1)+" · "+key+" "+mat2str(d.(key)); end
end
if isfield(d,'ReusedRights')
    lines(end+1) = "Reused rights "+numel(d.ReusedRights)+" · unmatched right "+numel(d.UnmatchedRight);
    if isfield(d,'InvalidRight'), lines(end) = lines(end)+" · invalid L/R "+nnz(d.InvalidAnchor)+"/"+nnz(d.InvalidRight); end
end
end

function out = source(ids,k)
ok = isfinite(k); out = nan(size(k));
if iscell(ids)
    out = strings(size(k)); out(:) = missing;
    for j=find(ok(:))'
        x = ids{k(j)};
        out(j) = string(mat2str(x(1:min(12,end))'));
        if numel(x)>12, out(j) = out(j)+" … ("+numel(x)+")"; end
    end
else
    out(ok) = ids(k(ok));
end
end
