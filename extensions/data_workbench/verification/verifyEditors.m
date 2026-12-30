function verifyEditors(folder)
% Verify actual native callbacks against a separate engine.
f = launchDataWorkbench();
cleanup = onCleanup(@()delete(f));
g = @(tag)findall(f,'Tag',tag);
f.Position(3:4) = [1440 900];
view = g('Preview'); raw = view.Data;
ws = vizseekwb.VariableWorkspace();
ws.registerOriginal('ChildEye',vizseekwb.DataAdapter('table',raw));
engine = vizseekwb.OperationEngine(ws);
names = string(raw.Properties.VariableNames);
catalog = vizseekwb.operatorRegistry();
count = 0;
for item = catalog(ismember([catalog.Name],["Select","Filter","Mutate"]))
    for spec = item.Modes
        k = char(spec.Name);
        disp(k)
        edit('Input1','ChildEye'); edit('Operator',char(item.Name)); edit('Mode',k);
        p = spec.Example;
        switch k
            case 'include'
                pick('Selected','TrialID'); push('Remove'); p.Columns = names(1:end-1);
                capture('select');
            case 'exclude'
                p.Columns = names(end);
            case 'reorder'
                pick('Selected','OffsetSec'); push('Up'); p.Columns = names([2 1 3:end]);
            case 'where'
                edit('Comparison','ismissing'); push('Not');
                p.Condition = struct('Op','not','Args',{{struct('Op','ismissing','Column','Code')}});
            otherwise
                edit('Name','Result'); p.Name = 'Result';
                if strcmp(k,'ifelse'), edit('Threshold',1); end
                if strcmp(k,'map')
                    edit('MapType','Text'); fill('Mapping',{'1','one';'2','two'});
                    p.Values = ["one","two"]; capture('map');
                end
                if strcmp(k,'bin')
                    fill('Edges',{'0';'0'}); assert(strcmp(g('Execute').Enable,'off'));
                    fill('Edges',{'0';'1';'3'});
                end
                if strcmp(k,'ratio')
                    edit('RightType','Column'); edit('Right','OffsetSec');
                    p.Right = struct('Column','OffsetSec');
                end
        end
        name = ['test_' k]; edit('Output',name);
        expected = engine.execute(char(item.Name),k,'ChildEye',p,name);
        cmd = string(g('Command').Value);
        assert(strcmp(g('Input1').Value,'ChildEye') && isequaln(view.Data,raw));
        push('Execute');
        assert(strcmp(g('Input1').Value,name) && isequaln(view.Data,expected.Variable.Data),k);
        push('Undo'); assert(isequaln(view.Data,raw));
        push('Redo'); assert(isequaln(view.Data,expected.Variable.Data));
        push('Revise'); assert(strcmp(g('Input1').Value,'ChildEye'));
        revised = string(g('Command').Value);
        assert(isequal(cmd(2:end),revised(2:end)) && ~strcmp(g('Output').Value,name));
        push('Execute'); assert(isequaln(view.Data,expected.Variable.Data));
        count = count+1;
    end
