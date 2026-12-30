function groupInspector(host,w,name,aliases)
% One page of group panels. Local presentation state never enters the session.
entry = w.get(name); g = entry.Variable.Metadata.Workbench.Group;
n = height(entry.Variable.Data);
limit = 4; page = 1; results = []; filtered = false;
closed = false; selected = []; count = 0;
host.Scrollable = 'on'; host.RowHeight = {28,23,110,26,'1x'}; host.RowSpacing = 3;
tools = rowGrid(host,{'1x',51,78,86});
query = uieditfield(tools,'text','Tag','GroupSearch','Placeholder','Key value or #ID',...
    'Tooltip','Search key values or type #3 for group 3. #0 shows excluded records.',...
    'ValueChangedFcn',@(~,~)search());
button(tools,'SearchGroups','Find',@search);
button(tools,'AllGroups','All groups',@reset);
allToggle = button(tools,'ToggleGroups','Collapse all',@toggleAll);
note = uilabel(host,'Tag','Denominator','FontSize',12,'FontColor',[.02 .32 .34]);
summaryHost = rowGrid(host,{'1x'});
nav = rowGrid(host,{'1x',55,55});
status = uilabel(nav,'FontWeight','bold','FontSize',12,'Tag','GroupStatus');
prev = button(nav,'BackGroups','Prev',@()turn(-1));
next = button(nav,'MoreGroups','Next',@()turn(1));
panels = rowGrid(host,{'1x'}); panels.Scrollable = 'on'; panels.RowSpacing = 4;
panels.Padding = [0 0 20 0];
render();
    function reset()
        query.Value = ''; search();
    end
    function search()
        text = strtrim(string(query.Value)); page = 1; closed = false;
        filtered = text~=""; results = [];
        if startsWith(text,"#")
            id = str2double(extractAfter(text,1));
            if isreal(id) && isfinite(id) && id==fix(id) && id<=g.Count && (id>=1 || (id==0 && g.ExcludedRows>0))
                results = id;
            end
        elseif filtered
            % Only key representatives are inspected. Keep matching IDs only.
            keep = false(g.Count,1);
            for start=1:2048:g.Count
                i = start:min(start+2047,g.Count);
                keys = vizseekwb.groupDisplay(entry.Variable.Data(g.First(i),g.Keys),true);
                for key = g.Keys
                    keep(i) = keep(i) | contains(string(keys.(key{1})),text,'IgnoreCase',true);
                end
            end
            results = find(keep);
        end
        render();
    end
    function turn(delta)
        page = page+delta; render();
    end
    function toggleAll()
        closed = ~closed; render();
    end
    function render()
        delete(summaryHost.Children); delete(panels.Children);
        count = g.Count;
        if filtered, count = numel(results); end
        first = (page-1)*limit+1; last = min(count,page*limit);
        selected = (first:last)';
        if filtered, selected = results(selected); end
        if g.ExcludedRows>0 && ~filtered && page==1, selected = [selected;0]; end
        ids = selected(selected~=0);
        [t,~,~] = vizseekwb.groupPage(entry,'Group Summary',0,1,aliases,ids);
        t = vizseekwb.groupDisplay(t);
        prop = matlab.lang.makeUniqueStrings('Proportion',t.Properties.VariableNames(1:end-2));
        t.Properties.VariableNames{end-1} = prop;
        t = movevars(t,2,'After',width(t)-2);
        note.Text = "Group Summary · Proportion uses all "+n+" input records · "+g.ExcludedRows+" excluded";
        note.Tooltip = note.Text+" · missing keys: "+g.Missing+" · #0 = excluded records";
        host.RowHeight{3} = 40+24*max(1,height(t));
        tableView(summaryHost,'GroupSummary',t,aliases);
        status.Text = "Grouped records · "+min(first,count)+"–"+last+" of "+count;
        if isempty(selected), status.Text = "No matching groups"; end
        prev.Enable = page>1; next.Enable = last<count;
        allToggle.Text = 'Collapse all'; if closed, allToggle.Text = 'Expand all'; end
        allToggle.Tooltip = 'Apply to the visible page and subsequently opened pages';
        panels.RowHeight = repmat({28},1,max(1,2*numel(selected)));
        for j=1:numel(selected), section(selected(j),2*j-1); end
    end
    function section(id,index)
        current = 1; open = ~closed;
        if id==0
            total = g.ExcludedRows; title = "Excluded · missing key";
        else
            total = g.Sizes(id);
            keyRow = vizseekwb.groupDisplay(entry.Variable.Data(g.First(id),g.Keys),true);
            pieces = strings(1,numel(g.Keys));
            for z=1:numel(g.Keys)
                key = g.Keys{z};
                pieces(z) = vizseekwb.fieldLabels(key,aliases)+" = "+string(keyRow.(key));
            end
            title = "#"+id+"   "+strjoin(pieces," · ");
        end
        if total==1, title = title+" — 1 record";
        else, title = title+" — "+total+" records"; end
        widths = {'1x'}; if total>50, widths = {'1x',40,46,46}; end
        head = rowGrid(panels,widths); head.Layout.Row = index;
        tag = num2str(id);
        toggle = button(head,['ToggleGroup' tag],'',@flip);
        toggle.HorizontalAlignment = 'left'; toggle.Tooltip = title;
        toggle.FontWeight = 'bold'; toggle.FontColor = [.02 .32 .34]; toggle.BackgroundColor = [.90 .96 .96];
        if total>50
            marker = uilabel(head,'FontSize',11);
            back = button(head,['PrevRecords' tag],'Prev',@()shift(-1));
            more = button(head,['NextRecords' tag],'Next',@()shift(1));
        end
        body = rowGrid(panels,{'1x'}); body.Layout.Row = index+1;
        fill();
        function flip()
            open = ~open; fill();
        end
        function shift(delta)
            current = current+delta; fill();
        end
        function fill()
            delete(body.Children); body.Visible = open;
            if total>50
                marker.Text = current+"/"+string(ceil(total/50));
                back.Enable = open && current>1; more.Enable = open && current*50<total;
            end
            if ~open
                toggle.Text = "+  "+title; panels.RowHeight{index+1} = 0; return
            end
            toggle.Text = "−  "+title;
            t = vizseekwb.groupPage(entry,'Grouped View',id,current,aliases);
            panels.RowHeight{index+1} = min(210,40+24*height(t));
            tableView(body,['GroupRecords' tag],vizseekwb.groupDisplay(t),aliases);
        end
    end
end

function layout = rowGrid(parent,widths)
layout = uigridlayout(parent,[1 numel(widths)],'ColumnWidth',widths,'RowHeight',{'1x'},...
    'ColumnSpacing',4,'Padding',[0 0 0 0],'BackgroundColor',[1 1 1]);
end
function h = button(parent,tag,text,fn)
h = uibutton(parent,'Tag',tag,'Text',text,'FontSize',12,'ButtonPushedFcn',@(~,~)fn());
end
function tableView(parent,tag,t,aliases)
uitable(parent,'Tag',tag,'ColumnName',cellstr(vizseekwb.fieldLabels(t.Properties.VariableNames,aliases)),...
    'Data',t,'ColumnEditable',false,'RowName',[],'FontSize',12,...
    'BackgroundColor',[1 1 1;.96 .98 .99]);
end
