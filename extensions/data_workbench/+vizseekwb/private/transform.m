function [T,d] = transform(T,p,mode,context)
assert(isfield(p,'Name'),'VizSeek:Parameters','Missing Name.');
name = vizseekwb.DataAdapter.name(p.Name);
assert(isvarname(name) && ~ismember(name,T.Properties.VariableNames) && ...
    ~isfield(context,name),'VizSeek:Columns','Invalid or occupied name: %s',name);
n = height(T);
d.Column = name;
switch mode
    case {'add','subtract','multiply','divide','ratio'}
        fieldsRequired(p,{'Name','Left','Right'});
        x = operand(T,p.Left);
        z = operand(T,p.Right);
        numericOnly(x,z);
        switch mode
            case 'add', y = x+z;
            case 'subtract', y = x-z;
            case 'multiply', y = x.*z;
            otherwise
                d.ZeroDenominators = nnz(z==0);
                z(z==0) = NaN;
                y = x./z;
        end
    case 'duration'
        fieldsRequired(p,{'Name'});
        units = T.Properties.VariableUnits;
        if ~isempty(units)
            for k = find(ismember(T.Properties.VariableNames,{'OnsetSec','OffsetSec'}))
                assert(isempty(units{k}) || ismember(lower(units{k}),{'s','sec','second','seconds'}), ...
                    'VizSeek:Time','Duration requires second-based endpoints.');
            end
        end
        x = readColumn(T,'OnsetSec');
        z = readColumn(T,'OffsetSec');
        numericOnly(x,z);
        bad = z<=x | ~isfinite(x) | ~isfinite(z);
        d.InvalidIntervals = nnz(bad);
        y = z-x;
        y(bad) = NaN;
    case {'abs','log','sqrt'}
        fieldsRequired(p,{'Name','Column'});
        x = readColumn(T,p.Column);
        numericOnly(x);
        switch mode
            case 'abs', y = abs(x);
            case 'log'
                d.InvalidDomain = nnz(x<=0);
                x(x<=0) = NaN;
                y = log(x);
            case 'sqrt'
                d.InvalidDomain = nnz(x<0);
                x(x<0) = NaN;
                y = sqrt(x);
        end
    case 'constant'
        fieldsRequired(p,{'Name','Value'});
        y = literal(p.Value,n);
    case 'ifelse'
        fieldsRequired(p,{'Name','Condition','Then','Else'});
        [mask,d.Condition] = predicate(T,p.Condition);
        y = operand(T,p.Then);
        z = operand(T,p.Else);
        assert(isstring(y)==isstring(z),'VizSeek:Type','Branches must have compatible types.');
        y(mask==0) = z(mask==0);
        y(isnan(mask)) = missing;
    case 'map'
        fieldsRequired(p,{'Name','Column','Keys','Values'});
        x = readColumn(T,p.Column);
        assert(isvector(p.Keys) && isvector(p.Values) && ~isempty(p.Keys) && ...
            ~ischar(p.Keys) && ~ischar(p.Values),'VizSeek:Parameters','Use vectors of keys and values.');
        keys = vectorValue(p.Keys(:));
        vals = vectorValue(p.Values(:));
        assert(numel(keys)==numel(vals) && ~any(ismissing(keys)) && ...
            numel(unique(keys))==numel(keys) && isstring(keys)==isstring(x), ...
            'VizSeek:Parameters','Invalid mapping.');
        [hit,index] = ismember(x,keys);
        d.Unmapped = nnz(~hit & ~ismissing(x));
        y = repmat(vals(1),n,1);
        y(~hit) = missing;
        y(hit) = vals(index(hit));
    case 'bin'
        fieldsRequired(p,{'Name','Column','Edges'});
        x = readColumn(T,p.Column);
        numericOnly(x,p.Edges);
        edges = vectorValue(p.Edges(:));
        assert(isvector(p.Edges) && numel(edges)>=2 && all(diff(edges)>0), ...
            'VizSeek:Parameters','Expected increasing edges.');
        y = discretize(x,edges);
        d.OutOfRange = nnz(isnan(y) & ~isnan(x));
    otherwise
        error('VizSeek:Mode','Unknown Mutate mode.');
end
d.MissingRows = nnz(ismissing(y));
T.(name) = y;
end

function y = operand(T,a)
if isstruct(a)
    fieldsRequired(a,{'Column'});
    y = readColumn(T,a.Column);
else
    y = literal(a,height(T));
end
end

function y = literal(a,n)
a = vectorValue(a);
assert(isscalar(a),'VizSeek:Type','Expected scalar literal.');
y = repmat(a,n,1);
end

function numericOnly(varargin)
assert(all(cellfun(@isnumeric,varargin)),'VizSeek:Type','Numeric operands required.');
end

