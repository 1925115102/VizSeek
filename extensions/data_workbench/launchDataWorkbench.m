function fig = launchDataWorkbench(dataset)
% Synthetic sessions only. Optional "empty" and "large" exercise edge cases.
if nargin==0, dataset = "demo"; end
w = vizseekwb.VariableWorkspace;
switch string(dataset)
    case "demo"
        session = vizseekwb.AnalysisSession(w,@demoData);
        session.select('ChildEye');
    case "temporal"
        vizseekwb.temporalDemo(w);
        session = vizseekwb.AnalysisSession(w);
        session.select('ParentNaming');
    case "units"
        w.registerOriginal('UnitEvents',vizseekwb.DataAdapter('cont',[0 0;1 0;2 0;3 1;4 NaN], ...
            struct('SubjectID',[1;1;1;2;2])));
        edge = table([1;1;2;2;NaN],[NaN;NaN;0;1;1],[0;1;-1;2;NaN],...
            'VariableNames',{'Key','Value','Weight'});
        w.registerOriginal('EdgeCases',vizseekwb.DataAdapter('table',edge));
        w.registerOriginal('EmptyRows',vizseekwb.DataAdapter('table',edge([],:)));
        session = vizseekwb.AnalysisSession(w);
        session.select('UnitEvents');
    case "audit"
        v = vizseekwb.DataAdapter('cevent',[0 2 1;0 2 1;1 3 2;4 3 NaN;5 5 2;NaN 7 3;8 9 1],...
            struct('SubjectID',[1;1;1;1;1;1;NaN],'TrialID',1));
        w.registerOriginal('AuditEvents',v);
        session = vizseekwb.AnalysisSession(w);
    case "large"
        t = (0:999999)';
        w.registerOriginal('Demo_Million',vizseekwb.DataAdapter('cont',[t t]));
        session = vizseekwb.AnalysisSession(w);
    case "empty"
        session = vizseekwb.AnalysisSession(w);
    otherwise
        error('VizSeek:Parameters','Expected demo, temporal, units, audit, large or empty.');
end
engine = session.Engine;
catalog = vizseekwb.operatorRegistry();
items = session.list();
selected = session.Active;
revision = [];
reader = []; blocked = ""; 

navy = [0.074 0.149 0.235];
teal = [0.02 0.42 0.42];
muted = [0.32 0.39 0.47];
paper = [1 1 1];
mist = [.944 .957 .973];
screen = get(groot,'ScreenSize');
sz = min([1440 900],max([850 590],screen(3:4)-[80 110]));
fig = uifigure('Name','VizSeek  |  Data Workbench','Visible','off', ...
    'Position',[max([1 35],floor((screen(3:4)-sz)/2)) sz], ...
    'Color',mist,'Tag','VizSeekDataWorkbench');
