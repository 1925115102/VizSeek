function read = temporalEditor(host,op,spec,L,R,changed,prior)
% Schema descriptors only. Draft values use the engine field names.
mode = char(spec.Name);
defs = spec.Parameters;
p = spec.Example;
left = L.Columns; right = R.Columns;
if strcmp(op,'Sequence')
    if isfield(p,'Columns') && ~ismember('Code',left), p.Columns = first(left); end
    if isfield(p,'Category') && ~ismember('Code',left), p.Category = first(left); end
    if ismember('TimeSec',left), p.Order = 'timestamp'; end
    if isempty(L.Times), p.Order = 'input'; end
end
if ismember(op,{'Slice','Sequence'}) && strcmp(L.Type,'table') && ~isempty(L.Times)
    p.TimeFields = L.Times; p.Units = 's';
end
if strcmp(op,'Match')
    if isfield(p,'Keys'), p.Keys = pair(); end
    if isfield(p,'Category'), p.Category = category(); end
    if isfield(p,'Time'), p.Time = timing(); end
end
if ~isempty(prior), p = prior; end
invalid = "";
advanced = isfield(p,'SingleScope') || (strcmp(op,'Sequence') && contains(L.Scope,"verify absent"));
draw();
read = @serialize;
if ~isempty(prior)
    assert(isequaln(prior,serialize()),'Historical representation unsupported.');
