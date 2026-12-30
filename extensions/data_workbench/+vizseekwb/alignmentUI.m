function api = alignmentUI(parent,s,execute,inspect,revise)
w = s.Workspace;
items = s.list();
eligible = items.Original & ismember(items.Type,["event","cevent","cont","cstream"]);
base = items.Name(eligible & ismember(items.Type,["event","cevent"]));
if isempty(base)
    uilabel(uigridlayout(parent,[1 1]),'Text','Register an original EVENT or CEVENT with subject and trial keys.');
    api.refresh = @()drawnow;
    return
end
names = items.Name(eligible);
labels = names+"   /   "+upper(items.Type(eligible));
g = uigridlayout(parent,[1 2],'ColumnWidth',{330,'1x'},'BackgroundColor',[.94 .96 .98]);
left = uigridlayout(g,[14 1],'RowHeight',{22,30,30,22,'1x',22,30,30,30,30,22,30,38,52}, ...
    'RowSpacing',5,'BackgroundColor','white','Scrollable','on');
heading(left,'01    Base event');
src = uidropdown(left,'Items',cellstr(base),'Tag','AlignBase','ValueChangedFcn',@(~,~)changeBase());
cat = uieditfield(left,'text','Placeholder','All categories or [1, 2, 3]','Tag','AlignCodes','ValueChangedFcn',@edit);
heading(left,'02    Dependents   ·   Ctrl / Shift to select');
deps = uilistbox(left,'Items',cellstr(labels),'ItemsData',cellstr(names),'Multiselect','on', ...
    'Tag','AlignDeps','ValueChangedFcn',@edit);
deps.Value = cellstr(names(names~=string(src.Value)));
heading(left,'03    Window in seconds');
kind = uidropdown(left,'Items',{'Relative to onset','Relative to offset','Original event interval','Full event + offsets'}, ...
    'ItemsData',{'onset','offset','original','interval'},'Tag','AlignKind','ValueChangedFcn',@edit);
pair = strip(left,{38,'1x',30,'1x'});
uilabel(pair,'Text','Start');
lo = uieditfield(pair,'numeric','Value',-2,'Tag','AlignStart','ValueChangedFcn',@edit);
uilabel(pair,'Text','End');
hi = uieditfield(pair,'numeric','Value',3,'Tag','AlignEnd','ValueChangedFcn',@edit);
origin = uidropdown(left,'Items',{'Zero at base onset','Zero at base offset'},'ItemsData',{'onset','offset'}, ...
    'Tag','AlignOrigin','ValueChangedFcn',@edit);
policy = uidropdown(left,'Items',{'clip','overlap','contained','onsetWithin','offsetWithin'}, ...
    'Tag','AlignPolicy','Tooltip','Interval selection policy. Samples always use [start, end).','ValueChangedFcn',@edit);
heading(left,'04    Output name');
target = uieditfield(left,'text','Tag','AlignOutput','Value','Aligned');
go = uibutton(left,'Text','Align Variables','Tag','AlignRun','BackgroundColor',[.03 .39 .37], ...
    'FontColor','white','FontWeight','bold','ButtonPushedFcn',@run);