try
    root = grid(fig,{54,'1x'},{'1x'},0,0);
    root.BackgroundColor = mist;
    header = grid(root,{'1x'},{94,200,'1x',78,78,165},16,4);
    header.Padding = [18 0 18 0];
    header.BackgroundColor = navy;
    label(header,'VizSeek',21,[.38 .88 .81],true);
    label(header,'Data Workbench',18,paper,true);
    label(header,'',12,paper,false);
    actions = grid(header,{9,30,9},{'1x','1x'},0,3);
    actions.Layout.Column = [4 5]; actions.BackgroundColor = navy;
    undoBtn = uibutton(actions,'Text','Undo','Tag','Undo','ButtonPushedFcn',@(~,~)navigate(-1));
    undoBtn.Layout.Row = 2; undoBtn.Layout.Column = 1;
    redoBtn = uibutton(actions,'Text','Redo','Tag','Redo','ButtonPushedFcn',@(~,~)navigate(1));
    redoBtn.Layout.Row = 2; redoBtn.Layout.Column = 2;
    badge = label(header,'SYNTHETIC DEMO',12,[.60 .92 .87],true);
    badge.Layout.Column = 6; badge.HorizontalAlignment = 'right';
    tabs = uitabgroup(root,'Tag','Navigation');
    ops = uitab(tabs,'Title','Operations','BackgroundColor',mist);
    for title = ["Data Audit","EDA","Statistics","History"]
        tab = uitab(tabs,'Title',title,'BackgroundColor',mist);
        if title=="History", historyTab = tab; continue; end
        if title=="Data Audit", auditTab = tab; continue; end
        blank = grid(tab,{'1x',42,26,'1x'},{'1x'},12,2);
        blank.BackgroundColor = mist;
        h = label(blank,title,24,navy,true); h.Layout.Row = 2; h.HorizontalAlignment = 'center';
        h = label(blank,'Reserved for a future release',14,muted,false);
        h.Layout.Row = 3; h.HorizontalAlignment = 'center';
    end
    inspection = vizseekwb.inspectionUI(tabs,historyTab,auditTab,session,@historyRevise);
    body = grid(ops,{'1x',146},{234,'1x',365},10,10);
    body.BackgroundColor = mist;
    body.Scrollable = 'on';
    left = card(body,1,1);
    lg = grid(left,{26,30,'1x',22,28},{'1x'},10,8);
    label(lg,'Workspace',16,navy,true);
    search = uieditfield(lg,'text','Placeholder','Search variables','Tag','Search', ...
        'ValueChangingFcn',@(~,ev)populate(ev.Value),'ValueChangedFcn',@(s,~)populate(s.Value));
    tree = uitree(lg,'FontSize',12,'Tag','WorkspaceTree','SelectionChangedFcn',@chooseNode);
    count = label(lg,'',12,muted,false);
    removeBtn = uibutton(lg,'Text','Delete derived variable','Tag','Delete','ButtonPushedFcn',@(~,~)removeSelected());
    center = card(body,1,2);
    cg = grid(center,{26,19,18,'1x',29},{'1x'},10,5);
    heading = label(cg,'',17,navy,true);
    sub = label(cg,'',12,muted,false);
    context = label(cg,'',12,teal,false);
    views = uitabgroup(cg,'Tag','PreviewTabs');
    tableTab = uitab(views,'Title','Table');
    tg = grid(tableTab,{0,0,'1x'},{'1x'},0,0);
    strip = grid(tg,{'1x'},{'1x',82,82},0,4);
    viewKind = uidropdown(strip,'Tag','GroupView','Items',{'Original Order','Grouped View','Group Summary'},...
        'ValueChangedFcn',@(~,~)groupStart());
    groupLabel = label(strip,'Group ID',12,muted,false);
    groupID = uispinner(strip,'Tag','GroupNumber','Limits',[0 Inf],'Value',1,...
        'RoundFractionalValues','on','ValueChangedFcn',@(~,~)groupStart());
    groupNote = label(tg,'',12,teal,false);
    groupPage = 1; groupTotal = 0; aliases = []; scopeText = "";
    data = makeTable(tg,'Preview');
    groupTable = [];
    meta = inspector('Metadata');
    diag = inspector('Diagnostics');
    tracePanel = uitab(views,'Title','Provenance');
    [prov,trace] = vizseekwb.traceInspector(tracePanel,w,@traceDetails);
    analysis = uitab(views,'Title','Analysis');
    ag = grid(analysis,{86,28,'1x'},{'1x'},5,4);
    overview = uitextarea(ag,'Editable','off','Tag','Overview','FontSize',12);
    tools = grid(ag,{'1x'},{'1x',123,80},0,4);
    metric = uidropdown(tools,'Tag','Metric','ValueChangedFcn',@(~,~)inspect(1));
    label(tools,'Result row (0 = all)',12,muted,false);
    memberRow = uispinner(tools,'Limits',[0 Inf],'RoundFractionalValues','on','Tag','MemberRow',...
        'ValueChangedFcn',@(~,~)inspect(1));
    summary = makeTable(ag,'Analysis');
    inspectPage = 1; inspectTotal = 0;
    sketch = uitab(views,'Title','Schematic');
    ax = uiaxes(grid(sketch,{'1x'},{'1x'},8,0),'Tag','Schematic');
    views.SelectionChangedFcn = @(~,~)showView();
    pager = grid(cg,{'1x'},{'1x',68,42,48,48,42},0,3);
    range = label(pager,'',12,muted,false);
    sizes = uidropdown(pager,'Items',{'50','100','500','1000'},'Tag','PageSize', ...
        'Tooltip','Rows per page','ValueChangedFcn',@(~,~)newSize());
    startBtn = uibutton(pager,'Text','First','Tag','First','ButtonPushedFcn',@(~,~)turnPage(-Inf));
    prev = uibutton(pager,'Text','Prev','Tag','Previous','ButtonPushedFcn',@(~,~)turnPage(-1));
    next = uibutton(pager,'Text','Next','Tag','Next','ButtonPushedFcn',@(~,~)turnPage(1));
    endBtn = uibutton(pager,'Text','Last','Tag','Last','ButtonPushedFcn',@(~,~)turnPage(Inf));
    right = card(body,1,3);
    rg = grid(right,{22,15,26,15,26,15,26,28,24,'1x',16,27,31,16,73},{'1x'},8,3);
    rg.Scrollable = 'on';
    label(rg,'Operator',16,navy,true);
    label(rg,'Operation',12,muted,true);
    op = uidropdown(rg,'Items',cellstr([catalog.Name]),'Tag','Operator','ValueChangedFcn',@(~,~)changeOp());
    label(rg,'Mode',12,muted,true);
    mode = uidropdown(rg,'Tag','Mode','ValueChangedFcn',@(~,~)changeMode());
    label(rg,'Inputs',12,muted,true);
    first = uidropdown(rg,'Tag','Input1','ValueChangedFcn',@(src,~)selectName(src.Value));
    second = uidropdown(rg,'Tag','Input2','ValueChangedFcn',@(~,~)changeMode());
    section = grid(rg,{'1x'},{'1x',76},0,2);
    paramTitle = label(section,'Parameters',12,muted,true);
    uibutton(section,'Text','Reset','Tag','Reset','ButtonPushedFcn',@(~,~)changeMode());
    editor = grid(rg,{'1x'},{'1x'},0,0);
    label(rg,'Output name',12,muted,true);
    output = uieditfield(rg,'text','Value','demo_result','Tag','Output','ValueChangedFcn',@(~,~)command());
    executeBtn = uibutton(rg,'Text','Execute','Enable','off','Tag','Execute','FontWeight','bold', ...
        'BackgroundColor',teal,'FontColor',paper,'ButtonPushedFcn',@(~,~)executeNow());
    tabsInfo = uitabgroup(rg,'Tag','ResultTabs');
    tabsInfo.Layout.Row = [14 15];
    whyTab = uitab(tabsInfo,'Title','Expected Result');
    technicalTab = uitab(tabsInfo,'Title','Command Preview');
    expected = uitextarea(grid(whyTab,{'1x'},{'1x'},0,0),'Tag','Expected','Editable','off',...
        'BackgroundColor',[.94 .98 .97],'FontSize',12);
    preview = uitextarea(grid(technicalTab,{'1x'},{'1x'},0,0),'Editable','off','FontName','Consolas','FontSize',11,'Tag','Command');
    bottom = card(body,2,[1 3]);
    bg = grid(bottom,{22,'1x'},{'1x',274},10,6);
    bar = grid(bg,{'1x'},{'1x',113,165},0,4);
    label(bar,'Recent operations   /   newest first',14,navy,true);
    inspectID = [];
    uibutton(bar,'Text','Inspect step','Tag','InspectStep','ButtonPushedFcn',@(~,~)inspectRecent());
    reviseBtn = uibutton(bar,'Text','Revise','Enable','off','Tag','Revise','ButtonPushedFcn',@(~,~)revise());
    status = label(bg,'Ready',13,teal,true);
    log = makeTable(bg,'History');
    log.ColumnName = {'Step','Operation','Mode','Output','Status'};
    log.ColumnWidth = {54,100,100,'auto',103};
    log.CellSelectionCallback = @pickRecord;
    note = uitextarea(bg,'Editable','off','Tag','StatusSummary','FontSize',12,'FontColor',muted);
    op.Value = 'Mutate';
    first.Items = cellstr(items.Name);
    second.Items = cellstr(items.Name);
    changeOp();
    mode.Value = 'duration';
    changeMode();
    refresh('Ready','Synthetic data only. Select a result or history row to revise.');
    fig.AutoResizeChildren = 'off';
    fig.SizeChangedFcn = @(~,~)resizeBody();
    resizeBody();
    fig.Visible = 'on';
    drawnow
