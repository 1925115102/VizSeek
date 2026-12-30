function read = parameterEditor(host,spec,schema,changed,prior,aliases)
if nargin<6, aliases = []; end
% Keep only editable values and schema. No workspace, engine or row data.
cols = schema.Properties.VariableNames;
numeric = cols(cellfun(@(k)isnumeric(schema.(k)) || islogical(schema.(k)),cols));
usable = cols(cellfun(@(k)size(schema.(k),2)==1 && ...
    (isstring(schema.(k)) || ismember(k,numeric)),cols));
numeric = intersect(numeric,usable,'stable');
mode = char(spec.Name);
defs = spec.Parameters;
p = spec.Example;
focus = [];
if isfield(p,'Columns')
    p.Columns = string(cols);
    if strcmp(mode,'exclude') && ~isempty(cols), p.Columns = string(cols(end)); end
else
    assert(~isempty(usable),'No compatible columns.');
    if isfield(p,'Name')
        p.Name = matlab.lang.makeUniqueStrings(['New_' mode],cols);
        if strcmp(mode,'duration'), p.Name = matlab.lang.makeUniqueStrings('Duration',cols); end
    end
    if isfield(p,'Condition')
        allowed = defs([defs.Name]=="Condition").Allowed;
        p.Condition = leaf();
    end
    if isfield(p,'Column')
        choices = numeric;
        if strcmp(mode,'map'), choices = usable; end
        assert(~isempty(choices),'No numeric column.');
        p.Column = preferred(choices);
        if isstring(schema.(p.Column)), p.Keys = ["A","B"]; end
    end
    if isfield(p,'Left')
        assert(~isempty(numeric),'No numeric column.');
        p.Left.Column = preferred(numeric);
    end
end
if ~isempty(prior), p = prior; end
if isfield(p,'Columns'), p.Columns = reshape(string(p.Columns),1,[]); end
if isfield(p,'Keys')
    mapType = kind(p.Values);
    mapping = [cells(p.Keys),cells(p.Values)];
elseif isfield(p,'Edges')
    edges = cells(p.Edges);
end
draw();
read = @serialize;
if ~isempty(prior)
    assert(isequaln(serialize(),prior),'Historical parameter representation unsupported.');
