function verifyInteraction(folder)
% UI callbacks on synthetic data only. No lab interface or arbitrary evaluation.
if ~isfolder(folder), mkdir(folder); end
f = launchDataWorkbench(); guard = onCleanup(@()delete(f));
f.Position(3:4) = [1440 1000];
g = @(k)findall(f,'Tag',k); raw = g('Preview').Data;
w = vizseekwb.VariableWorkspace; eng = vizseekwb.OperationEngine(w);
w.registerOriginal('ChildEye',vizseekwb.DataAdapter('cevent',[raw.OnsetSec raw.OffsetSec raw.Code],...
    struct('SubjectID',1,'TrialID',1)));
edit('Operator','Mutate'); edit('Mode','duration'); execute('Timed');
eng.execute('Mutate','duration','ChildEye',struct('Name','Duration'),'Timed');
assert(isempty(g('Rule')));
hist = g('History').Data;
edit('RuleColumn','Code'); edit('Comparison','in');
assert(strcmp(g('Execute').Enable,'off'));
edit('ListInput','1,,3');
assert(strcmp(g('Execute').Enable,'off') && contains(join(string(g('Expected').Value)),'Incomplete'));
capture('invalid');
edit('ListInput','[1, 3, 5]'); push('And');
edit('Threshold_2',.75); edit('ListInput','[1 3]');
assert(g('Threshold_2').Value==.75 && contains(g('RuleTitle').Text,'2 values'));
capture('inline');
push('Or'); edit('RuleColumn_2','Code'); edit('Comparison_2','eq'); edit('Threshold_2',2);
push('Not_2'); edit('Threshold_3',.5); edit('ListInput','1, 3, 5');
push('Append'); assert(~isempty(g('DropRule_4'))); push('DropRule_4');
assert(isempty(g('DropRule_4')) && g('Threshold_2').Value==2 && g('Threshold_3').Value==.5);
assert(isequal(g('History').Data,hist));
a = struct('Op','in','Column','Code','Value',[1 3 5]);
b = struct('Op','eq','Column','Code','Value',2);
c = struct('Op','ge','Column','Duration','Value',.5);
negative = struct('Op','not','Args',{{b}});
sub = struct('Op','or','Args',{{a,negative}});
q.Condition = struct('Op','and','Args',{{sub,c}});
assert(isequaln(draft(),q));
cmd = join(string(g('Command').Value)); assert(contains(cmd,'NOT') && contains(cmd,'[1 3 5]'));
capture('nested');
ref = eng.execute('Filter','where','Timed',q,'Kept');
execute('Kept'); assert(isequaln(g('Preview').Data,ref.Variable.Data));
push('InspectStep');
tabs = g('DetailTabs'); tabs.SelectedTab = findall(tabs,'Title','Parameters'); tabs.SelectionChangedFcn(tabs,[]);
assert(isequal(string(g('Serialized').Value(:)),splitlines(vizseekwb.parameterText(q))));
nav = g('Navigation'); nav.SelectedTab = findall(nav,'Title','Operations'); nav.SelectionChangedFcn(nav,[]);
push('Undo'); assert(isequaln(draft(),q)); push('Redo'); push('Revise');
assert(isequaln(draft(),q)); edit('Threshold_3',1); execute('Alternative');
edit('Input1','Kept'); assert(isequaln(g('Preview').Data,ref.Variable.Data));
disp('Independent rules, invalid and pasted lists, exact nested tree, Undo, Redo, Revise and branch PASS')
edit('Input1','ChildEye'); edit('Operator','Group'); execute('ByCategory');
p = struct('Keys',"Code",'Missing','include');
eng.execute('Group','by','ChildEye',p,'ByCategory');
hist = g('History').Data; assert(isequal(g('GroupSummary').Data.Proportion,ones(3,1)/3));
assert(all(g('GroupSummary').Data.MissingKey=="No"));
capture('combined');
push('ToggleGroup1'); assert(isempty(g('GroupRecords1')) && height(g('GroupRecords2').Data)==6);
push('ToggleGroup1'); push('ToggleGroups'); assert(isempty(g('GroupRecords1')) && isempty(g('GroupRecords3')));
push('ToggleGroups'); assert(height(g('GroupRecords3').Data)==6);
edit('GroupSearch','#3'); assert(height(g('GroupSummary').Data)==1 && isempty(g('GroupRecords1')));
push('AllGroups'); edit('GroupView','Original Order');
assert(isequal(raw,g('Preview').Data) && isequal(hist,g('History').Data));
edit('Operator','Sequence'); edit('Mode','next'); execute('WithinCategory');
assert(isequaln(g('GroupRecords1').Data.Neighbor,[1;1;1;1;1;NaN]));
edit('GroupView','Original Order');
r = vizseekwb.operatorRegistry('Sequence'); spec = r.Modes([r.Modes.Name]=="next");
ref = eng.execute('Sequence','next','ByCategory',spec.Example,'WithinCategory');
assert(isequaln(g('Preview').Data,ref.Variable.Data));
edit('Input1','ByCategory'); edit('Operator','Aggregate'); execute('Counts');
ref = eng.execute('Aggregate','summary','ByCategory',struct('Expressions',{{struct('Name','N','Method','countRows')}}),'Counts');
assert(isequaln(g('Preview').Data,ref.Variable.Data));
disp('Combined panels, search, collapse, order and downstream Sequence and Aggregate PASS')
largeGroups(folder);
drawnow; pause(.6)
    function p = draft()
        % Read all visible leaf fields and group operators after redraw.
        p = struct('Condition',struct('Op',g('Logic').Value,'Args',{{...
            struct('Op',g('Logic_2').Value,'Args',{{...
            struct('Op',g('Comparison').Value,'Column',g('RuleColumn').Value,'Value',vizseekwb.numberList(g('ListInput').Value,[])),...
            struct('Op','not','Args',{{struct('Op',g('Comparison_2').Value,'Column',g('RuleColumn_2').Value,'Value',g('Threshold_2').Value)}})}}),...
            struct('Op',g('Comparison_3').Value,'Column',g('RuleColumn_3').Value,'Value',g('Threshold_3').Value)}}));
        assert(~isempty(g('Unwrap_3')));
    end
    function edit(k,v)
        h=g(k); assert(isscalar(h),k); h.Value=v; h.ValueChangedFcn(h,[]);
    end
    function push(k)
        h=g(k); assert(isscalar(h) && strcmp(h.Enable,'on'),k); h.ButtonPushedFcn(h,[]);
    end
    function execute(name)
        edit('Output',name); push('Execute'); assert(strcmp(g('Input1').Value,name),name);
    end
    function capture(k)
        drawnow; pause(.5); exportapp(f,fullfile(folder,[k '.png']));
    end