catch err
    if isvalid(fig), delete(fig); end
    rethrow(err)
end

    function resizeBody()
        widthPx = fig.Position(3);
        if widthPx<1220
            body.ColumnWidth = {206,'1x',323};
        else
            body.ColumnWidth = {234,'1x',365};
        end
        if widthPx<960, body.ColumnWidth = {202,420,323}; end
        if fig.Position(4)<820
            rg.RowHeight{10} = 128;
            rg.RowHeight{1} = 0;
            rg.RowHeight{15} = 58;
        else
            rg.RowHeight{10} = '1x';
            rg.RowHeight{1} = 22;
            rg.RowHeight{15} = 73;
        end
        if fig.Position(4)<735
            body.RowHeight = {460,132};
        else
            body.RowHeight = {'1x',146};
        end
    end

    function t = inspector(title)
        panel = uitab(views,'Title',title);
        layout = grid(panel,{'1x'},{'1x'},0,0);
        t = makeTable(layout,title);
        t.ColumnName = {'Field','Value'};
        t.ColumnWidth = {154,'auto'};
    end

    function populate(query)
        delete(tree.Children);
        roots = ["Original Variables","Derived Variables","Summary Tables","Window Registries"];
        shown = 0;
        for k=1:4
            ids = find(items.Section==k & contains(items.Name,string(query),'IgnoreCase',true));
            node = uitreenode(tree,'Text',sprintf('%s (%d)',roots(k),numel(ids)));
            for idx=ids(:)'
                leaf = uitreenode(node,'Text',items.Name(idx),'NodeData',items.Name(idx));
                if items.Name(idx)==selected, tree.SelectedNodes = leaf; end
            end
            shown = shown+numel(ids);
        end
        expand(tree);
        count.Text = sprintf('%d of %d demo variables',shown,height(items));
        if shown==0, count.Text = 'No matching variables'; end
    end

    function chooseNode(~,ev)
        nodes = ev.SelectedNodes;
        if isempty(nodes) || isempty(nodes(1).NodeData), return; end
        selectName(nodes(1).NodeData);
    end

    function selectName(name)
        session.select(name);

        refresh('Selected',char(session.Active));
    end

    function refresh(title,message)
        [back,forward] = session.available();
        items = session.list(); selected = session.Active;
        undoBtn.Enable = enabled(back); redoBtn.Enable = enabled(forward);
        sizes.Value = num2str(session.PageSize);
        search.Value = '';
        populate('');
        log.Data = session.recent(20);
        revision = [];
        inspectID = []; setRevision([]);
        status.Text = title; status.FontColor = teal;
        note.Value = message;
        first.Items = cellstr(items.Name);
        second.Items = cellstr(items.Name);
        if selected==""
            heading.Text = 'Workspace is empty';
            sub.Text = 'Launch the demo to explore synthetic data.';
            removeBtn.Enable = 'off'; executeBtn.Enable = 'off';
            first.Enable = 'off'; second.Enable = 'off';
            count.Text = 'No variables';
            showView();
            return
        end
        first.Value = char(selected);
        if w.has('Demo_Intervals'), second.Value = 'Demo_Intervals'; end
        entry = w.get(selected);
        row = items(items.ID==entry.ID,:);

        heading.Text = selected;
        sub.Text = sprintf('%s    /    %s    /    %d rows    /    %d columns', ...
            origin(row.Original),row.Type,row.Rows,width(entry.Variable.Data));
        aliases = vizseekwb.categoryAliases(w,entry);
        ctx = analysisContext(entry);
        hasGroup = ~isempty(ctx.Keys);
        strip.Visible = hasGroup; groupNote.Visible = hasGroup;
        tg.RowHeight = {32*hasGroup,24*hasGroup,'1x'};
        viewKind.Value = 'Original Order'; groupPage = 1;
        if hasGroup
            gg = entry.Variable.Metadata.Workbench.Group;
            groupID.Limits = [0 Inf]; groupID.Value = min(1,gg.Count);
            groupID.Limits = [double(gg.ExcludedRows==0 && gg.Count>0) max(1,gg.Count)];
        end
        context.Text = ctx.Status+"   ·   "+identitySummary(entry.Variable);
        context.Tooltip = context.Text;
        inspectPage = 1; memberRow.Value = 0;
        metric.Items = {'Group sizes'}; metric.Enable = 'off'; memberRow.Enable = 'off';
        if ~entry.Original && ismember(entry.Provenance.Operator,{'Slice','Sequence','Match'})
            switch entry.Provenance.Operator
                case 'Slice', metric.Items = {'Windows','Window links'};
                case 'Sequence', metric.Items = {'Sequence links'};
                case 'Match'
                    if strcmp(entry.Provenance.Mode,'registry')
                        metric.Items = {'Registry in Table'};
                    else
                        metric.Items = {'Match links','Anchors'};
                    end
            end
            metric.Value = metric.Items{1}; metric.Enable = 'on';
        end
        if ~entry.Original && strcmp(entry.Provenance.Operator,'Aggregate')
            expr = entry.Provenance.Parameters.Expressions;
            metric.Items = cellfun(@(x)char(x.Name),expr,'UniformOutput',false);
            metric.Value = metric.Items{1}; metric.Enable = 'on'; memberRow.Enable = 'on';
            memberRow.Limits = [0 max(1,row.Rows)];
        end
        removeBtn.Enable = enabled(~entry.Original);
        if ~entry.Original
            setRevision(find(strcmp({engine.History.Output},entry.Name) & ...
                strcmp({engine.History.Status},'succeeded'),1,'last'));
        end
        changeMode();
        showView();
        inspection.refresh();
    end

    function setRevision(id)
        inspectID = id;
        revision = [];
        reviseBtn.Text = 'Revise'; reviseBtn.Enable = 'off';
        if isempty(id), return; end
        r = engine.History(id);
        if ~strcmp(r.Status,'succeeded'), return; end
        req = r.Request;
        if any([catalog.Name]==string(req.Operator))
            revision = id;
            reviseBtn.Enable = 'on'; reviseBtn.Text = sprintf('Revise step %d',id);
        end
    end

    function pickRecord(~,ev)
        if isempty(ev.Indices), return; end
        id = log.Data{ev.Indices(1,1),1};
        setRevision(id);
        rec = engine.History(id);
        status.Text = sprintf('Step %d   /   %s',id,rec.Status);
        if strcmp(rec.Status,'failed')
            note.Value = rec.Message;
        else
            note.Value = sprintf('%s / %s   →   %s',rec.Request.Operator,rec.Request.Mode,rec.Output);
        end
    end

    function removeSelected()
        try
            refs = session.deletion(selected);
            question = sprintf('Delete %s? This removes %d navigation step(s). History is retained.',selected,refs);
            answer = uiconfirm(fig,question,'Delete derived variable','Options',{'Delete','Cancel'}, ...
                'DefaultOption',2,'CancelOption',2);
            if strcmp(answer,'Delete')
                session.remove(selected,true);
                refresh('Deleted','Result removed. Execution history retained.');
            end
        catch err
            failure(err)
        end
    end

    function navigate(direction)
        try
            if direction<0
                cfg = session.undo();
                refresh('Undone','Result preserved. Edit parameters or redo.');
                restore(cfg);
                setRevision(sessionStep(cfg.Output));
            else
                session.redo();
                refresh('Redone','Existing result restored. No recomputation.');
                % Continue from the restored result. Revise reopens its input.
            end
        catch err
            failure(err)
        end
    end

    function id = sessionStep(name)
        id = find(strcmp({engine.History.Output},name) & strcmp({engine.History.Status},'succeeded'),1,'last');
    end

    function traceDetails(name)
        inspection.open(sessionStep(name));
    end

    function inspectRecent()
        inspection.open(inspectID);
    end

    function historyRevise(id)
        tabs.SelectedTab = ops;
        setRevision(id); revise();
    end

    function revise()
        try
            sourceStep = revision;
            cfg = session.revise(sourceStep);
            refresh('Revising',sprintf('Original result: %s. Execute to create a new result.',cfg.Output));
            restore(cfg);
            setRevision(sourceStep);
        catch err
            failure(err)
        end
    end

    function restore(cfg)
        op.Value = cfg.Operator;
        changeOp();
        mode.Value = cfg.Mode;
        if numel(cfg.Parents)==2, second.Value = cfg.Parents{2}; end
        changeMode(cfg.Parameters);
        output.Value = char(cfg.Suggestion);
        command();
    end

    function failure(err)
        status.Text = 'Action failed'; status.FontColor = [.70 .19 .15];
        detail = vizseekwb.describeError(err);
        note.Value = [detail.Detail;detail.Hint];
        log.Data = session.recent(20);
    end

    function executeNow()
        if strcmp(executeBtn.Enable,'off'), return; end
        executeBtn.Enable = 'off';
        status.Text = 'Running'; drawnow nocallbacks
        last = numel(engine.History);
        try
            p = reader();
            assert(~w.has(output.Value),'VizSeek:Duplicate','Choose an unused output name.');
            parents = string(first.Value);
            if strcmp(second.Visible,'on'), parents(2) = string(second.Value); end
            stopwatch = tic;
            [entry,report] = session.execute(op.Value,mode.Value,parents,p,output.Value);
            inspection.time(report.SequenceNumber,toc(stopwatch));
        catch err
            if numel(engine.History)>last
                inspectID = last+1;
                inspection.time(inspectID,toc(stopwatch));
            end
            failure(err)
            command();
            return
        end
        views.SelectedTab = tableTab;
        h = report.Diagnostics.Handler;
        if isfield(h,'LeftRows')
            refresh('Succeeded',sprintf('%s\n%d left · %d right · %d candidates\n%d selected · %d unmatched anchors', ...
                entry.Name,h.LeftRows,h.RightRows,h.CandidatePairs,h.SelectedPairs,h.UnmatchedAnchors));
            return
        end
        refresh('Succeeded',sprintf('%s\n%d input rows   /   %d output rows\nStep %d saved. Undo keeps the result.', ...
            entry.Name,h.InputRows,h.OutputRows,report.SequenceNumber));
        if strcmp(report.Request.Mode,'by')
            viewKind.Value = 'Group Summary'; groupStart();
        end
        if isfield(h,'Condition')
            d = h.Condition;
            note.Value = [string(entry.Name);sprintf('True %d   /   False %d   /   Unknown %d',d.TrueRows,d.FalseRows,d.UnknownRows)];
        end
        if isfield(h,'Statistics')
            note.Value = [string(entry.Name);sprintf('%d input → %d summary rows',h.InputRows,h.OutputRows); ...
                "Analysis tab · counts and source rows"];
        elseif isfield(h,'Group')
            note.Value = [string(entry.Name);sprintf('%d groups · %d excluded · %d missing keys',h.Group.Count,h.Group.ExcludedRows,h.Group.MissingRows)];
        elseif isfield(h,'GroupCleared')
            note.Value = 'Grouping removed because a key was dropped.';
        end
        if strcmp(report.Request.Mode,'duration')
            op.Value = 'Filter'; changeOp();
        end
    end

    function newSize()
        session.preview(1,str2double(sizes.Value));
        showView();
    end

    function inspect(page)
        inspectPage = page; showView();
    end

    function groupStart()
        groupPage = 1; showView();
    end
    function turnPage(delta)
        if views.SelectedTab==tableTab && ~strcmp(viewKind.Value,'Original Order')
            groupPage = max(1,min(ceil(groupTotal/50),groupPage+delta)); showView(); return
        end
        if views.SelectedTab==analysis
            inspect(max(1,min(ceil(inspectTotal/50),inspectPage+delta)));
            return
        end
        target = session.Page+delta;
        if delta==Inf, target = realmax; elseif delta==-Inf, target = 1; end
        session.preview(target);
        showView();
    end

    function showView()
        range.Text = '';
        for button = [prev next startBtn endBtn], button.Enable = 'off'; end
        if selected=="", return; end
        entry = w.get(selected);
        v = entry.Variable;
        total = height(v.Data);
        sizes.Enable = enabled(views.SelectedTab~=analysis);
        switch views.SelectedTab.Title
            case 'Schematic'
                command();
            case 'Analysis'
                h = struct();
                if strcmp(metric.Enable,'on'), h = engine.History(sessionStep(selected)).Diagnostics.Handler; end
                if ~entry.Original && ismember(entry.Provenance.Operator,{'Slice','Sequence','Match'})
                    if strcmp(metric.Value,'Registry in Table')
                        inspectTotal = total;
                        i = (inspectPage-1)*50+1:min(inspectPage*50,total);
                        t = v.Data(i,:); lines = "Window registry · see Table for source fields";
                    else
                        [t,lines,inspectTotal] = vizseekwb.temporalPage(entry,h,metric.Value,inspectPage);
                    end
                else
                    [t,lines,inspectTotal] = vizseekwb.analysisPage(entry,h,metric.Value,memberRow.Value,inspectPage);
                end
                if isfield(v.Metadata,'Workbench') && isfield(v.Metadata.Workbench,'Group')
                    ctx = analysisContext(entry); lines(1) = ctx.Status;
                end
                overview.Value = lines;
                % R2024b can keep rendered headers after a schema change.
                if ~isequal(string(summary.ColumnName(:)),string(t.Properties.VariableNames(:)))
                    delete(summary);
                    summary = makeTable(ag,'Analysis');
                    summary.Layout.Row = 3;
                    summary.ColumnName = t.Properties.VariableNames;
                end
                summary.Data = t;
                summary.ColumnName = cellstr(vizseekwb.fieldLabels(t.Properties.VariableNames,aliases));
                range.Text = sprintf('%d–%d / %d',min(inspectTotal,(inspectPage-1)*50+1),min(inspectPage*50,inspectTotal),inspectTotal);
                if inspectPage>1, prev.Enable = 'on'; startBtn.Enable = 'on'; end
                if inspectPage*50<inspectTotal, next.Enable = 'on'; endBtn.Enable = 'on'; end
            case 'Table'
                if ~isempty(groupTable) && isvalid(groupTable), delete(groupTable); end
                inspecting = ~strcmp(viewKind.Value,'Original Order');
                data.Visible = ~inspecting;
                groupID.Visible = strcmp(viewKind.Value,'Grouped View'); groupLabel.Visible = groupID.Visible;
                groupNote.Text = 'Stored order · grouping does not move rows'; groupNote.Tooltip = groupNote.Text;
                if inspecting
                    [chunk,groupTotal,txt] = vizseekwb.groupPage(entry,viewKind.Value,groupID.Value,groupPage,aliases);
                    groupTable = makeTable(tg,'GroupRecords');
                    groupTable.Layout.Row = 3; groupTable.Layout.Column = 1;
                    groupTable.ColumnName = cellstr(vizseekwb.fieldLabels(chunk.Properties.VariableNames,aliases));
                    groupTable.Data = chunk;
                    groupNote.Text = txt; groupNote.Tooltip = txt; sizes.Enable = 'off';
                    range.Text = sprintf('%d–%d / %d',min(groupTotal,(groupPage-1)*50+1),min(groupPage*50,groupTotal),groupTotal);
                    prev.Enable = groupPage>1; startBtn.Enable = prev.Enable;
                    next.Enable = groupPage*50<groupTotal; endBtn.Enable = next.Enable;
                    return
                end
                [chunk,total] = session.preview();
                lo = (session.Page-1)*session.PageSize+1;
                hi = min(session.Page*session.PageSize,total);

                data.ColumnName = 'auto';
                data.Data = chunk;
                data.ColumnName = cellstr(vizseekwb.fieldLabels(chunk.Properties.VariableNames,aliases));
                range.Text = sprintf('%d–%d / %d',min(lo,total),hi,total);
                if lo>1, prev.Enable = 'on'; startBtn.Enable = 'on'; end
                if hi<total, next.Enable = 'on'; endBtn.Enable = 'on'; end
            case 'Metadata'
                meta.Data = [{'Name',char(selected);'Workspace ID',entry.ID;'Type',v.Type; ...
                    'Rows',total;'Columns',width(v.Data)};brief(v.Metadata)];
                if ~isempty(aliases), meta.Data = [meta.Data;cellstr(aliases)]; end
            case 'Diagnostics'
                rows = brief(v.Diagnostics);
                if ~entry.Original
                    idx = sessionStep(entry.Name);
                    if ~isempty(idx)
                        h = engine.History(idx).Diagnostics.Handler;
                        rows = [rows;brief(h)];
                        if isfield(h,'Condition'), rows = [brief(h.Condition);rows]; end
                    end
                end
                if ~isempty(aliases), rows = [rows;cellstr(aliases)]; end
                diag.Data = rows;
            case 'Provenance'
                rows = {'Origin',origin(entry.Original);'Workspace ID',entry.ID};
                if ~entry.Original
                    ref = v.Metadata.Workbench;
                    rows = [rows;{'Operator',entry.Provenance.Operator;'Mode',entry.Provenance.Mode; ...
                        'Inputs',strjoin(entry.Provenance.Parents,', ')};brief(ref)];
                end
                if ~entry.Original && strcmp(entry.Provenance.Operator,'Filter')
                    c = entry.Provenance.Parameters.Condition;
                    if isempty(aliases), phrase = vizseekwb.editorPreview(c); else, phrase = vizseekwb.ruleText(c,aliases); end
                    if ~contains(string(phrase),'CategoryID'), phrase = vizseekwb.editorPreview(c); end
                    rows = [{'Condition',char(phrase)};rows];
                end
                prov.Data = rows;
                trace(entry);
        end
    end

    function changeOp()
        item = catalog([catalog.Name]==string(op.Value));
        ids = cellstr([item.Modes.Name]);
        mode.ItemsData = []; mode.Items = ids;
        if strcmp(op.Value,'Group')
            mode.Items = {'Group by columns','Remove grouping'};
        elseif strcmp(op.Value,'Filter')
            mode.Items = {'Keep matching rows'};
        elseif strcmp(op.Value,'Sequence')
            mode.Items = {'Previous event','Next event','Adjacent event pairs','Time gap between events','Category transitions','Consecutive runs'};
        end
        mode.ItemsData = ids; mode.Value = ids{1};
        changeMode();
    end

    function changeMode(prior)
        if nargin==0, prior = []; end
        item = catalog([catalog.Name]==string(op.Value));
        spec = item.Modes([item.Modes.Name]==string(mode.Value));
        if spec.InputCount==2
            second.Visible = 'on'; rg.RowHeight{8} = 28;
        else
            second.Visible = 'off'; rg.RowHeight{8} = 0;
        end
        reader = []; blocked = "";
        delete(editor.Children);
        paramTitle.Text = 'Parameters';
        if selected~=""
            output.Value = char(session.suggest(selected+"_"+string(mode.Value)));
            try
                schema = w.get(selected).Variable.Data([],:);
                scopeText = "";
                if ~isempty(prior)
                    [prior,converted] = vizseekwb.restoreParameters(op.Value,prior);
                    if converted
                        note.Value = [string(note.Value(:));"Equivalent parameter format restored. See History for original."];
                    end
                end
                if ismember(op.Value,{'Group','Aggregate'})
                    ctx = analysisContext(w.get(selected)); scopeText = ctx.Status;
                    reader = vizseekwb.summaryEditor(editor,spec,schema,@command,prior,ctx);
                elseif ismember(op.Value,{'Slice','Sequence','Match'})
                    L = vizseekwb.temporalSchema(w.get(selected)); R = L;
                    if spec.InputCount==2, R = vizseekwb.temporalSchema(w.get(second.Value)); end
                    L.Aliases = aliases; R.Aliases = vizseekwb.categoryAliases(w,w.get(R.EntryName));
                    ctx = analysisContext(w.get(selected));
                    scopeText = L.Scope;
                    if ~isempty(ctx.Keys), scopeText = scopeText+" · "+ctx.Status; end
                    L.Scope = scopeText;
                    reader = vizseekwb.temporalEditor(editor,op.Value,spec,L,R,@command,prior);
                else
                    reader = vizseekwb.parameterEditor(editor,spec,schema,@command,prior,aliases);
                end
            catch err
                blocked = string(err.message);
                if ~isempty(prior)
                    blocked = "Unsupported history · "+blocked;
                    delete(editor.Children); note.Value = blocked;
                end
            end
        end
        command();
    end

    function command()
        executeBtn.Enable = 'off';
        executeBtn.Text = 'Execute'; expected.Value = 'Select an input.';
        if views.SelectedTab==sketch, cla(ax); ax.Title.String = 'No complete temporal configuration'; end
        titleLine = string(op.Value)+" / "+string(mode.Value);
        if selected=="", preview.Value = 'Select a variable.'; return; end
        inputs = string(first.Value);
        if strcmp(second.Visible,'on'), inputs = inputs+", "+string(second.Value); end
        headerLine = titleLine+" · "+inputs+" → "+string(output.Value);
        if isempty(reader)
            executeBtn.Text = 'Unavailable'; expected.Value = blocked;
            preview.Value = [headerLine;"Preview only "+blocked]; return
        end
        try
            q = reader();
            vizseekwb.DataAdapter.name(output.Value);
            assert(~w.has(output.Value),'Choose an unused output name.');
            if views.SelectedTab==sketch, vizseekwb.schematic(ax,op.Value,mode.Value,q,scopeText,aliases); end
            if isempty(fieldnames(q)) && strcmp(mode.Value,'registry')
                details = "Materialize all Slice requests";
            elseif isfield(q,'Expressions')
                ctx = analysisContext(w.get(selected));
                details = strings(numel(q.Expressions)+1,1);
                details(1) = ctx.Status;
                for j=1:numel(q.Expressions)
                    a = q.Expressions{j};
                    details(j+1) = j+". "+vizseekwb.editorPreview(a)+" · "+vizseekwb.statPolicy(a.Method);
                end
            elseif strcmp(mode.Value,'ungroup')
                details = "Clear grouping · preserve rows";
            else
                details = vizseekwb.editorPreview(q);
            end
            switch mode.Value
                case 'duration'
                    details = details+" · OffsetSec − OnsetSec (s)";
                case {'add','subtract','multiply','ratio','divide'}
                    signs = struct('add','+','subtract','−','multiply','×','divide','/','ratio','/');
                    details = string(q.Name)+" = "+vizseekwb.editorPreview(q.Left)+" "+...
                        signs.(mode.Value)+" "+vizseekwb.editorPreview(q.Right);
            end
            expected.Value = splitlines(vizseekwb.expectedResult(op.Value,mode.Value,q,aliases,scopeText));
            preview.Value = [headerLine;details];
            if ~isempty(aliases), preview.Value = [string(preview.Value(:));aliases(:,1)+" shown as "+aliases(:,2)]; end
            executeBtn.Enable = 'on';
        catch err
            expected.Value = "Incomplete · "+string(err.message);
            preview.Value = [headerLine;"Incomplete · "+string(err.message)];
        end
    end

    function c = analysisContext(e)