end

    function k = preferred(list)
        k = list{1};
        if ismember('Code',list), k = 'Code'; end
    end
    function c = leaf()
        k = preferred(usable);
        for candidate = {'Duration','DurationSec'}
            if ismember(candidate{1},numeric), k = candidate{1}; break; end
        end
        c = struct('Op','ge','Column',k,'Value',.5);
        if isstring(schema.(k)), c.Op = 'eq'; c.Value = ""; end
    end
    function draw()
        delete(host.Children);
        host.RowHeight = {1}; host.Scrollable = 'on';
        host.RowSpacing = 4; host.Padding = [1 2 16 2];
        if isfield(p,'Columns')
            projection();
            return
        end
        if isfield(p,'Name')
            r = row({90,'1x'});
            caption(r,'New column');
            field(r,'Name',p.Name,@(v)setParam('Name',v));
        end
        if isfield(p,'Column')
            r = row({90,'1x'}); caption(r,'Source');
            choice(r,'Column',choices,p.Column,@source);
        end
        switch mode
            case 'duration'
                caption(row({'1x'}),'OffsetSec − OnsetSec   ·   seconds only');
            case 'map'
                r = row({90,'1x'}); caption(r,'Result type');
                choice(r,'MapType',{'Number','Text'},mapType,@changeType);
                matrix('Mapping',{'Key','Result'},mapping,@setMap);
                caption(row({'1x'}),'Unmapped keys → missing');
            case 'bin'
                matrix('Edges',{'Edges  ·  ascending'},edges,@setEdges);
                caption(row({'1x'}),'Last bin includes its right edge.');
            case {'ratio','divide'}
                caption(row({'1x'}),'Zero denominator → NaN');
        end
        for d = defs
            if ismember(d.Type,["operand","scalar"]), operand(char(d.Name)); end
        end
        if isfield(p,'Condition'), condition(); end
    end
    function r = row(widths,h)
        if nargin<2, h = 27; end
        n = numel(host.Children)+1;
        host.RowHeight{n} = h;
        r = uigridlayout(host,[1 numel(widths)],'ColumnWidth',widths,...
            'Padding',[0 0 0 0],'ColumnSpacing',4,'BackgroundColor',[1 1 1]);
        r.Layout.Row = n; r.Layout.Column = 1;
    end
    function caption(r,label)
        uilabel(r,'Text',label,'FontSize',12,'FontColor',[.15 .33 .44],'Tooltip',label);
    end
    function button(r,tag,label,fn)
        uibutton(r,'Text',label,'Tag',tag,'FontSize',12,'ButtonPushedFcn',@(~,~)fn());
    end
    function choice(r,tag,options,v,fn)
        labels = options;
        if strcmp(tag,'Comparison')
            words = struct('eq','= Equal to','ne','≠ Not equal to','gt','> Greater than',...
                'ge','≥ Greater than or equal to','lt','< Less than','le','≤ Less than or equal to',...
                'in','In list','range','Between','ismissing','Is missing');
            labels = cellfun(@(k)words.(k),options,'UniformOutput',false);
        elseif strcmp(tag,'Logic')
            labels = {'AND','OR'};
        elseif ismember(tag,{'Column','RuleColumn','Left','Right','Then','Else'})
            labels = cellstr(vizseekwb.fieldLabels(options,aliases));
        end
        uidropdown(r,'Tag',tag,'Items',labels,'ItemsData',options,'Value',v,'ValueChangedFcn',@(s,~)fn(s.Value));
    end
    function field(r,tag,v,fn)
        if isnumeric(v)
            uieditfield(r,'numeric','Tag',tag,'Value',v,'ValueChangedFcn',@(s,~)fn(s.Value));
        else
            uieditfield(r,'text','Tag',tag,'Value',char(v),'ValueChangedFcn',@(s,~)fn(s.Value));
        end
    end
    function update()
        draw(); changed();
    end
    function setParam(k,v)
        if isstring(p.(k)), v = string(v); end
        p.(k) = v; changed();
    end
    function source(v)
        p.Column = v; changed();
    end
    function changeType(v)
        mapType = v; changed();
    end
    function setMap(v)
        mapping = v; changed();
    end
    function setEdges(v)
        edges = v; changed();
    end
    function matrix(tag,headers,values,fn)
        t = uitable(row({'1x'},106),'Tag',tag,'Data',values,'ColumnName',headers,...
            'ColumnEditable',true(1,numel(headers)),'RowName',[],...
            'ColumnFormat',repmat({'char'},1,numel(headers)),...
            'CellEditCallback',@(s,~)fn(s.Data));
        r = row({'1x','1x'});
        button(r,[tag 'Add'],'+ Row',@()resize(true));
        button(r,[tag 'Remove'],'− Last row',@()resize(false));
        function resize(grow)
            a = t.Data;
            if grow, a(end+1,:) = {''}; elseif size(a,1)>1, a(end,:) = []; end
            t.Data = a; fn(a);
        end
    end
    function projection()
        r = row({'1x','1x'});
        caption(r,'Available'); caption(r,['To ' mode]);
        r = row({'1x','1x'},100);
        a = uilistbox(r,'Items',{},'Tag','Available');
        b = uilistbox(r,'Items',{},'Tag','Selected');
        sync();
        r = row({'1x','1x','1x','1x'});
        button(r,'Add','Add →',@()move(2)); button(r,'Remove','← Drop',@()move(0));
        button(r,'Up','Up',@()move(-1)); button(r,'Down','Down',@()move(1));
        caption(row({'1x'}),'Visible columns only · identity stays protected');
        function sync()
            picked = cellstr(p.Columns);
            setList(b,picked); setList(a,setdiff(cols,picked,'stable'));
        end
        function setList(h,values)
            h.ItemsData = []; h.Items = cellstr(vizseekwb.fieldLabels(values,aliases));
            h.ItemsData = values;
            if ~isempty(values), h.Value = values{1}; end
        end
        function move(step)
            v = b.Value;
            i = [];
            if ~isempty(v), i = find(p.Columns==string(v),1); end
            if step==2 && ~isempty(a.Value)
                v = a.Value; p.Columns(end+1) = string(v);
            elseif ~isempty(i) && step==0
                p.Columns(i) = []; v = '';
            elseif ~isempty(i) && i+step>=1 && i+step<=numel(p.Columns)
                p.Columns([i i+step]) = p.Columns([i+step i]);
            else
                return
            end
            sync();
            if ~isempty(v), b.Value = v; end
            changed();
        end
    end
    function operand(k)
        v = p.(k); options = {'Number','Text','Column'};
        list = usable;
        if strcmp(k,'Value'), options = options(1:2);
        elseif ismember(k,{'Left','Right'}), options = options([1 3]); list = numeric;
        end
        r = row({49,85,'1x'}); caption(r,k);
        choice(r,[k 'Type'],options,kind(v),@switchType);
        if isstruct(v)
            choice(r,k,list,v.Column,@(x)setParam(k,struct('Column',x)));
        else
            field(r,k,v,@(x)setParam(k,x));
        end
        function switchType(t)
            switch t
                case 'Column', p.(k) = struct('Column',preferred(list));
                case 'Text', p.(k) = "";
                otherwise, p.(k) = 0;
            end
            update();
        end
    end
    function condition()
        paths = {}; labels = {};
        visit(p.Condition,[],'1');
        idx = find(cellfun(@(x)isequal(x,focus),paths),1);
        c = node(p.Condition,focus);
        r = row({53,'1x'}); caption(r,'Edit rule');
        choice(r,'Rule',labels,labels{idx},@go);
        if isfield(c,'Args')
            r = row({'1x','1x'});
            if strcmp(c.Op,'not')
                button(r,'Unwrap','Remove NOT',@()replace(c.Args{1}));
            else
                choice(r,'Logic',{'and','or'},c.Op,@logic);
                button(r,'Append','+ Child',@append);
            end
        else
            r = row({'1x'});
            choice(r,'RuleColumn',usable,c.Column,@switchCol);
            ops = setdiff(allowed,["and","or","not"],'stable');
            if isstring(schema.(c.Column)), ops = intersect(ops,["eq","ne","in","ismissing"],'stable'); end
            choice(row({'1x'}),'Comparison',cellstr(ops),c.Op,@compare);
            switch c.Op
                case 'ismissing'
                    caption(row({'1x'}),'Matches missing values');
                case 'range'
                    r = row({'1x','1x'});
                    field(r,'Low',c.Value(1),@(v)bound(1,v));
                    field(r,'High',c.Value(2),@(v)bound(2,v));
                    r = row({'1x','1x'});
                    edge = {'lower','upper'};
                    for j=1:2
                        uicheckbox(r,'Tag',sprintf('Inclusive%d',j),'Text',sprintf('Include %s',edge{j}),...
                            'Value',c.Inclusive(j),'ValueChangedFcn',@(s,~)include(j,s.Value));
                    end
                case 'in'
                    matrix('Members',{'Allowed values'},cells(c.Value),@members);
                otherwise
                    r = row({65,'1x'}); caption(r,kind(c.Value));
                    field(r,'Threshold',c.Value,@scalar);
            end
        end
        r = row({'1x','1x','1x','1x'});
        button(r,'And','+ AND',@()wrap('and')); button(r,'Or','+ OR',@()wrap('or'));
        button(r,'Not','NOT',@()wrap('not')); button(r,'DropRule','Remove',@drop);
        function visit(x,path,label)
            paths{end+1} = path;
            labels{end+1} = char("Rule "+label+": "+vizseekwb.ruleText(x,aliases));
            if isfield(x,'Args')
                for i=1:numel(x.Args), visit(x.Args{i},[path i],sprintf('%s.%d',label,i)); end

            end
        end
        function go(v)
            focus = paths{strcmp(labels,v)}; draw();
        end
        function saveNode()
            p.Condition = insertNode(p.Condition,focus,c);
            paths = {}; labels = {}; visit(p.Condition,[],'1');
            menu = findall(host,'Tag','Rule');
            menu.ItemsData = []; menu.Items = labels; menu.Value = labels{idx};
            changed();
        end
        function replace(x)
            p.Condition = insertNode(p.Condition,focus,x); update();
        end
        function logic(v)
            c.Op = v; replace(c);
        end
        function append()
            c.Args{end+1} = leaf();
            p.Condition = insertNode(p.Condition,focus,c);
            focus = [focus numel(c.Args)]; update();
        end
        function wrap(op)
            x = struct('Op',op,'Args',{{c}});
            if ~strcmp(op,'not'), x.Args{2} = leaf(); end
            p.Condition = insertNode(p.Condition,focus,x);
            focus = [focus numel(x.Args)]; update();
        end
        function drop()
            if isempty(focus), replace(leaf()); return; end
            i = focus(end); focus = focus(1:end-1);
            if isempty(focus), focus = []; end
            parent = node(p.Condition,focus);
            parent.Args(i) = [];
            if isempty(parent.Args), replace(leaf());
            elseif isscalar(parent.Args), replace(parent.Args{1});
            else, replace(parent);
            end
        end
        function switchCol(k)
            if isstring(schema.(k))~=isstring(schema.(c.Column))
                c.Column = k; compare('eq');
            else
                c.Column = k; replace(c);
            end
        end
        function compare(op)
            x = struct('Op',op,'Column',c.Column);
            if strcmp(op,'range')
                x.Value = [0 1]; x.Inclusive = [true true];
            elseif ~strcmp(op,'ismissing')
                x.Value = 0;
                if isstring(schema.(c.Column)), x.Value = ""; end
            end
            replace(x);
        end
        function scalar(v)
            if isstring(c.Value), v = string(v); end
            c.Value = v; saveNode();
        end
        function members(v)
            c.Value = v; saveNode();
        end
        function bound(i,v)
            c.Value(i) = v; saveNode();
        end
        function include(i,v)
            c.Inclusive(i) = v; saveNode();
        end
    end
    function x = normalize(x)
        if isfield(x,'Args')
            x.Args = cellfun(@normalize,x.Args,'UniformOutput',false);
        elseif strcmp(x.Op,'in') && iscell(x.Value)
            x.Value = parse(x.Value,isstring(schema.(x.Column)));
        elseif strcmp(x.Op,'range')
            assert(x.Value(1)<=x.Value(2),'Lower bound exceeds upper bound.');
        end
    end
    function q = serialize()
        q = p;
        assert(isequal(sort(string(fieldnames(q))),sort(reshape([defs.Name],[],1))),'Unsupported parameter set.');
        if isfield(q,'Columns')
            assert(~isempty(q.Columns) && all(ismember(q.Columns,string(cols))),'Select columns.');
            assert(~strcmp(mode,'reorder') || numel(q.Columns)==numel(cols),'Reorder needs all columns.');
        end
        if isfield(q,'Name')
            assert(isvarname(q.Name) && ~ismember(q.Name,cols),'Choose an unused column identifier.');
        end
        if isfield(q,'Condition'), q.Condition = normalize(q.Condition); end
        switch mode
            case 'duration'
                assert(all(ismember({'OnsetSec','OffsetSec'},numeric)),'Requires OnsetSec and OffsetSec.');
            case 'map'
                q.Keys = parse(mapping(:,1),isstring(schema.(q.Column)));
                q.Values = parse(mapping(:,2),strcmp(mapType,'Text'));
                assert(numel(unique(q.Keys))==numel(q.Keys),'Duplicate keys.');
            case 'bin'
                q.Edges = parse(edges,false);
                assert(numel(q.Edges)>1 && all(diff(q.Edges)>0),'Enter increasing edges.');
            case 'ifelse'
                assert(textual(q.Then)==textual(q.Else),'Match branch types.');
        end
    end
    function tf = textual(v)
        if isstruct(v), v = schema.(v.Column); end
        tf = isstring(v);
    end
end

function v = node(v,path)
for i=path, v = v.Args{i}; end
end

function x = insertNode(x,path,c)
if isempty(path), x = c; return; end
i = path(1);
x.Args{i} = insertNode(x.Args{i},path(2:end),c);
end

function t = kind(v)
if isstruct(v), t = 'Column';
elseif isstring(v), t = 'Text';
else, t = 'Number';
end
end

function a = cells(v)
if iscell(v), a = v;
elseif isstring(v), a = arrayfun(@char,v(:),'UniformOutput',false);
else, a = arrayfun(@(x)sprintf('%.17g',x),v(:),'UniformOutput',false);
end
end

function v = parse(a,text)
v = reshape(string(a),1,[]);
if ~text
    v = str2double(v);
    assert(isreal(v) && all(isfinite(v)),'Enter a finite number in every cell.');
end
end


