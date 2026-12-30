function [y,d] = predicate(T,c)
% Three-valued logic. Unknown is NaN, including under negation.
assert(isstruct(c) && isscalar(c) && isfield(c,'Op'),'VizSeek:Condition','Missing Op.');
op = vizseekwb.DataAdapter.name(c.Op);
d.Op = op;
switch op
    case {'and','or','not'}
        fieldsRequired(c,{'Op','Args'});
        assert(iscell(c.Args) && isvector(c.Args) && ...
            ((strcmp(op,'not') && isscalar(c.Args)) || ...
            (~strcmp(op,'not') && numel(c.Args)>=2)), ...
            'VizSeek:Condition','Invalid logical arguments.');
        d.Children = cell(size(c.Args));
        y = nan(height(T),1);
        for i = 1:numel(c.Args)
            [z,d.Children{i}] = predicate(T,c.Args{i});
            if strcmp(op,'not')
                y = 1-z;
            elseif i==1
                y = z;
            elseif strcmp(op,'and')
                known = z==0 | y==0;
                y = y.*z;
                y(known) = 0;
            else
                known = z==1 | y==1;
                y = y+z;
                y(known) = 1;
            end
        end
    case {'eq','ne','gt','ge','lt','le','in','range','ismissing'}
        names = {'Op','Column'};
        if ~strcmp(op,'ismissing'), names{end+1} = 'Value'; end
        if strcmp(op,'range') && isfield(c,'Inclusive'), names{end+1} = 'Inclusive'; end
        fieldsRequired(c,names);
        x = readColumn(T,c.Column);
        d.Column = c.Column;
        if strcmp(op,'ismissing')
            y = double(ismissing(x));
        else
            a = c.Value;
            if ischar(a) && isrow(a), a = string(a); end
            assert(isvector(a) && ~isempty(a),'VizSeek:Condition','Expected nonempty Value.');
            a = vectorValue(a(:));
            assert(isstring(x)==isstring(a) && ~any(ismissing(a)), ...
                'VizSeek:Type','Incompatible or missing comparison value.');
            if ~ismember(op,{'in','eq','ne'})
                assert(isnumeric(x),'VizSeek:Type','Expected numeric comparison.');
            end
            if ~ismember(op,{'in','range'})
                assert(isscalar(a),'VizSeek:Condition','Expected a scalar.');
            end
            switch op
                case 'eq', y = x==a;
                case 'ne', y = x~=a;
                case 'gt', y = x>a;
                case 'ge', y = x>=a;
                case 'lt', y = x<a;
                case 'le', y = x<=a;
                case 'in', y = ismember(x,a);
                case 'range'
                    inc = [true true];
                    if isfield(c,'Inclusive'), inc = c.Inclusive; end
                    assert(islogical(inc) && numel(inc)==2 && numel(a)==2 && a(1)<=a(2), ...
                        'VizSeek:Condition','Invalid range or endpoints.');
                    y = (x>a(1) | (inc(1) & x==a(1))) & (x<a(2) | (inc(2) & x==a(2)));
            end
            y = double(y);
            y(ismissing(x)) = NaN;
        end
    otherwise
        error('VizSeek:Condition','Unknown condition: %s',op);
end
d.TrueRows = nnz(y==1);
d.FalseRows = nnz(y==0);
d.UnknownRows = nnz(isnan(y));
end