m = e.Variable.Metadata;
c.Keys = {}; c.Aliases = aliases;
c.Status = "Ungrouped · next summary → 1 row";
if isfield(m,'Workbench') && isfield(m.Workbench,'Group')
    g = m.Workbench.Group;
    c.Keys = g.Keys;
    c.Status = g.Count+" groups by "+strjoin(vizseekwb.fieldLabels(g.Keys,aliases),", ")+" · missing policy = "+g.Missing;
end
c.Text = ["Analysis context · "+string(e.Name)+" · "+height(e.Variable.Data)+" rows";c.Status];
end

end

function g = grid(parent,rows,cols,pad,gap)
g = uigridlayout(parent,[numel(rows) numel(cols)],'RowHeight',rows,'ColumnWidth',cols, ...
    'RowSpacing',gap,'ColumnSpacing',gap,'Padding',repmat(pad,1,4),'BackgroundColor',[1 1 1]);
end

function p = card(parent,row,col)
p = uipanel(parent,'BackgroundColor',[1 1 1],'BorderType','line','HighlightColor',[.81 .85 .89]);
p.Layout.Row = row; p.Layout.Column = col;
end

function h = label(parent,txt,sz,color,bold)
h = uilabel(parent,'Text',txt,'FontSize',sz,'FontColor',color);
if bold, h.FontWeight = 'bold'; end
end