end

    function k = first(cols)
        k = '';
        if ~isempty(cols), k = cols{1}; end
        if ismember('Code',cols), k = 'Code'; end
    end
    function x = pair()
        x = [string(first(left)) string(first(right))];
    end
    function x = category()
        x = struct('Left',first(left),'Right',first(right),'Rule','same','Missing','exclude');
    end
    function x = timing()
        x = struct('Left',times(L),'Right',times(R),'Units','s','Relation','overlap');
    end
    function x = times(side)
        x = side.Times;
        if isempty(x), x = string(first(side.Columns)); end
    end
    function r = row(widths,h)
        if nargin<2, h = 27; end
        n = numel(host.Children)+1; host.RowHeight{n} = h;
        r = uigridlayout(host,[1 numel(widths)],'ColumnWidth',widths,...
            'Padding',[0 0 21 0],'ColumnSpacing',4,'BackgroundColor',[1 1 1]);
        r.Layout.Row = n;
    end
    function titleLine(txt)
        uilabel(row({'1x'},23),'Text',txt,'FontWeight','bold','FontColor',[.02 .38 .4],'Tooltip',txt);
    end
    function hint(txt)
        uitextarea(row({'1x'},49),'Editable','off','Value',txt,'FontSize',12,'BackgroundColor',[.94 .97 .98]);
    end
    function btn(r,k,txt,cb)
        uibutton(r,'Text',txt,'Tag',k,'FontSize',12,'ButtonPushedFcn',@(~,~)cb());
    end
    function v = fetch(k,base)
        parts = strsplit(k,'.'); v = p;
        for j=1:numel(parts)
            if ~isfield(v,parts{j}), v = base; return; end
            v = v.(parts{j});
        end
    end
    function put(k,v)
        parts = strsplit(k,'.');
        if isscalar(parts), p.(k) = v;
        else, p.(parts{1}).(parts{2}) = v; end
    end
    function clearKey(k)
        parts = strsplit(k,'.');
        if isscalar(parts)
            if isfield(p,k), p = rmfield(p,k); end
        elseif isfield(p.(parts{1}),parts{2})
            p.(parts{1}) = rmfield(p.(parts{1}),parts{2});
        end
    end
    function redraw()
        invalid = ""; draw(); changed();
    end
    function setValue(k,v)
        put(k,v);
        switch k
            case {'Reference','RelativeTime'}
                clearKey('Origin');
                if strcmp(p.Reference,'interval') && fetch('RelativeTime',false), p.Origin = 'onset'; end
            case 'Time.Relation'
                if strcmp(v,'relative')
                    p.Time.Reference = 'start'; p.Time.Offsets = [0 1];
                else
                    clearKey('Time.Reference'); clearKey('Time.Offsets');
                end
            case 'Offset'
                refreshSuggestion(); changed(); return
            case 'Order'
                if strcmp(v,'columns'), p.OrderBy = string(first(left)); else, clearKey('OrderBy'); end
            case 'Selection'
                if ismember(v,{'first','last','topK'})
                    if ~isfield(p,'OrderBy'), p.OrderBy = char(timesFirst(R)); end
                else
                    clearKey('OrderBy');
                end
                if strcmp(v,'topK'), p.K = 1; else, clearKey('K'); end
            case 'Reuse'
                if strcmp(v,'exclusive'), p.Assignment = 'leftInput'; else, clearKey('Assignment'); end
            case 'Category.Rule'
                if strcmp(v,'mapped') && ~isfield(p.Category,'Map'), enable('Category.Map',true,defaultMap()); return; end
            case {'Category.Left','Category.Right'}
                % Preserve explicit maps. Type mismatches are rejected by the engine.
            otherwise
                changed(); return
        end
        redraw();
    end
    function x = timesFirst(side)
        a = times(side); x = a(1);
    end
    function enable(k,on,v)
        if on, put(k,v); else, clearKey(k); end
        if strcmp(k,'TimeFields')
            if on, p.Units = 's'; else, clearKey('Units'); end
        elseif strcmp(k,'Category.Map')
            if on, p.Category.Unmapped = 'exclude'; else, clearKey('Category.Unmapped'); end
        elseif strcmp(k,'Keys') && ~on
            clearKey('MissingKey');
        end
        redraw();
    end
    function on = optional(k,initial)
        on = ~isempty(fetch(k,[]));
        txt = ['Include ' k];
        if strcmp(k,'Partition'), txt = 'Also separate by selected columns'; end
        if strcmp(k,'MaxGap'), txt = 'Break runs after a time gap'; end
        uicheckbox(row({'1x'},23),'Tag',['Use' k],'Text',txt,...
            'Value',on,'ValueChangedFcn',@(s,~)enable(k,s.Value,initial));
    end
    function choice(k,base,list)
        if nargin<3
            parts = strsplit(k,'.'); d = defs([defs.Name]==string(parts{1}));
            if numel(parts)>1, d = d.Children([d.Children.Name]==string(parts{2})); end
            list = cellstr(d.Allowed);
        end
        v = fetch(k,base);
        if isempty(list), hint("No column for "+string(k)); return; end
        labels = list; caption = k;
        if strcmp(k,'Order')
            labels = {'Input row order','Event onset time','Event offset time','Sample time','Other columns'};
            caption = 'Order by';
        elseif ismember(k,{'Category','Category.Left','Category.Right','OrderBy'})
            a = L.Aliases;
            if ismember(k,{'Category.Right','OrderBy'}), a = R.Aliases; end
            labels = cellstr(vizseekwb.fieldLabels(list,a));
        elseif strcmp(k,'Missing')
            caption = 'Missing values';
            labels = {'Include','Break adjacency','Reject input'};
        end
        r = row({101,'1x'}); uilabel(r,'Text',caption,'FontSize',12);
        uidropdown(r,'Tag',k,'Items',labels,'ItemsData',list,'Value',v,'ValueChangedFcn',@(s,~)setValue(k,s.Value));
    end
    function field(k,base)
        v = fetch(k,base);
        if islogical(v)
            caption = k;
            if strcmp(k,'SingleScope'), caption = 'I confirm one scope for absent IDs'; end
            if strcmp(k,'ExcludeSelf'), caption = 'Exclude unchanged categories'; end
            uicheckbox(row({'1x'}),'Text',caption,'Tag',k,'Value',v,'ValueChangedFcn',@(s,~)setValue(k,s.Value));
        else
            caption = k;
            if strcmp(k,'Offset'), caption = 'Steps away'; end
            if strcmp(k,'Name'), caption = 'New column'; end
            if strcmp(k,'MaxGap'), caption = 'Max gap (s)'; end
            r = row({104,'1x'}); uilabel(r,'Text',caption);
            type = 'text'; if isnumeric(v), type = 'numeric'; end
            uieditfield(r,type,'Tag',k,'Value',v,'ValueChangedFcn',@(s,~)setValue(k,s.Value));
        end
    end
    function vector(k,options)
        a = fetch(k,[]);
        if ischar(a), a = string(a); end
        matrix(k,cellstr(a(:)),{k},{options},'list');
    end
    function bounds(k)
        matrix(k,num2cell(fetch(k,[])),{'Start (s)','End (s)'},{'numeric','numeric'},'numeric');
    end
    function matrix(k,values,labels,formats,type)
        maps = cell(size(formats));
        for col=1:numel(formats)
            if ~iscell(formats{col}), continue; end
            a = L.Aliases;
            if (strcmp(k,'Keys') && col==2) || strcmp(k,'Time.Right'), a = R.Aliases; end
            maps{col} = a;
            formats{col} = cellstr(vizseekwb.fieldLabels(formats{col},a));
            values(:,col) = cellstr(vizseekwb.fieldLabels(values(:,col),a));
        end
        if strcmp(k,'Columns'), labels = {'Retrieve field'}; end
        if strcmp(k,'Names'), labels = {'New column name'}; end
        if strcmp(k,'Partition'), labels = {'Additional boundary'}; end
        t = uitable(row({'1x'},min(126,40+25*size(values,1))),'Tag',k,'Data',values,'ColumnName',labels,...
            'ColumnFormat',formats,'ColumnEditable',true(1,numel(labels)),'RowName',[],...
            'CellEditCallback',@(~,~)commit());
        if ismember(k,{'Offsets','Time.Offsets','Prefixes','LeftNames','RightNames','Difference'}), return; end
        r = row({'1x','1x'});
        btn(r,[k 'Add'],'+ Row',@()resize(true)); btn(r,[k 'Drop'],'− Last',@()resize(false));
        function resize(grow)
            a = t.Data;
            if grow, a(end+1,:) = a(end,:); elseif size(a,1)>1, a(end,:) = []; end
            t.Data = a; commit();
            host.RowHeight{t.Parent.Layout.Row} = min(126,40+25*size(a,1));
        end
        function commit()
            try
                a = t.Data;
                for j=1:numel(maps)
                    m = maps{j};
                    if ~isempty(m), a(:,j) = cellstr(vizseekwb.fieldLabels(a(:,j),m(:,[2 1]))); end
                end
                switch type
                    case 'numeric', v = cell2mat(a);
                    case 'list', v = reshape(string(a),1,[]);
                    case 'logical', v = logical(cell2mat(a));
                    case 'map'
                        v = struct('Left',domain(a(:,1),formats{1}),'Right',domain(a(:,2),formats{2}));
                    case 'id', v = domain(a(:,1),formats{1});
                    otherwise, v = string(a);
                end
                put(k,v); invalid = "";
                if strcmp(k,'Columns') || strcmp(k,'Difference'), refreshSuggestion(); end
            catch err
                invalid = string(err.message);
            end
            changed();
        end
    end
    function v = domain(a,fmt)
        if strcmp(fmt,'numeric'), v = cell2mat(a); else, v = string(a); end
    end
    function f = format(v)
        if isnumeric(v), f = 'numeric'; else, f = 'char'; end
    end
    function c = asCells(v)
        if isnumeric(v), c = num2cell(v(:)); else, c = cellstr(v(:)); end
    end
    function m = defaultMap()
        m = struct('Left',1,'Right',1);
        if ismember(p.Category.Left,L.Text), m.Left = "A"; end
        if ismember(p.Category.Right,R.Text), m.Right = "A"; end
    end
    function draw()
        delete(host.Children); host.RowHeight = {1}; host.RowSpacing = 4;
        host.Padding = [1 2 16 2]; host.Scrollable = 'on';
        if ~strcmp(op,'Sequence'), hint(L.Label); end
        if spec.InputCount==2, hint(R.Label); end
        if strcmp(mode,'registry')
            hint('One row per Slice request, including empty windows.'); return
        end
        if strcmp(op,'Match'), matchForm(); return; end
        if strcmp(L.Type,'table')
            if optional('TimeFields',times(L))
                titleLine('TimeFields · seconds · 1 point or 2 endpoints');
                vector('TimeFields',left);
            end
        end
        if strcmp(op,'Slice')
            choice('Policy','clip');
            hint('Seconds [start, end). Offset uses (start, end]. Recompute duration after clip. No point interpolation.');
            if ismember(mode,{'absolute','trial'})
                if strcmp(mode,'absolute') || optional('Bounds',[0 1]), titleLine('Bounds'); bounds('Bounds'); end
                for key = {'SubjectID','TrialID'}
                    k = key{1}; value = 1;
                    if ismember(k,L.Text), value = "A"; end
                    if optional(k,value)
                        x = p.(k); matrix(k,asCells(x),{k},{format(x)},'id');
                    end
                end
            else
                if strcmp(mode,'relative')
                    choice('Reference','onset'); titleLine('Offsets'); bounds('Offsets'); field('RelativeTime',false);
                    if isfield(p,'Origin'), choice('Origin','onset'); end
                end
                if optional('TrialBounds',[0 1]), bounds('TrialBounds'); end
            end
            if optional('Coverage',[NaN NaN]), bounds('Coverage'); end
            field('SharedScope',false);
            hint('Confirm shared identity only if justified. One coverage pair per request. NaN pair = unknown.');
        else
            titleLine('How should events be ordered?');
            choice('Order','input');
            if strcmp(p.Order,'columns'), vector('OrderBy',left); end
            titleLine('Keep sequences separate by');
            if strlength(L.Scope)<42
                uilabel(row({'1x'},21),'Text',L.Scope,'Tooltip',L.Scope,'FontSize',12);
            else
                hint(L.Scope);
            end
            if optional('Partition',string(first(left)))
                vector('Partition',left);
                hint('Each distinct key starts a separate sequence. A category key links only events in that category.');
            end
            if contains(L.Scope,"verify absent")
                hint('Verify missing IDs before proceeding. A single scope declaration cannot override known boundaries.');
            end
            switch mode
                case {'previous','next','pair'}
                    direction = 'next'; if strcmp(mode,'previous'), direction = 'previous'; end
                    titleLine(['Retrieve from the ' direction ' event']);
                    if ~strcmp(mode,'pair'), field('Offset',1); end
                    suggestButton();
                    vector('Columns',left);
                    titleLine('Name each new column');
                    vector('Names','char');
                case 'gap'
                    titleLine('Which times should be compared?');
                    field('Name','Gap'); suggestButton(); titleLine('Next time minus current time');
                    matrix('Difference',cellstr(p.Difference),{'Current','Next'},{left,left},'strings');
                otherwise
                    if strcmp(mode,'run'), titleLine('Which values define a run?');
                    else, titleLine('Which category defines the transition?'); end
                    choice('Category','',left); choice('Missing','break');
                    if strcmp(mode,'transition'), field('ExcludeSelf',false);
                    elseif optional('MaxGap',0), field('MaxGap',0); end
            end
            uicheckbox(row({'1x'}),'Tag','Advanced','Text','Advanced settings · identity',...
                'Value',advanced,'ValueChangedFcn',@(src,~)toggle(src.Value));
            if advanced
                field('SingleScope',false);
                hint('Only confirm if each missing identity has one scope. Known IDs stay protected. Ties follow input order. Missing sort values come last.');
            end
        end
    end
    function toggle(v)
        advanced = v; redraw();
    end
    function names = suggested()
        if strcmp(mode,'gap')
            names = "DifferenceSec";
            if isequal(string(p.Difference(:)),["OffsetSec";"OnsetSec"]), names = "GapSec"; end
        else
            prefix = "Next"; if strcmp(mode,'previous'), prefix = "Previous"; end
            if isfield(p,'Offset') && p.Offset>1, prefix = prefix+string(p.Offset); end
            names = prefix+vizseekwb.fieldLabels(reshape(string(p.Columns),1,[]),L.Aliases);
        end
        names = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName(names),string(left),namelengthmax);
    end
    function suggestButton()
        btn(row({'1x'}),'SuggestNames','Use suggested names',@applyNames); refreshSuggestion();
    end
    function refreshSuggestion()
        h = findall(host,'Tag','SuggestNames');
        if isempty(h), return; end
        h.Text = "Use name: "+strjoin(suggested(),", "); h.Tooltip = "Replace draft names · "+h.Text;
    end
    function applyNames()
        values = suggested();
        if strcmp(mode,'gap'), p.Name = char(values); else, p.Names = values; end
        redraw();
    end
    function matchForm()
        titleLine('01   Identity and keys');
        hint('Subject is protected. Temporal joins also isolate trial and window. Other joins may cross trials.');
        field('SingleScope',false);
        if strcmp(mode,'key') || optional('Keys',pair())
            matrix('Keys',cellstr(p.Keys),{'Left key','Right key'},{left,right},'strings');
            choice('MissingKey','exclude');
        end
        titleLine('02   Category');
        if strcmp(mode,'category') || optional('Category',category())
            choice('Category.Left','',left); choice('Category.Right','',right);
            choice('Category.Rule','same'); choice('Category.Missing','exclude');
            hint('Check category definitions on both sides. Target labels target and other. Mapped requires explicit pairs.');
            if optional('Category.Map',defaultMap())
                m = p.Category.Map;
                matrix('Category.Map',[asCells(m.Left) asCells(m.Right)],{'Left value','Right value'},...
                    {format(m.Left),format(m.Right)},'map');
                choice('Category.Unmapped','exclude');
            end
        end
        titleLine('03   Time · seconds');
        if strcmp(mode,'temporal') || optional('Time',timing())
            choice('Time.Relation','overlap');
            hint('One time field for a point, two for an interval. See Schematic for endpoint rules.');
            vector('Time.Left',left); vector('Time.Right',right);
            if strcmp(p.Time.Relation,'relative')
                choice('Time.Reference','start'); titleLine('Offsets · right start'); bounds('Time.Offsets');
            end
        end
        if optional('Coverage',false)
            matrix('Coverage',num2cell(p.Coverage(:)),{'Full coverage per anchor'},{'logical'},'logical');
        end
        titleLine('04   Candidates and reuse');
        choice('Selection','all');
        if isfield(p,'OrderBy'), choice('OrderBy','',right); end
        if isfield(p,'K'), field('K',1); end
        choice('Reuse','allow'); field('Limit',100000);
        hint('Ties use right input order. Exclusive = greedy leftInput, not global optimum. Limit guards candidates and output.');
        titleLine('05   Output');
        choice('Join','inner'); choice('Cardinality','manyToMany'); choice('Violation','error');
        matrix('Prefixes',cellstr(fetch('Prefixes',["L_" "R_"])),{'Left prefix','Right prefix'},{'char','char'},'strings');
        if optional('LeftNames',"L_"+string(left)), vector('LeftNames','char'); end
        if optional('RightNames',"R_"+string(right)), vector('RightNames','char'); end
    end
    function q = serialize()
        assert(invalid=="",'%s',invalid);
        q = p;
        if isempty(defs)
            assert(isempty(fieldnames(p)) && L.HasSlice,'Choose a Slice result.'); return
        end
        assert(all(ismember(string(fieldnames(q)),[defs.Name])),'Unknown parameters.');
        if isfield(q,'Units'), assert(strcmp(q.Units,'s'),'Only seconds supported.'); end
        if isfield(q,'TimeFields'), assert(ismember(numel(q.TimeFields),[1 2]),'Specify one point or two endpoints.'); end
        if strcmp(op,'Sequence')
            if isfield(q,'Columns')
                assert(numel(string(q.Columns))==numel(string(q.Names)),'One name per referenced column.');
            end
            names = strings(1,0);
            if isfield(q,'Names'), names = string(q.Names); end
            if isfield(q,'Name'), names = string(q.Name); end
            if ~isempty(names)
                assert(all(arrayfun(@isvarname,names)) && numel(unique(names))==numel(names) && ...
                    ~any(ismember(names,[string(left),"SequenceID","SequencePosition"])),...
                    'Use unique, unused output column names.');
            end
            if isfield(q,'Offset'), validateattributes(q.Offset,{'double'},{'integer','positive'}); end
            if isfield(q,'MaxGap'), validateattributes(q.MaxGap,{'double'},{'finite','nonnegative'}); end
        elseif strcmp(op,'Match')
            if isfield(q,'Category')
                c = q.Category;
                assert(all(ismember(fieldnames(c),{'Left','Right','Missing','Rule','Map','Unmapped'})),'Unsupported category fields.');
                assert(isfield(c,'Map')==isfield(c,'Unmapped'),'Specify mapping and unmapped policy together.');
                assert(~strcmp(c.Rule,'mapped') || isfield(c,'Map'),'Add explicit mapping.');
                assert(strcmp(c.Rule,'target') || ~(strcmp(c.Missing,'label') || ...
                    strcmp(fetch('Category.Unmapped','exclude'),'label')),'Labels require target.');
            end
            if isfield(q,'Time')
                assert(strcmp(q.Time.Units,'s') && all(ismember(fieldnames(q.Time),{'Left','Right','Relation','Units','Reference','Offsets'})),'Unsupported time configuration.');
                assert(ismember(numel(q.Time.Left),[1 2]) && ismember(numel(q.Time.Right),[1 2]),'Time requires 1 or 2 fields.');
            end
            assert(~ismember(fetch('Selection','all'),{'nearest','maxOverlap'}) || isfield(q,'Time'),'Selection requires Time.');
            validateattributes(fetch('Limit',100000),{'double'},{'integer','positive','finite'});
        end
    end
end




