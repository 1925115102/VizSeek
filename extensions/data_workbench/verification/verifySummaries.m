function verifySummaries(folder)
% Execute through live callbacks. Reference engine receives independently built requests.
if ~isfolder(folder), mkdir(folder); end
f = launchDataWorkbench();
guard = onCleanup(@()dispose(f));
f.Position(3:4) = [1440 900];
g = @(tag)findall(f,'Tag',tag);
raw = g('Preview').Data;
w = vizseekwb.VariableWorkspace();
w.registerOriginal('ChildEye',vizseekwb.DataAdapter('table',raw));
engine = vizseekwb.OperationEngine(w);
op('Select'); run('Events');
engine.execute('Select','include','ChildEye',struct('Columns',string(raw.Properties.VariableNames)),'Events');
op('Mutate'); edit('Mode','duration'); run('Timed');
engine.execute('Mutate','duration','Events',struct('Name','Duration'),'Timed');
run('Valid');
cond = struct('Op','ge','Column','Duration','Value',.5);
engine.execute('Filter','where','Timed',struct('Condition',cond),'Valid');
op('Group'); addKey('SubjectID'); addKey('TrialID');
pick('Selected','Code'); push('Remove'); addKey('Code'); edit('Missing','error');
run('Grouped');
keys = ["SubjectID","TrialID","Code"];
engine.execute('Group','by','Valid',struct('Keys',keys,'Missing','error'),'Grouped');
show('Analysis'); assert(sum(g('Analysis').Data.Records)==12); capture('group');
push('Undo'); push('Redo'); push('Revise');
assert(isequal(string(g('Selected').ItemsData),keys) && strcmp(g('Missing').Value,'error'));
edit('Input1','Grouped'); show('Table'); op('Aggregate');
args = {struct('Name','N','Method','countRows')};
for m = ["sum","mean","countValid"]
    push('NewExpr'); edit('Method',char(m)); edit('Column','Duration');
    name = ['Duration_' char(m)]; edit('StatName',name);
    args{end+1} = struct('Name',name,'Method',char(m),'Column','Duration'); %#ok<AGROW>
end
capture('expressions');
run('Behavior');
expected = engine.execute('Aggregate','summary','Grouped',struct('Expressions',{args}),'Behavior');
behavior = expected.Variable.Data;
assert(isequaln(g('Preview').Data,behavior));
show('Analysis'); edit('Metric','Duration_mean'); diag = g('Analysis').Data;
assert(isequal(diag.Contributors,behavior.N)); capture('diagnostics');
edit('MemberRow',1);
assert(isequal(g('Analysis').Data.OriginalRow,expected.Variable.Metadata.Workbench.RowIDs{1}));
capture('members');
push('Undo'); push('Revise'); edit('Expression',3); edit('Method','median'); edit('StatName','Q2');
run('Alternative'); assert(ismember('Q2',g('Preview').Data.Properties.VariableNames));
edit('Input1','Behavior'); assert(isequaln(g('Preview').Data,behavior));
edit('Input1','Grouped'); op('Group'); edit('Mode','ungroup'); run('Plain');
show('Analysis'); assert(contains(g('Overview').Value{1},'ungrouped'));
push('Undo'); push('Undo'); push('Redo'); push('Redo'); push('Revise');
assert(strcmp(g('Mode').Value,'ungroup') && strcmp(g('Input1').Value,'Grouped'));
op('Select'); pick('Selected','SubjectID'); push('Remove'); run('Hidden');
show('Analysis'); assert(contains(g('Overview').Value{1},'ungrouped'));
edit('Input1','Grouped'); op('Select'); pick('Selected','Code'); push('Remove'); run('NoCode');
show('Analysis'); assert(contains(g('Overview').Value{1},'ungrouped'));
edit('Input1','Grouped'); op('Filter'); edit('Threshold',1); run('Long');
show('Analysis'); assert(sum(g('Analysis').Data.Records)==6);
op('Mutate'); edit('Mode','constant'); run('Flagged');
show('Analysis'); assert(sum(g('Analysis').Data.Records)==6);
edit('Input1','ChildEye'); show('Table'); assert(isequaln(raw,g('Preview').Data));
disp('A PASS: ChildEye, provenance, grouping transitions, sequential navigation and branch')
close(f);
f = launchDataWorkbench('units');
guard2 = onCleanup(@()dispose(f));
f.Position(3:4) = [1440 900];
g = @(tag)findall(f,'Tag',tag);
x = g('Preview').Data;
w.registerOriginal('UnitEvents',vizseekwb.DataAdapter('table',x));
op('Aggregate'); edit('Method','proportion'); edit('Column','Value'); edit('StatName','P');
run('ByEvent'); assert(g('Preview').Data.P==.25);
show('Analysis'); assert(g('Analysis').Data.Denominator==4);
capture('events');
edit('Input1','UnitEvents'); op('Group'); pick('Selected','TimeSec'); push('Remove');
addKey('SubjectID'); edit('Missing','error'); run('Persons');
op('Aggregate'); edit('Method','proportion'); edit('Column','Value'); edit('StatName','P');
run('Rates'); assert(isequal(g('Preview').Data.P,[0;1]));
show('Analysis'); assert(isequal(g('Analysis').Data.Denominator,[3;1])); capture('rates');
edit('Method','mean'); edit('Column','P'); edit('StatName','Avg'); run('EqualSubject');
assert(g('Preview').Data.Avg==.5); show('Analysis'); assert(g('Analysis').Data.Denominator==2); capture('equal');
edit('MemberRow',1); assert(isequal(g('Analysis').Data.ParentRow,[1;1;1;2;2]));
edit('Input1','ByEvent'); show('Table'); assert(g('Preview').Data.P==.25);
disp('B PASS: 1/4 = 0.25 vs (0+1)/2 = 0.50')
edit('Input1','UnitEvents'); op('Aggregate');
reg = vizseekwb.operatorRegistry('Aggregate');
children = reg.Modes.Parameters.Children;
methods = children([children.Name]=="Method").Allowed;
allArgs = cell(1,numel(methods));
for j=1:numel(methods)
    m = char(methods(j));
    if j>1, push('NewExpr'); end
    edit('Method',m); edit('StatName',['S_' m]);
    a = struct('Name',['S_' m],'Method',m);
    if j>1, edit('Column','Value'); a.Column = 'Value'; end
    switch m
        case {'std','variance'}, edit('Normalization','population'); a.Normalization = 'population';
        case 'quantile', edit('Probability',.8); a.Probability = .8;
        case 'weightedMean', edit('Weight','SubjectID'); a.Weight = 'SubjectID';
        case 'proportion', edit('Denominator','rows'); a.Denominator = 'rows';
    end
    allArgs{j} = a;
