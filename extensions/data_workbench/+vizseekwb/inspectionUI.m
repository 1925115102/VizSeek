function api = inspectionUI(nav,histTab,auditTab,s,revise)
% Independent read-only cursors. Only the explicit Revise action selects an input.
w = s.Workspace; engine = s.Engine;
times = nan(1,numel(engine.History));
page = 1; step = []; current = []; auditID = []; audit = []; auditPage = 1;
recordPage = 1; more = false;
ink = [.07 .16 .24]; teal = [.02 .41 .41]; gray = [.94 .96 .98];
catalog = vizseekwb.operatorRegistry();
layout = grid(histTab,{34,31,'1x'},{'1x'},12);
top = grid(layout,{'1x'},{182,'1x',160},0);
heading(top,'Execution history');
location = label(top,'');
button(top,'Newest','Latest execution',@latest);
query = grid(layout,{'1x'},{136,134,'1x',126,76},0);
op = uidropdown(query,'Items',[{'All operators'} cellstr([catalog.Name]) {'Workflow'}],'Tag','HistoryOperator','ValueChangedFcn',@(~,~)search());
mode = uieditfield(query,'text','Placeholder','Mode','Tag','HistoryMode','ValueChangedFcn',@(~,~)search());
variable = uieditfield(query,'text','Placeholder','Input or output name','Tag','HistoryVariable','ValueChangedFcn',@(~,~)search());
status = uidropdown(query,'Items',{'All statuses','succeeded','failed'},'Tag','HistoryStatus','ValueChangedFcn',@(~,~)search());
button(query,'ClearFilters','Clear',@reset);
body = grid(layout,{'1x'},{'1x','1.1x'},0);
left = grid(body,{'1x',30,44},{'1x'},6);
ledger = displayTable(left,'Ledger');
ledger.ColumnName = {'Step','Operator','Mode','Execution','State','Output','Inputs','Started UTC','Seconds','Summary'};
ledger.ColumnWidth = {49,87,86,92,76,130,130,161,92,171};
ledger.CellSelectionCallback = @choose;
hp = grid(left,{'1x'},{72,'1x',72},0);
prev = button(hp,'HistoryPrev','Prev',@()turn(-1));
counter = label(hp,''); counter.HorizontalAlignment = 'center';
next = button(hp,'HistoryNext','Next',@()turn(1));
textBox(left,'HistoryHelp',["Execution is permanent within this session. State follows navigation.";"Scroll right for inputs, start time, duration and summary."]);
panel = grid(body,{28,'1x',30,30},{'1x'},6);
title = heading(panel,'Choose a step');
detailTabs = uitabgroup(panel,'Tag','DetailTabs');
overview = uitab(detailTabs,'Title','Overview');
og = grid(overview,{'1x',29,105},{'1x'},7);
summary = textBox(og,'StepInfo',"");
tech = uicheckbox(og,'Text','Show technical error details','Tag','Technical','ValueChangedFcn',@(~,~)technical());
technicalBox = textBox(og,'ErrorDetails',"");
paramTab = uitab(detailTabs,'Title','Parameters');
params = textBox(grid(paramTab,{'1x'},{'1x'},7),'Serialized',"");
params.FontName = 'Consolas';
metricsTab = uitab(detailTabs,'Title','Metrics');
metrics = textBox(grid(metricsTab,{'1x'},{'1x'},7),'StepMetrics',"");
records = uitab(detailTabs,'Title','Records');
rg = grid(records,{29,76,'1x',29},{'1x'},5);
controls = grid(rg,{'1x'},{'1x',90,63},0);
kind = uidropdown(controls,'Tag','RecordKind','ValueChangedFcn',@(~,~)record(1));
label(controls,'Group (0 all)');
group = uispinner(controls,'Tag','RecordGroup','Limits',[0 Inf],'RoundFractionalValues','on','ValueChangedFcn',@(~,~)record(1));
why = textBox(rg,'RecordNotes',"");
data = displayTable(rg,'RecordsTable');
rp = grid(rg,{'1x'},{60,'1x',60},0);
rpBack = button(rp,'RecordPrev','Prev',@()stepRecord(-1));
rpText = label(rp,''); rpText.HorizontalAlignment = 'center';
rpMore = button(rp,'RecordNext','Next',@()stepRecord(1));
detailTabs.SelectionChangedFcn = @(~,~)renderDetail();
links = grid(panel,{'1x'},{'1x',110},0);
input = uidropdown(links,'Tag','StepInput','ValueChangedFcn',@(~,~)enableInput());
inspectIn = button(links,'InspectInput','Inspect input',@openParent);
actions = grid(panel,{'1x'},{'1x','1x','1x'},0);
inspectOut = button(actions,'InspectOutput','Inspect output',@output);
btnMetrics = button(actions,'OpenMetrics','Diagnostics',@diagnose);
btnRevise = button(actions,'ReviseHistory','Revise',@reviseSelected);
btnRevise.BackgroundColor = teal; btnRevise.FontColor = 'white';

