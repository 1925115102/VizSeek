function read = summaryEditor(host,spec,T,changed,prior,ctx)
% Zero-row schema and compact context only. The shell owns execution.
cols = T.Properties.VariableNames;
cols = cols(cellfun(@(k)compatible(T.(k)),cols));
numbers = cols(cellfun(@(k)isnumeric(T.(k)) || islogical(T.(k)),cols));
defs = spec.Parameters;
p = spec.Example;
idx = 1;
mode = char(spec.Name);
if strcmp(mode,'summary')
    children = defs.Children;
    methods = choices('Method');
    p.Expressions{1}.Name = matlab.lang.makeUniqueStrings('N',ctx.Keys);
elseif strcmp(mode,'by')
    assert(~isempty(cols),'No compatible visible keys.');
    if ~ismember(p.Keys,cols), p.Keys = cols{1}; end
    p.Keys = string(p.Keys);
end
if ~isempty(prior)
    p = prior;
    if isfield(p,'Keys') && ischar(p.Keys), p.Keys = string(p.Keys); end
end
draw();
read = @serialize;
if ~isempty(prior)
    assert(isequaln(serialize(),prior) || (strcmp(mode,'by') && ischar(prior.Keys) && ...
        isequaln(prior,struct('Keys',char(p.Keys),'Missing',p.Missing))),'Unsupported history format.');