end
assert(count==17);
disp('17 registry modes passed direct comparison and revision')
edit('Input1','ChildEye'); edit('Operator','Select');
for k = ["TrialID","SubjectID"], pick('Selected',char(k)); push('Remove'); end
runStep('Events');
push('Undo'); push('Redo');
edit('Operator','Mutate'); edit('Mode','constant'); runStep('Scratch'); push('Undo');
edit('Name','TrialID'); edit('Output','Blocked'); push('Execute');
assert(strcmp(g('Redo').Enable,'on') && strcmp(g('Input1').Value,'Events'));
assert(strcmp(g('History').Data{1,5},'Failed') && strcmp(g('Name').Value,'TrialID'));
push('Redo'); assert(strcmp(g('Input1').Value,'Scratch')); push('Undo');
edit('Operator','Mutate'); edit('Mode','duration'); runStep('Timed');
push('And'); edit('RuleColumn','Code'); edit('Comparison','in');
fill('Members',{'1';'2'}); push('Or'); edit('Comparison','ismissing'); push('Not');
edit('RuleColumn','Code'); edit('Comparison','eq'); edit('Threshold',3);
edit('Output','Valid'); capture('nested');
nested = string(g('Command').Value);
runStep('Valid'); valid = view.Data;
assert(isequal(valid.Code,raw.Code((raw.OffsetSec-raw.OnsetSec)>=.5 & raw.Code~=3)));
edit('Operator','Mutate'); edit('Mode','constant'); edit('ValueType','Text');
edit('Value','accepted'); runStep('Labelled');
assert(all(view.Data.New_constant=="accepted"));
push('Undo');
history = g('History'); history.CellSelectionCallback(history,struct('Indices',[2 1]));
push('Revise'); assert(strcmp(g('Input1').Value,'Timed'));
restored = string(g('Command').Value); assert(isequal(restored(2:end),nested(2:end)));
rule = g('Rule'); edit('Rule',rule.Items{2}); edit('Threshold',.3);
edit('Output','Valid'); assert(strcmp(g('Execute').Enable,'off') && strcmp(g('Redo').Enable,'on'));
runStep('Alternative'); alt = view.Data;
assert(height(alt)>height(valid) && strcmp(g('Redo').Enable,'off'));
capture('branches');
tabs = g('PreviewTabs');
tabs.SelectedTab = findall(tabs,'Title','Provenance'); tabs.SelectionChangedFcn(tabs,[]);
rows = g('Provenance').Data;
assert(strcmp(rows{strcmp(rows(:,1),'Inputs'),2},'Timed') && contains(rows{1,2},'NOT'));
tabs.SelectedTab = findall(tabs,'Title','Table'); tabs.SelectionChangedFcn(tabs,[]);
edit('Input1','Valid'); assert(isequaln(view.Data,valid));
edit('Input1','Labelled'); assert(height(view.Data)==height(valid));
edit('Input1','ChildEye'); assert(isequaln(view.Data,raw));
edit('Operator','Filter'); edit('Comparison','range'); edit('Inclusive1',false);
edit('High',3); runStep('Range'); push('Revise'); assert(~g('Inclusive1').Value);
push('Reset'); assert(strcmp(g('Comparison').Value,'ge'));
edit('Input1','Demo_Codebook'); edit('RuleColumn','Label'); edit('Threshold','Circle');
runStep('CircleOnly'); assert(height(view.Data)==1);
f.Position(3:4) = [1050 760]; edit('Operator','Mutate'); edit('Mode','map'); capture('compact');
disp('UI workflow and data integrity passed')
bad = raw; bad.Properties.VariableUnits = {'ms','ms','','',''};
ws.registerOriginal('Millis',vizseekwb.DataAdapter('table',bad));
s = vizseekwb.AnalysisSession(ws);
s.select('Millis');
s.execute('Select','include','Millis',struct('Columns',names),'Millis2');
s.undo();
try
    s.execute('Mutate','duration','Millis',struct('Name','Duration'),'Bad');
    error('Expected unit failure');
catch err
    assert(strcmp(err.identifier,'VizSeek:Time'),err.message);
end
[back,forward] = s.available(); assert(~back && forward && ~ws.has('Bad'));
disp('Units and failure atomicity passed')
    function pick(tag,v)
        h = g(tag); h.Value = v;
    end
    function edit(tag,v)
        h = g(tag); h.Value = v; h.ValueChangedFcn(h,[]);
    end
    function fill(tag,a)
        h = g(tag); h.Data = a; h.CellEditCallback(h,[]);
    end
    function push(tag)
        h = g(tag); assert(strcmp(h.Enable,'on'),'%s %s',tag,join(string(g('Command').Value)));
        h.ButtonPushedFcn(h,[]);
    end
    function runStep(v)
        edit('Output',v); push('Execute'); assert(strcmp(g('Input1').Value,v));
    end
    function capture(file)
        drawnow; pause(.6); exportapp(f,fullfile(folder,[file '.png']));
    end
end