msg = uitextarea(left,'Editable','off','Tag','AlignStatus','Value','Draft only. Sources require SubjectID and TrialID.');
right = uigridlayout(g,[5 1],'RowHeight',{74,32,32,'1x',180},'BackgroundColor','white');
expect = uitextarea(right,'Editable','off','Tag','AlignExpected','FontSize',14);
line = strip(right,{95,'1x',80,80});
heading(line,'Saved result');
saved = uidropdown(line,'Items',{},'Tag','AlignSaved','ValueChangedFcn',@(sender,~)show(sender.Value));
rev = uibutton(line,'Text','Revise','Tag','AlignRevise','ButtonPushedFcn',@(~,~)revise(saved.Value));
hist = uibutton(line,'Text','History','Tag','AlignHistory','ButtonPushedFcn',@(~,~)inspect(saved.Value));
bar = strip(right,{66,85,85,'1x',65,76});
uilabel(bar,'Text','WindowID');
win = uispinner(bar,'Limits',[1 Inf],'RoundFractionalValues','on','Value',1,'Tag','AlignWindow','ValueChangedFcn',@(~,~)change());
uilabel(bar,'Text','Observations');
dep = uidropdown(bar,'Items',{},'Tag','AlignSource','ValueChangedFcn',@(~,~)change());
uilabel(bar,'Text','Data page');
page = uispinner(bar,'Limits',[1 Inf],'RoundFractionalValues','on','Value',1,'Tag','AlignPage','ValueChangedFcn',@(~,~)render());
tabs = uitabgroup(right,'Tag','AlignViews','SelectionChangedFcn',@(~,~)render());
sketch = uiaxes(uigridlayout(uitab(tabs,'Title','Window schematic'),[1 1]));
reg = uitab(tabs,'Title','Window registry');
registry = uitable(uigridlayout(reg,[1 1]),'Tag','AlignRegistry','CellSelectionCallback',@pick);
records = uitable(uigridlayout(uitab(tabs,'Title','Aligned data'),[1 1]),'Tag','AlignRows');
timeline = uitab(tabs,'Title','Timeline');
ax = uiaxes(uigridlayout(timeline,[1 1]),'Tag','AlignAxis');
coverage = uitable(right,'Tag','AlignCoverage');
api = struct('refresh',@refresh,'show',@show,'restore',@restore);
changeBase();
refresh();

    function changeBase()
        cat.Value = '';
        cat.Enable = strcmp(w.get(src.Value).Variable.Type,'cevent');
        edit();
    end
    function [inputs,p] = config()
        cats = [];
        if ~isempty(strtrim(cat.Value)), cats = vizseekwb.numberList(cat.Value,0); end
        inputs = [string(src.Value) reshape(string(deps.Value),1,[])];
        assert(numel(inputs)>1,'Choose one or more dependents.');
        delta = [lo.Value hi.Value];
        if strcmp(kind.Value,'original'), delta = [0 0]; end
        p = struct('Categories',cats,'Offsets',delta,'Origin',origin.Value,'Window',kind.Value,'Policy',policy.Value);
    end
    function edit(~,~)
        lo.Enable = ~strcmp(kind.Value,'original'); hi.Enable = lo.Enable;
        cla(sketch,'reset');
        try
            [inputs,p] = config();
            ends = ["onset","offset"];
            if ismember(p.Window,{'onset','offset'}), ends(:) = string(p.Window); end
            z = 2*strcmp(p.Origin,'offset');
            x = 2*(ends=="offset")+p.Offsets-z;
            select = "all events";
            if ~isempty(p.Categories), select = "codes "+mat2str(p.Categories); end
            expect.Value = sprintf(['Draft  /  For each %s (%s), extract %s from %s %+.4g s to %s %+.4g s. ' ...
                'Zero at %s. Interval policy %s. Samples use [start, end).'], ...
                inputs(1),select,strjoin(inputs(2:end),', '),ends(1),p.Offsets(1),ends(2),p.Offsets(2),p.Origin,p.Policy);
            plot(sketch,[0 2]-z,[2 2],'LineWidth',12,'Color',[.17 .31 .52]);
            hold(sketch,'on');
            plot(sketch,x,[1 1],'-o','Color',[.02 .55 .46],'LineWidth',5);
            xline(sketch,0,'--','Zero');
            xlim(sketch,[min([x -z])-.4 max([x 2-z])+.4]);
            ylim(sketch,[0 3]); yticks(sketch,[1 2]); yticklabels(sketch,{'Requested','Base event'});
            title(sketch,'Synthetic example   /   2 s event before trial limits');
            xlabel(sketch,'Relative seconds');
            if x(1)>=x(2), title(sketch,'Invalid example window   /   end must follow start'); end
            go.Enable = 'on';
        catch err
            expect.Value = err.message; go.Enable = 'off';
        end
    end
    function run(~,~)
        try
            [inputs,p] = config();
            execute(inputs,p,target.Value);
            target.Value = char(s.suggest("Aligned"));
        catch err
            msg.Value = "Action failed   /   "+string(err.message);
        end
    end
    function refresh()
        list = s.list(); keep = false(height(list),1);
        for j=find(~list.Original)'
            entry = w.get(list.Name(j));
            keep(j) = strcmp(entry.Provenance.Operator,'Workflow') && strcmp(entry.Provenance.Mode,'eventAlignment');
        end
        old = saved.Value;
        saved.Items = cellstr(list.Name(keep));
        rev.Enable = any(keep); hist.Enable = any(keep);
        if ~isempty(old) && any(strcmp(old,saved.Items))
            saved.Value = old;
        elseif any(keep)
            show(saved.Items{end});
        else
            records.Data = table(); registry.Data = table(); coverage.Data = table(); cla(ax,'reset');
            dep.Items = {}; win.Enable = 'off'; page.Enable = 'off';
        end
    end
    function restore(cfg)
        src.Value = cfg.Parents{1}; changeBase();
        deps.Value = cfg.Parents(2:end);
        p = cfg.Parameters;
        kind.Value = p.Window; origin.Value = p.Origin; policy.Value = p.Policy;
        lo.Value = p.Offsets(1); hi.Value = p.Offsets(2);
        if ~isempty(p.Categories), cat.Value = mat2str(p.Categories,17); end
        target.Value = char(cfg.Suggestion);
        edit();
        msg.Value = "Editing "+string(cfg.Output)+". Saved results remain available.";
    end
    function show(name)
        saved.Value = char(name);
        entry = w.get(name);
        dep.Items = entry.Provenance.Parents(2:end); dep.Value = dep.Items{1};
        win.Value = 1; win.Limits = [1 max(2,height(entry.Variable.Data))];
        tabs.SelectedTab = reg;
        change();
    end
    function pick(~,ev)
        if ~isempty(ev.Indices)
            win.Value = registry.Data.WindowID(ev.Indices(1)); change();
        end
    end
    function change()
        page.Value = 1;
        render();
    end
    function render()
        if isempty(saved.Items), return; end
        entry = w.get(saved.Value);
        W = entry.Variable.Data; n = height(W);
        id = min(win.Value,max(n,1)); win.Value = id; win.Enable = n>1;
        first = 1+50*floor((id-1)/50);
        registry.Data = W(first:min(first+49,n),:);
        if n==0
            records.Data = table(); coverage.Data = table(); cla(ax,'reset');
            msg.Value = 'No selected base events.'; page.Enable = 'off'; return
        end
        A = entry.Variable.Metadata.Alignment;
        blocks = cell(numel(A),1);
        for j=1:numel(A)
            [~,blocks{j}] = vizseekwb.alignedPage(w,saved.Value,A(j).Name,id,1);
        end
        C = vertcat(blocks{:}); coverage.Data = C;
        pages = max(1,ceil(C.Rows(strcmp(C.Variable,dep.Value))/50));
        page.Value = min(page.Value,pages); page.Enable = pages>1; page.Limits = [1 max(2,pages)];
        records.Data = vizseekwb.alignedPage(w,saved.Value,dep.Value,id,page.Value);
        msg.Value = sprintf('%s   /   window %d of %d   /   data page %d of %d\nZero at %s (%g s)   /   %s', ...
            saved.Value,id,n,page.Value,pages,W.Origin(id),W.ReferenceSec(id),entry.Provenance.Parameters.Policy);
        if tabs.SelectedTab==timeline
            vizseekwb.alignmentPlot(ax,w,saved.Value,id,C);
        end
    end
end

function h = strip(parent,cols)
h = uigridlayout(parent,[1 numel(cols)],'ColumnWidth',cols,'Padding',[0 0 0 0],'ColumnSpacing',5,'BackgroundColor','white');
end

function heading(parent,txt)
uilabel(parent,'Text',txt,'FontWeight','bold','FontColor',[.07 .28 .38]);
end



