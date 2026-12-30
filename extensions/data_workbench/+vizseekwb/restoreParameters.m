function [out,converted] = restoreParameters(op,p)
% Normalize only engine-equivalent vector orientation and scalar text.
out = p;
switch char(op)
    case 'Select'
        out.Columns = names(p.Columns);
    case 'Group'
        if isfield(p,'Keys'), out.Keys = names(p.Keys); end
    case 'Aggregate'
        if iscell(p.Expressions) && isvector(p.Expressions)
            out.Expressions = reshape(p.Expressions,1,[]);
        end
    case {'Filter','Mutate'}
        if isfield(p,'Condition'), out.Condition = condition(p.Condition); end
        for k = ["Keys","Values","Edges"]
            if isfield(p,k) && isvector(p.(k)) && ~ischar(p.(k))
                out.(k) = reshape(p.(k),1,[]);
            end
        end
        for k = ["Value","Then","Else"]
            if isfield(p,k) && ischar(p.(k)) && isrow(p.(k)), out.(k) = string(p.(k)); end
        end
end
converted = ~isequaln(out,p);
end

function x = names(x)
if ischar(x) && isrow(x), x = string(x); end
if iscell(x) && isvector(x) && all(cellfun(@(s)(ischar(s)&&isrow(s)) || (isstring(s)&&isscalar(s)),x))
    x = string(x);
end
assert(isstring(x) && isvector(x),'Unsupported historical column list.');
x = reshape(x,1,[]);
end

function c = condition(c)
if isfield(c,'Args')
    c.Args = cellfun(@condition,c.Args,'UniformOutput',false);
elseif isfield(c,'Value')
    if ischar(c.Value) && isrow(c.Value), c.Value = string(c.Value); end
    if isvector(c.Value), c.Value = reshape(c.Value,1,[]); end
    if strcmp(c.Op,'range')
        if ~isfield(c,'Inclusive'), c.Inclusive = [true true]; end
        c.Inclusive = reshape(c.Inclusive,1,[]);
    end
end
end
