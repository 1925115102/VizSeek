function [summary,reset] = traceInspector(panel,w,openHistory)
% The trace cursor is local to this panel, independent of AnalysisSession.
root = []; stack = {}; name = ""; page = 1; picked = [];
layout = uigridlayout(panel,[6 1],'RowHeight',{72,40,27,'1x',28,26},...
    'RowSpacing',4,'Padding',[5 5 5 5],'BackgroundColor','white');
summary = uitable(layout,'RowName',[],'ColumnEditable',false,'Tag','Provenance',...
    'ColumnName',{'Field','Value'},'ColumnWidth',{125,'auto'},'FontSize',12);
context = uitextarea(layout,'Editable','off','Tag','TraceContext','FontColor',[.06 .31 .37],'FontSize',12);
controls = row({36,68,'1x',96});
uilabel(controls,'Text','Row');
cursor = uispinner(controls,'Limits',[1 Inf],'Value',1,'RoundFractionalValues','on',...
    'Tag','TraceRow','ValueChangedFcn',@(~,~)show(1));
stat = uidropdown(controls,'Tag','TraceStat','ValueChangedFcn',@(~,~)show(1));
step = uibutton(controls,'Text','Step details','Tag','TraceStep','ButtonPushedFcn',@details);
links = uitable(layout,'ColumnEditable',false,'RowName',[],'Tag','TraceLinks','FontSize',12,...
    'CellSelectionCallback',@choose,'BackgroundColor',[1 1 1;.94 .97 .98]);
actions = row({54,82,'1x',47,47});
back = button('Back','TraceBack',@pop);
follow = button('Follow','TraceFollow',@drill);
range = uilabel(actions,'Text','','HorizontalAlignment','center','FontSize',11);
prev = button('Prev','TracePrev',@()turn(-1));
next = button('Next','TraceNext',@()turn(1));
uilabel(layout,'Text','Select a link to follow it. Blank or NaN = unavailable.',...
    'FontSize',11,'FontColor',[.29 .38 .46]);
reset = @start;
    function g = row(widths)
        g = uigridlayout(layout,[1 numel(widths)],'ColumnWidth',widths,'ColumnSpacing',3,...
            'Padding',[0 0 0 0],'BackgroundColor','white');
    end
    function b = button(label,tag,fn)
        b = uibutton(actions,'Text',label,'Tag',tag,'FontSize',12,'ButtonPushedFcn',@(~,~)fn());
    end
    function details(~,~)
        openHistory(name);
    end
    function start(e)
        if isequal(root,e.ID), return; end
        root = e.ID; stack = {};
        loadRow(e.Name,1,'',1);
    end
    function loadRow(target,r,metric,p)
        name = string(target); e = w.get(name); n = height(e.Variable.Data);
        cursor.Value = 1; cursor.Limits = [1 max(n,1)]; cursor.Value = r; cursor.Enable = n>0;
        step.Enable = ~e.Original;
        stat.Items = {'Parent links'}; stat.Enable = 'off';
        if ~e.Original && strcmp(e.Provenance.Operator,'Aggregate')
            stat.Items = cellfun(@(x)char(x.Name),e.Provenance.Parameters.Expressions,'UniformOutput',false);
            stat.Enable = 'on';
            if ~isempty(metric), stat.Value = metric; else, stat.Value = stat.Items{1}; end
        end
        show(p);
    end
    function turn(delta)
        show(page+delta);
    end
    function show(p)
        page = p; picked = []; follow.Enable = 'off'; back.Enable = ~isempty(stack);
        try
            [t,n,msg] = vizseekwb.tracePage(w,name,cursor.Value,stat.Value,page);
        catch err
            n = 0; t = table(); msg = "Trace unavailable · "+string(err.message);
        end
        context.Value = msg; context.Tooltip = msg;
        links.ColumnName = 'auto'; links.Data = t;
        headers = string(t.Properties.VariableNames);
        if ismember('Code',headers)
            sources = unique(t.Source(~ismissing(t.Source)));
            types = strings(size(sources));
            for j=1:numel(sources)
                src = sources(j);
                if w.has(src) && w.get(src).Original, types(j) = w.get(src).Variable.Type; end
            end
            types(types=="") = [];
            if ~isempty(types) && all(ismember(types,["cevent","cstream"]))
                headers(headers=="Code") = "CategoryID";
            elseif any(ismember(types,["cevent","cstream"]))
                headers(headers=="Code") = "CategoryID / table Code";
            end
        end
        links.ColumnName = cellstr(headers);
        range.Text = sprintf('%d–%d / %d',min(n,50*(page-1)+1),min(n,50*page),n);
        prev.Enable = page>1; next.Enable = n>page*50;
    end
    function choose(~,ev)
        follow.Enable = 'off'; picked = [];
        if isempty(ev.Indices), return; end
        k = ev.Indices(1,1);
        if k>height(links.Data), return; end
        x = links.Data(k,:);
        if isfinite(x.ParentRow) && x.Parent~=name && w.has(x.Parent) && w.get(x.Parent).ID==x.ParentID
            picked = x; follow.Enable = 'on';
        end
    end
    function drill()
        if isempty(picked), return; end
        stack{end+1} = {name,cursor.Value,stat.Value,page};
        loadRow(picked.Parent,picked.ParentRow,'',1);
    end
    function pop()
        state = stack{end}; stack(end) = []; loadRow(state{:});
    end
end