end
push('CopyExpr'); push('DelExpr');
expected = engine.execute('Aggregate','summary','UnitEvents',struct('Expressions',{allArgs}),'AllStats');
run('AllStats'); assert(numel(methods)==16 && isequaln(g('Preview').Data,expected.Variable.Data));
push('Revise'); edit('Expression',find(methods=="quantile"));
assert(g('Probability').Value==.8);
run('AllAgain'); assert(isequaln(g('Preview').Data,expected.Variable.Data));
disp('16 statistical methods PASS: direct engine comparison and restoration')
edit('Input1','EdgeCases'); op('Group'); run('Included'); show('Analysis');
assert(height(g('Analysis').Data)==3);
push('Undo'); edit('Missing','error'); edit('Output','Rejected'); push('Execute');
assert(strcmp(g('History').Data{1,5},'Failed') && strcmp(g('Redo').Enable,'on'));
edit('Missing','exclude'); run('Excluded'); show('Analysis'); assert(height(g('Analysis').Data)==2);
op('Aggregate'); edit('Method','weightedMean'); edit('Column','Value'); edit('Weight','Weight');
push('NewExpr'); edit('Method','proportion'); edit('Column','Value');
run('Limits'); show('Analysis'); assert(g('Analysis').Data.InvalidWeights(2)==1);
mt = g('Metric'); edit('Metric',mt.Items{2}); assert(g('Analysis').Data.Denominator(1)==0 && g('Analysis').Data.Undefined(1));
edit('Input1','EmptyRows'); op('Aggregate'); run('EmptyTotal'); assert(g('Preview').Data.N==0);
edit('Input1','EmptyRows'); op('Group'); run('EmptyGroup'); op('Aggregate'); run('EmptySummary');
assert(height(g('Preview').Data)==0);
disp('Missing policies, failure atomicity, empty, invalid weights and zero denominator PASS')
    function op(name)
        edit('Operator',name);
    end
    function pick(tag,v)
        h = g(tag); h.Value = v;
    end
    function edit(tag,v)
        h = g(tag); h.Value = v; h.ValueChangedFcn(h,[]);
    end
    function push(tag)
        h = g(tag); assert(strcmp(h.Enable,'on'),'%s %s',tag,join(string(g('Command').Value)));
        h.ButtonPushedFcn(h,[]);
    end
    function run(name)
        edit('Output',name); push('Execute');
        assert(strcmp(g('Input1').Value,name),'%s %s',name,join(string(g('StatusSummary').Value)));
    end
    function addKey(k)
        pick('Available',k); push('Add');
    end
    function show(title)
        t = g('PreviewTabs'); t.SelectedTab = findall(t,'Title',title);
        t.SelectionChangedFcn(t,[]);
    end
    function capture(name)
        drawnow; pause(.6);
        if g('PreviewTabs').SelectedTab.Title=="Analysis"
            t = g('Analysis'); labels = string(t.Data.Properties.VariableNames(:));
            labels(labels=="Code") = "CategoryID";
            assert(isequal(string(t.ColumnName(:)),labels));
        end
        exportapp(f,fullfile(folder,[name '.png']));
    end
end

function dispose(f)
if isvalid(f), delete(f); end
end


