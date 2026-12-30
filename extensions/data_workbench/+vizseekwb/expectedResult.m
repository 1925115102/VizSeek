function s = expectedResult(op,mode,p,a,scope)
% Render the draft only. No access to rows or execution.
names = @(x)strjoin(vizseekwb.fieldLabels(string(x),a),", ");
switch op
    case 'Filter'
        s = "Keep rows where "+vizseekwb.ruleText(p.Condition,a)+". Unknown results are not kept.";
    case 'Group'
        if strcmp(mode,'by')
            s = "Group by "+names(p.Keys)+". Missing keys: "+p.Missing+".";
        else
            s = "Remove grouping.";
        end
        s = s+" Row count and stored order stay unchanged.";
    case 'Select'
        s = string(mode)+" columns: "+names(p.Columns)+". Row order stays unchanged.";
    case 'Sequence'
        orders = struct('input',"input order",'onset',"onset time",'offset',"offset time",...
            'timestamp',"sample time",'columns',"selected columns");
        order = orders.(p.Order);
        if isfield(p,'OrderBy'), order = names(p.OrderBy); end
        if isfield(p,'Partition'), scope = scope+" · also split by "+names(p.Partition); end
        if isfield(p,'SingleScope') && p.SingleScope, scope = scope+" · single scope declared for absent IDs"; end
        switch mode
            case {'previous','next','pair'}
                mapping = strjoin(vizseekwb.fieldLabels(reshape(string(p.Columns),1,[]),a)+" → "+reshape(string(p.Names),1,[]),", ");
                if strcmp(mode,'pair')
                    s = "One row per adjacent pair. Copy from the next row: "+mapping+".";
                else
                    offset = 1; if isfield(p,'Offset'), offset = p.Offset; end
                    dir = "back"; edge = "first";
                    if strcmp(mode,'next'), dir = "ahead"; edge = "last"; end
                    if offset==1
                        s = "Copy from the "+mode+" event: "+mapping+". The "+edge+" row in each sequence has no "+mode+" event.";
                    else
                        s = "Look "+offset+" steps "+dir+" for each row: "+mapping+". The "+edge+" "+offset+" rows of each sequence have no such neighbor.";
                    end
                end
            case 'gap'
                s = string(p.Name)+" (seconds) = next "+p.Difference(2)+" − current "+p.Difference(1)+". One row per adjacent pair.";
                if isequal(string(p.Difference(:)),["OffsetSec";"OnsetSec"])
                    s = s+" A negative value means the next start precedes the current end. With onset order this indicates overlap.";
                end
            case 'transition'
                s = "Adjacent "+names(p.Category)+" values → From and To. Missing: "+p.Missing+".";
                if isfield(p,'ExcludeSelf') && p.ExcludeSelf, s = s+" Skip equal pairs."; end
            case 'run'
                s = "Mark consecutive equal "+names(p.Category)+" values with RunID, RunPosition and RunLength. Missing: "+p.Missing+".";
                if isfield(p,'MaxGap'), s = s+" Break above "+p.MaxGap+" s."; end
        end
        s = s+newline+"Order by "+order+". "+scope;
    case 'Aggregate'
        s = "One row per group. "+scope;
        if startsWith(scope,"Ungrouped"), s = "One summary across all rows."; end
        for j=1:numel(p.Expressions)
            e = p.Expressions{j}; s = s+newline+e.Name+" ← "+e.Method;
            if isfield(e,'Column'), s = s+" of "+names(e.Column); end
            if isfield(e,'Denominator'), s = s+" / "+e.Denominator; end
        end
    case 'Slice'
        s = "Select records for each "+mode+" window using "+p.Policy+". Overlapping windows may reuse records.";
        if isfield(p,'Offsets'), s = s+" "+p.Reference+" offsets (s) "+mat2str(p.Offsets); end
    case 'Match'
        if strcmp(mode,'registry'), s = "List every requested window, including empty windows."; return; end
        s = "Match by "+mode+" · "+p.Join+" join · reuse: "+p.Reuse+".";
        if isfield(p,'Time'), s = s+" Relation: "+p.Time.Relation+"."; end
        if isfield(p,'Category'), s = s+" Category rule: "+p.Category.Rule+"."; end
        if isfield(p,'Selection'), s = s+" Select "+p.Selection+"."; end
    case 'Mutate'
        s = "Add "+p.Name+" to each row using "+mode+".";
        if isfield(p,'Column'), s = s+" Source: "+names(p.Column)+"."; end
        if isfield(p,'Condition'), s = s+" Test: "+vizseekwb.ruleText(p.Condition,a); end
        if strcmp(mode,'duration'), s = s+" End minus start, in seconds."; end
end
end