end

    function list = choices(key)
        list = cellstr(children([children.Name]==string(key)).Allowed);
    end
    function name = uniqueName(base)
        used = [ctx.Keys cellfun(@(x)x.Name,p.Expressions,'UniformOutput',false)];
        name = matlab.lang.makeUniqueStrings(base,used,namelengthmax);
    end
    function r = row(widths,h)
        if nargin<2, h = 26; end
        n = numel(host.Children)+1; host.RowHeight{n} = h;
        r = uigridlayout(host,[1 numel(widths)],'ColumnWidth',widths,...
            'Padding',[0 0 0 0],'ColumnSpacing',4,'BackgroundColor',[1 1 1]);
        r.Layout.Row = n; r.Layout.Column = 1;
    end
    function info(lines,h,tag)
        uitextarea(row({'1x'},h),'Value',lines,'Tag',tag,'Editable','off',...
            'FontSize',12,'BackgroundColor',[.93 .97 .97],'FontColor',[.06 .28 .34]);
    end
    function btn(r,tag,label,fn)
        uibutton(r,'Text',label,'Tag',tag,'FontSize',12,'ButtonPushedFcn',@(~,~)fn());
    end
    function drop(key,items,v,fn)
        r = row({92,'1x'});
        uilabel(r,'Text',key,'FontSize',12);
        labels = items;
        if ismember(key,{'Column','Weight'}), labels = cellstr(vizseekwb.fieldLabels(items,ctx.Aliases)); end
        uidropdown(r,'Tag',key,'Items',labels,'ItemsData',items,'Value',v,'ValueChangedFcn',@(s,~)fn(s.Value));
    end
    function draw()
        delete(host.Children);
        host.RowHeight = {1}; host.Scrollable = 'on';
        host.RowSpacing = 4; host.Padding = [1 2 16 2];
        if strcmp(mode,'summary')
            info(ctx.Text,48,'AnalysisContext');
            labels = cell(1,numel(p.Expressions));
            for i=1:numel(labels)
                e = p.Expressions{i};
                labels{i} = sprintf('%d   %s  ·  %s',i,e.Name,e.Method);
            end
            uidropdown(row({'1x'}),'Items',labels,'ItemsData',1:numel(labels),'Value',idx,...
                'Tag','Expression','ValueChangedFcn',@(s,~)jump(s.Value));
            r = row({'1x','1x','1x'});
            btn(r,'NewExpr','+ Add',@()add(false));
            btn(r,'CopyExpr','Duplicate',@()add(true));
            btn(r,'DelExpr','Remove',@remove);
            a = p.Expressions{idx};
            drop('Method',methods,a.Method,@method);
            r = row({92,'1x'}); uilabel(r,'Text','Output column','FontSize',12);
            uieditfield(r,'text','Tag','StatName','Value',a.Name,'ValueChangedFcn',@(s,~)rename(s.Value));
            if isfield(a,'Column')
                list = sources(a.Method);
                if ~isempty(list), drop('Column',list,a.Column,@(v)setField('Column',v)); end
            end
            switch a.Method
                case {'std','variance'}
                    drop('Normalization',choices('Normalization'),a.Normalization,@(v)setField('Normalization',v));
                case 'quantile'
                    r = row({92,'1x'}); uilabel(r,'Text','Probability');
                    uieditfield(r,'numeric','Tag','Probability','Limits',[0 1],'Value',a.Probability,...
                        'ValueChangedFcn',@(s,~)setField('Probability',s.Value));
                case 'weightedMean'
                    if ~isempty(numbers), drop('Weight',numbers,a.Weight,@(v)setField('Weight',v)); end
                case 'proportion'
                    drop('Denominator',choices('Denominator'),a.Denominator,@(v)setField('Denominator',v));
            end
            info(vizseekwb.statPolicy(a.Method),62,'Policy');
        else
            info(ctx.Text,48,'GroupContext');
            if strcmp(mode,'ungroup')
                info('Remove grouping only. All records remain.',52,'GroupHelp');
                return
            end
            r = row({'1x','1x'},88);
            other = setdiff(cols,cellstr(p.Keys),'stable');
            available = uilistbox(r,'Items',cellstr(vizseekwb.fieldLabels(other,ctx.Aliases)),'ItemsData',other,'Tag','Available');
            picked = uilistbox(r,'Items',cellstr(vizseekwb.fieldLabels(p.Keys,ctx.Aliases)),'ItemsData',cellstr(p.Keys),'Tag','Selected');
            r = row({'1x','1x'});
            btn(r,'Add','Add key →',@()move(available.Value,true));
            btn(r,'Remove','← Drop key',@()move(picked.Value,false));
            drop('Missing',cellstr(defs([defs.Name]=="Missing").Allowed),p.Missing,@missing);
            info('Visible keys only. Protected metadata stays separate. Group keeps rows. Exclude skips missing keys in summaries.',65,'GroupHelp');
        end
    end
    function missing(v)
        p.Missing = v; changed();
    end
    function move(v,adding)
        if isempty(v), return; end
        if adding, p.Keys(end+1) = string(v); else, p.Keys(p.Keys==string(v)) = []; end
        draw(); changed();
    end
    function jump(i)
        idx = i; draw();
    end
    function setField(k,v)
        p.Expressions{idx}.(k) = v; changed();
    end
    function rename(v)
        setField('Name',v);
        menu = findall(host,'Tag','Expression');
        menu.Items{idx} = sprintf('%d   %s  ·  %s',idx,v,p.Expressions{idx}.Method);
    end
    function add(copy)
        if copy
            a = p.Expressions{idx}; a.Name = uniqueName([a.Name '_copy']);
        else
            a = spec.Example.Expressions{1}; a.Name = uniqueName('N');
        end
        p.Expressions{end+1} = a;
        jump(numel(p.Expressions)); changed();
    end
    function remove()
        if isscalar(p.Expressions), return; end
        p.Expressions(idx) = []; jump(min(idx,numel(p.Expressions))); changed();
    end
    function list = sources(m)
        if startsWith(m,'count'), list = cols; else, list = numbers; end
    end
    function method(m)
        prev = p.Expressions{idx};
        a = struct('Name',prev.Name,'Method',m);
        list = sources(m);
        if ~strcmp(m,'countRows')
            a.Column = '';
            if ~isempty(list), a.Column = list{1}; end
            if isfield(prev,'Column') && ismember(prev.Column,list), a.Column = prev.Column; end
        end
        switch m
            case {'std','variance'}, a.Normalization = 'sample';
            case 'quantile', a.Probability = .5;
            case 'weightedMean', a.Weight = a.Column;
            case 'proportion', a.Denominator = 'valid';
        end
        p.Expressions{idx} = a; draw(); changed();
    end
    function q = serialize()
        q = p;
        if isempty(defs)
            assert(isempty(fieldnames(q)),'Unexpected ungroup parameters.'); return
        end
        assert(isequal(sort(string(fieldnames(q))),sort(reshape([defs.Name],[],1))),'Unknown fields.');
        if strcmp(mode,'by')
            assert(isstring(q.Keys) && isrow(q.Keys) && ~isempty(q.Keys) && all(ismember(q.Keys,string(cols))) ...
                && numel(unique(q.Keys))==numel(q.Keys),'Choose visible keys.');
            assert(ismember(string(q.Missing),defs([defs.Name]=="Missing").Allowed),'Choose missing policy.');
            return
        end
        assert(iscell(q.Expressions) && isrow(q.Expressions) && ~isempty(q.Expressions),'Expected expressions.');
        used = [ctx.Keys cell(1,numel(q.Expressions))];
        for j=1:numel(q.Expressions)
            a = q.Expressions{j};
            assert(isvarname(a.Name) && ~ismember(a.Name,used(1:numel(ctx.Keys)+j-1)),'Expression %d needs a unique output column.',j);
            used{numel(ctx.Keys)+j} = a.Name;
            assert(ismember(a.Method,methods),'Unsupported method.');
            keys = {'Name';'Method';'';''};
            if ~strcmp(a.Method,'countRows')
                keys{3,1} = 'Column';
                assert(ismember(a.Column,sources(a.Method)),'No compatible source for expression %d.',j);
            end
            switch a.Method
                case {'std','variance'}
                    keys{4,1} = 'Normalization';
                    assert(ismember(a.Normalization,choices('Normalization')),'Invalid normalization.');
                case 'quantile'
                    keys{4,1} = 'Probability';
                    validateattributes(a.Probability,{'numeric'},{'scalar','>=',0,'<=',1});
                case 'weightedMean'
                    keys{4,1} = 'Weight';
                    assert(ismember(a.Weight,numbers),'Select a weight column.');
                case 'proportion'
                    keys{4,1} = 'Denominator';
                    assert(ismember(a.Denominator,choices('Denominator')),'Choose a denominator.');
            end
            assert(isequal(sort(fieldnames(a)),sort(keys(~cellfun(@isempty,keys)))),'Unexpected expression fields.');
        end
    end
end

function tf = compatible(x)
tf = ismatrix(x) && size(x,2)==1 && (isstring(x) || iscategorical(x) || islogical(x) || (isnumeric(x) && isreal(x)));
end


