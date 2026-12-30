function t = groupDisplay(t,forLabels)
if nargin<2, forLabels = false; end
% Format a bounded UI page only. Leave ordinary numeric arrays numeric.
for name = string(t.Properties.VariableNames)
    v = t.(name);
    if forLabels && isnumeric(v)
        x = string(v); x(isnan(v)) = "NaN"; t.(name) = x;
    elseif islogical(v)
        x = repmat("No",size(v)); x(v) = "Yes"; t.(name) = x;
    elseif isstring(v) || iscategorical(v)
        x = string(v); x(~ismissing(v) & x=="") = '""';
        x(ismissing(v)) = "[missing]"; t.(name) = x;
    elseif iscell(v)
        for j=1:numel(v)
            item = v{j};
            if isempty(item), v{j} = '[]';
            elseif islogical(item) && isscalar(item)
                if item, v{j} = 'Yes'; else, v{j} = 'No'; end
            elseif isscalar(item) && (isstring(item) || iscategorical(item)) && ismissing(item)
                v{j} = '[missing]';
            end
        end
        t.(name) = v;
    end
end
end