ag = grid(auditTab,{33,32,23,'1x',58},{'1x'},12);
heading(ag,'Data Audit   /   read only');
actions = grid(ag,{'1x'},{'1x',153,148},0);
source = uidropdown(actions,'Tag','AuditSource','ValueChangedFcn',@(~,~)describe());
generator = button(actions,'Generator','Generating step',@origin);
run = button(actions,'AuditRun','Run full audit',@scan);
run.BackgroundColor = teal; run.FontColor = 'white';
notice = label(ag,''); notice.Tag = 'AuditStatus';
av = uitabgroup(ag,'Tag','AuditViews','SelectionChangedFcn',@(~,~)auditTurn(1));
findings = uitab(av,'Title','Findings');
columns = uitab(av,'Title','Columns');
raw = uitab(av,'Title','Data preview');
auditTables = cell(1,3); auditRanges = cell(1,3); back = cell(1,3); forward = cell(1,3);
for index=1:3
    pages = [findings columns raw];
    box = grid(pages(index),{'1x',30},{'1x'},6);
    auditTables{index} = displayTable(box,sprintf('Audit%d',index));
    bar = grid(box,{'1x'},{'1x',75,75},0);
    auditRanges{index} = label(bar,'');
    back{index} = button(bar,sprintf('AuditPrev%d',index),'Prev',@()stepAudit(-1));
    forward{index} = button(bar,sprintf('AuditNext%d',index),'Next',@()stepAudit(1));
end
textBox(ag,'AuditHelp',["Review flags in context. Repeated times, overlap or zero durations may be valid. Missing ≠ zero. Unmatched ≠ confirmed nonresponse.";...
    "Groups do not establish independence. Summed duration may include overlap. No data is changed."]);