function t = makeTable(parent,tag)
t = uitable(parent,'Tag',tag,'ColumnEditable',false,'FontSize',12,'RowName',[], ...
    'BackgroundColor',[1 1 1;.953 .971 .98]);
end

function s = origin(original)
if original, s = 'Original'; else, s = 'Derived'; end
end

function rows = brief(s)
names = fieldnames(s);
rows = cell(numel(names),2);
for k=1:numel(names)
    v = s.(names{k});
    if (isnumeric(v) || islogical(v)) && isscalar(v)
        shown = char(string(v));
    elseif ischar(v) && isrow(v)
        shown = v(1:min(90,end));
    else
        shown = sprintf('%s   [%d x %d]',class(v),size(v,1),size(v,2));
    end
    rows(k,:) = {names{k},shown};
end
end

function demoData(w,g)
onsets = (0:17)';
lengths = repmat([.2;.375;.5;.75;1;1.25],3,1);
w.registerOriginal('ChildEye',vizseekwb.DataAdapter('cevent', ...
    [onsets onsets+lengths repmat([1;2;3],6,1)],struct('SubjectID',1,'TrialID',1,'Source','Synthetic demo')));
m = struct('SubjectID',1,'TrialID',1,'Source','Synthetic demo');
t = (0:239)'/20;
w.registerOriginal('Demo_Signal',vizseekwb.DataAdapter('cont',[t sin(t)],m));
w.registerOriginal('Demo_Labels',vizseekwb.DataAdapter('cstream',[t mod(floor(t),3)+1],m));
w.registerOriginal('Demo_Intervals',vizseekwb.DataAdapter('event',[0 3;4 7;8 11],m));
start = (0:23)'/2;
w.registerOriginal('Demo_GazeEvents',vizseekwb.DataAdapter('cevent', ...
    [start start+repmat([.25;.4;.35],8,1) repmat([1;2;1;3],6,1)],m));
