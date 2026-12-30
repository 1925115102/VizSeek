function [t,lines,total] = analysisPage(entry,h,stat,group,page)
% Read only the requested 50 rows from stored grouping or summary metadata.
v = entry.Variable; m = v.Metadata; n = height(v.Data);
lines = string(entry.Name)+" · "+n+" records · ungrouped";
total = 1; t = table("No active grouping",'VariableNames',{'Status'});
if ~isfield(m,'Workbench'), return; end
ref = m.Workbench;
if isfield(ref,'Group')
    g = ref.Group; total = g.Count;
    lines = [string(entry.Name)+" · "+n+" records · "+total+" groups by "+strjoin(string(g.Keys),", ");...
        "Missing keys "+g.MissingRows+" ("+g.Missing+") · excluded "+g.ExcludedRows+" · per key "+mat2str(g.MissingByKey)];
    if total>0, lines(end+1) = "Group size   min "+min(g.Sizes)+"   max "+max(g.Sizes); end
    i = indices(page,total);
    t = v.Data(g.First(i),g.Keys);
    names = matlab.lang.makeUniqueStrings({'GroupID','Records'},g.Keys);
    t = [table(i,g.Sizes(i),'VariableNames',names) t];
elseif isfield(h,'Statistics')
    total = n; s = h.Statistics.(stat); g = h.Group;
    unit = "whole input";
    if isfield(g,'Keys'), unit = "by "+strjoin(string(g.Keys),", ")+" · missing policy = "+g.Missing; end
    a = entry.Provenance.Parameters.Expressions;
    a = a{find(cellfun(@(x)strcmp(x.Name,stat),a),1)};
    lines = [string(entry.Name)+" · "+unit+" · "+h.InputRows+" input rows · "+g.ExcludedRows+" excluded";...
        vizseekwb.editorPreview(a);string(vizseekwb.statPolicy(s.Method))];
    if group>0 && group<=n
        member = ref.Members{group}; ids = ref.RowIDs{group};
        if isfield(ref,'Match') || (isfield(member,'SourceLengths') && any(member.SourceLengths==0))
            total = numel(member.ParentRows);
            i = indices(page,total);
            t = table(member.ParentRows(i),member.Contributes.(stat)(i),...
                'VariableNames',{'ParentRow','ParentContributes'});
            lines(end+1) = "Result "+group+" · parent rows only. Follow roles in Provenance.";
            return
        end
        total = numel(ids);
        lines(end+1) = "Result "+group+" · source "+string(ref.SourceName)+" · contribution at parent level";
        i = indices(page,total);
        if isfield(member,'SourceLengths')
            bounds = cumsum(member.SourceLengths);
            k = arrayfun(@(r)find(bounds>=r,1),i);
        else
            k = i;
        end
        t = table(member.ParentRows(k),ids(i),member.Contributes.(stat)(k),...
            'VariableNames',{'ParentRow','OriginalRow','ParentContributes'});
    else
        i = indices(page,n);
        t = table(i,v.Data.(stat)(i),g.Sizes(i),'VariableNames',{'ResultRow','Value','Members'});
        fields = ["Contributors","Valid","Missing"];
        if strcmp(s.Method,'proportion'), fields(end+1) = "Numerator"; end
        if ismember(s.Method,{'proportion','weightedMean','mean','std','variance'})
            fields(end+1) = "Denominator";
        end
        if strcmp(s.Method,'weightedMean'), fields = [fields "InvalidWeights" "MissingWeights"]; end
        for key = [fields "Undefined" "Nonfinite"]
            t.(key) = s.(key)(i);
        end
        if isfield(g,'Keys')
            k = v.Data(i,g.Keys);
            k.Properties.VariableNames = matlab.lang.makeUniqueStrings(k.Properties.VariableNames,t.Properties.VariableNames);
            t = [t k];
        end
    end
end
end

function i = indices(page,total)
i = ((page-1)*50+1:min(total,page*50))';
end