nav.SelectionChangedFcn = @(~,~)enter();
api = struct('open',@openStep,'time',@saveTime,'refresh',@enter);

    function reviseSelected()
        revise(step);
    end
    function openParent()
        openAudit(current.Parents(input.Value));
    end
    function stepRecord(delta)
        record(recordPage+delta);
    end
    function stepAudit(delta)
        auditTurn(auditPage+delta);
    end
    function saveTime(id,elapsed)
        times(id) = elapsed;
    end
    function enter()
        if nav.SelectedTab==histTab
            if isempty(step), latest(); else, drawPage(step); end
        elseif nav.SelectedTab==auditTab
            openAudit(char(s.Active));
        end
    end
    function latest()
        openStep(numel(engine.History));
    end
    function clearQuery()
        op.Value = 'All operators'; mode.Value = ''; variable.Value = ''; status.Value = 'All statuses';
    end
    function openStep(id)
        if isempty(id), id = numel(engine.History); end
        nav.SelectedTab = histTab; clearQuery(); page = max(1,ceil(id/20));
        drawPage(id);
    end
    function reset()
        clearQuery(); search();
    end
    function search()
        page = 1; drawPage([]);
    end
    function turn(delta)
        page = max(1,page+delta); drawPage([]);
    end
    function drawPage(target)
        filters = [string(op.Value) string(mode.Value) string(variable.Value) string(status.Value)];
        if startsWith(filters(1),"All "), filters(1) = ""; end
        if startsWith(filters(4),"All "), filters(4) = ""; end
        [rows,more] = vizseekwb.historyPage(s,filters,page,times);
        ledger.Data = rows;
        location.Text = "Active  "+s.Active+"   /   "+numel(engine.History)+" executions";
        counter.Text = "Page "+page+"   ·   "+size(rows,1)+" shown";
        prev.Enable = page>1; next.Enable = more;
        if isempty(rows), select([]); return; end
        pos = [];
        if ~isempty(target), pos = find(cell2mat(rows(:,1))==target,1); end
        if isempty(pos), pos = 1; end
        select(pos);
    end
    function choose(~,ev)
        if ~isempty(ev.Indices), select(ev.Indices(1,1)); end
    end
    function select(pos)
        detailTabs.SelectedTab = overview; tech.Value = false; technicalBox.Visible = 'off';
        params.Value = ""; metrics.Value = ""; data.Data = []; group.Value = 0; why.Value = "";
        title.FontColor = ink; summary.FontColor = ink;
        if isempty(pos)
            step = []; current = []; title.Text = 'No matching executions';
            input.Items = {}; summary.Value = "Try clearing filters or execute an operation.";
            for b = [inspectIn inspectOut btnRevise btnMetrics], b.Enable = 'off'; end
            tech.Enable = 'off'; kind.Items = {}; kind.Enable = 'off'; group.Enable = 'off';
            rpBack.Enable = 'off'; rpMore.Enable = 'off'; rpText.Text = ''; return
        end
        step = ledger.Data{pos,1}; current = vizseekwb.operationDetail(s,step);
        title.Text = current.Title;
        summary.Value = [current.Info;"Elapsed (s)  "+ledger.Data{pos,9};"Navigation  "+ledger.Data{pos,5};...
            "Summary  "+ledger.Data{pos,10};"";splitlines(current.Error)];
        if current.Error~="", title.FontColor = [.72 .2 .13]; end
        tech.Enable = current.Error~="";
        input.ItemsData = []; input.Items = cellstr(current.Parents); input.ItemsData = 1:numel(current.Parents);
        if ~isempty(current.Inputs), input.Value = 1; end
        enableInput();
        btnRevise.Enable = current.Revise; btnMetrics.Enable = 'on'; inspectOut.Enable = current.Output;
        if ~isempty(current.Parents) && current.Inputs(1)
            a = vizseekwb.categoryAliases(w,w.get(current.Parents(1)));
            if ~isempty(a), summary.Value = [string(summary.Value(:));a(:,2)+" · technical field "+a(:,1)]; end
        end
        metrics.Value = current.Metrics;
        kind.Items = cellstr(current.Views); kind.Enable = ~isempty(current.Views);
        if ~isempty(current.Views), kind.Value = kind.Items{1}; end
        group.Enable = strcmp(ledger.Data{pos,2},'Aggregate') && current.Output;
        if strcmp(group.Enable,'on'), group.Limits = [0 max(1,height(w.get(ledger.Data{pos,6}).Variable.Data))]; end
    end
    function enableInput()
        inspectIn.Enable = ~isempty(current) && ~isempty(current.Inputs) && current.Inputs(input.Value);
    end
    function technical()
        if isempty(current), return; end
        technicalBox.Visible = tech.Value; technicalBox.Value = splitlines(current.Technical);
    end
    function output()
        openAudit(engine.History(step).Output);
    end
    function diagnose()
        detailTabs.SelectedTab = metricsTab;
    end
    function renderDetail()
        if isempty(step), return; end
        if detailTabs.SelectedTab==records, record(1); end
        if detailTabs.SelectedTab==paramTab
            q = engine.History(step).Request;
            if isfield(q,'Parameters')
                params.Value = splitlines(vizseekwb.parameterText(q.Parameters));
            else
                params.Value = "Parameters unavailable";
            end
        end
    end
    function record(pageNo)
        if isempty(step) || isempty(current.Views)
            why.Value = "No available per-record references for this operation.";
            rpBack.Enable = 'off'; rpMore.Enable = 'off'; rpText.Text = ''; return
        end
        recordPage = pageNo;
        [chunk,lines,n] = vizseekwb.diagnosticPage(s,step,kind.Value,pageNo,group.Value);
        why.Value = lines;
        data = showTable(data,chunk);
        rpText.Text = rangeText(pageNo,n); rpBack.Enable = pageNo>1; rpMore.Enable = pageNo*50<n;
    end

    function openAudit(name)
        nav.SelectedTab = auditTab;
        list = w.list(); source.Items = cellstr(list.Name);
        if isempty(source.Items)
            notice.Text = 'Workspace is empty.'; run.Enable = 'off'; generator.Enable = 'off'; return
        end
        source.Value = char(name); describe();
    end
    function describe()
        e = w.get(source.Value); auditID = e.ID;
        audit = vizseekwb.auditVariable(e,false);
        av.SelectedTab = findings; run.Enable = 'on'; generator.Enable = ~e.Original;
        notice.Text = 'Metadata only   ·   Row checks not run. Full audit scans the selected variable.';
        for j=1:3, auditTables{j}.Data = []; end
        auditTurn(1);
    end
    function origin()
        for j=numel(engine.History):-1:1
            if isequal(engine.History(j).OutputID,auditID), openStep(j); return; end
        end
    end
    function scan()
        run.Enable = 'off'; notice.Text = 'Scanning selected variable…'; drawnow nocallbacks
        try
            e = w.get(source.Value);
            assert(e.ID==auditID,'Variable reference changed.');
            audit = vizseekwb.auditVariable(e,true);
            notice.Text = sprintf('Full audit   ·   %d rows   ·   %.3f s   ·   No sampling or edits',height(e.Variable.Data),audit.Seconds);
            auditTurn(1);
        catch err
            notice.Text = err.message; notice.Tooltip = err.message;
        end
        run.Enable = 'on';
    end
    function auditTurn(p)
        if isempty(audit), return; end
        auditPage = p;
        if av.SelectedTab==findings, j = 1; t = audit.Findings;
        elseif av.SelectedTab==columns, j = 2; t = audit.Columns;
        else, j = 3; t = w.get(source.Value).Variable.Data;
        end
        n = height(t); rows = (p-1)*50+1:min(p*50,n);
        chunk = t(rows,:);
        aliases = vizseekwb.categoryAliases(w,w.get(source.Value));
        if j==2 && ismember('Column',chunk.Properties.VariableNames)
            chunk.Column = vizseekwb.fieldLabels(chunk.Column,aliases);
        end
        auditTables{j} = showTable(auditTables{j},chunk);
        if j==3, auditTables{j}.ColumnName = cellstr(vizseekwb.fieldLabels(chunk.Properties.VariableNames,aliases)); end
        if j==1, auditTables{j}.ColumnWidth = {246,'auto',205}; end
        auditRanges{j}.Text = rangeText(p,n); back{j}.Enable = p>1; forward{j}.Enable = p*50<n;
    end
    function h = heading(parent,txt)
        h = label(parent,txt); h.FontSize = 16; h.FontWeight = 'bold';
    end
    function h = label(parent,txt)
        h = uilabel(parent,'Text',txt,'FontColor',ink,'FontSize',12);
    end
    function h = button(parent,tag,txt,fn)
        h = uibutton(parent,'Text',txt,'Tag',tag,'FontSize',12,'ButtonPushedFcn',@(~,~)fn());
    end
    function t = textBox(parent,tag,value)
        t = uitextarea(parent,'Value',value,'Tag',tag,'Editable','off','FontSize',13,...
            'BackgroundColor',gray,'FontColor',ink);
    end
end

function g = grid(parent,rows,cols,pad)
g = uigridlayout(parent,[numel(rows) numel(cols)],'RowHeight',rows,'ColumnWidth',cols,...
    'Padding',repmat(pad,1,4),'RowSpacing',6,'ColumnSpacing',7,'BackgroundColor',[1 1 1]);
end
function t = displayTable(parent,tag)
t = uitable(parent,'Tag',tag,'ColumnEditable',false,'RowName',[],'FontSize',12,...
    'BackgroundColor',[1 1 1;.95 .97 .98]);
end
function t = showTable(t,chunk)
if ~isequal(string(t.ColumnName(:)),string(chunk.Properties.VariableNames(:)))
    parent = t.Parent; tag = t.Tag; pos = t.Layout.Row; delete(t);
    t = displayTable(parent,tag); t.Layout.Row = pos; t.ColumnName = chunk.Properties.VariableNames;
end
t.Data = chunk;
end
function txt = rangeText(page,n)
txt = sprintf('%d – %d / %d',min(n,(page-1)*50+1),min(page*50,n),n);
end