w.registerOriginal('Demo_Codebook',vizseekwb.DataAdapter('table', ...
    table((1:3)',["Circle";"Square";"Triangle"],'VariableNames',{'Code','Label'}),struct('Source','Synthetic demo')));
g.execute('Mutate','duration','Demo_GazeEvents',struct('Name','DurationSec'),'Demo_Durations');
g.execute('Slice','absolute','Demo_Durations',struct('Policy','clip','Bounds',[0 4;4 8;8 12;14 15]),'Demo_Windows');
g.execute('Group','by','Demo_Windows',struct('Keys','WindowID','Missing','error'),'Demo_Grouped');
a = struct('Method','countRows','Name','Count');
g.execute('Aggregate','summary','Demo_Grouped',struct('Expressions',{{a}}),'Demo_Counts');
g.execute('Match','registry','Demo_Windows',struct(),'Demo_Registry');
end

function txt = identitySummary(v)
txt = strings(1,2);
keys = ["SubjectID","TrialID"];
for j=1:2
    key = keys(j);
    txt(j) = "unknown";
    if isfield(v.Metadata,key) && isscalar(v.Metadata.(key))
        txt(j) = string(v.Metadata.(key));
    elseif ismember(key,v.Data.Properties.VariableNames)
        txt(j) = "see column";
    end
end
units = "not declared";
if any(ismember(v.Data.Properties.VariableNames,{'TimeSec','OnsetSec','OffsetSec','DurationSec'}))
    units = "seconds";
end
txt = "Subject "+txt(1)+"    /    Trial "+txt(2)+"    /    Time: "+units;
end

function value = enabled(flag)
if flag, value = 'on'; else, value = 'off'; end
end






