end

function largeGroups(folder)
f = uifigure('Position',[80 80 950 820],'Name','Synthetic group inspection');
guard = onCleanup(@()delete(f)); host = uigridlayout(f,[1 1]);
g = @(k)findall(f,'Tag',k);
w = vizseekwb.VariableWorkspace; eng = vizseekwb.OperationEngine(w);
key = [ones(112,1);(2:2500)';NaN]; n = numel(key);
label = repmat("sample",n,1); label(end-1)="target"; label(end)=missing;
T = table(key,label,key>2,'VariableNames',{'Key','Label','Valid'});
w.registerOriginal('Synthetic',vizseekwb.DataAdapter('table',T));
p = struct('Keys',["Key","Label"],'Missing','include');
eng.execute('Group','by','Synthetic',p,'Included');
vizseekwb.groupInspector(host,w,'Included',[]);
assert(height(g('GroupSummary').Data)==4 && isempty(g('GroupRecords5')));
push('NextRecords1'); push('NextRecords1'); assert(isequal(g('GroupRecords1').Data.StoredRow,(101:112)'));
push('MoreGroups'); assert(g('GroupSummary').Data.GroupID(1)==5);
search('target'); assert(isequal(g('GroupSummary').Data.GroupID,2500));
search('nobody'); assert(isempty(g('GroupSummary').Data));
search('NaN'); assert(g('GroupSummary').Data.GroupID==2501);
search('#2501'); assert(contains(g('ToggleGroup2501').Text,'Key = NaN'));
x = g('GroupSummary').Data; assert(isnan(x.Key) && x.Label=="[missing]" && x.MissingKey=="Yes");
assert(g('GroupRecords2501').Data.Valid=="No"); drawnow; pause(.5); exportapp(f,fullfile(folder,'missing.png'));
delete(host.Children); p.Missing = 'exclude'; eng.execute('Group','by','Synthetic',p,'Excluded');
vizseekwb.groupInspector(host,w,'Excluded',[]);
assert(g('GroupSummary').Data.Proportion(1)==112/n); search('#0');
assert(g('GroupRecords0').Data.StoredRow==n && isequaln(w.get('Synthetic').Variable.Data,T));
disp('2501 groups, multiple keys, missing, excluded, search, group and record pages PASS')
    function search(v)
        h=g('GroupSearch'); h.Value=v; h.ValueChangedFcn(h,[]);
    end
    function push(k)
        h=g(k); h.ButtonPushedFcn(h,[]);
    end
end
