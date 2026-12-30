function verifyResearcherUI(folder)
% Real callbacks and independent execution over synthetic examples.
if ~isfolder(folder), mkdir(folder); end
f = launchDataWorkbench(); guard = onCleanup(@()delete(f));
f.Position(3:4) = [1440 940];
g = @(k)findall(f,'Tag',k); raw = g('Preview').Data;
w = vizseekwb.VariableWorkspace; engine = vizseekwb.OperationEngine(w);
w.registerOriginal('ChildEye',vizseekwb.DataAdapter('cevent',[raw.OnsetSec raw.OffsetSec raw.Code],struct('TrialID',1,'SubjectID',1)));
edit('Operator','Filter');
assert(isequal(string(g('Comparison').ItemsData(:))',["eq","ne","gt","ge","lt","le","in","range","ismissing"]));
assert(isequal(string(g('Comparison').Items(:))',["= Equal to","≠ Not equal to","> Greater than","≥ Greater than or equal to","< Less than","≤ Less than or equal to","In list","Between","Is missing"]));
edit('Comparison','le'); edit('Threshold',3);
assert(strcmp(g('RuleTitle').Text,'Rule 1: CategoryID ≤ 3')); capture('filter');
push('Or'); edit('Comparison_2','eq'); edit('Threshold_2',1); push('And_2'); edit('Comparison_3','ismissing'); push('Not_3');
msg = join(string(g('Expected').Value)); assert(all(contains(msg,"OR")) && contains(msg,"AND") && contains(msg,"NOT"));
capture('logic'); execute('Rules'); assert(height(g('Preview').Data)==18);
push('Revise'); assert(isequal(msg,join(string(g('Expected').Value))));
edit('Input1','ChildEye'); edit('Operator','Group'); execute('Grouped');
assert(strcmp(g('GroupView').Value,'Grouped results'));
summary = g('GroupSummary').Data;
assert(isequal(summary.Records,[6;6;6]) && all(summary.Proportion==1/3)); capture('group');
hist = g('History').Data;
assert(isequal(summary.MissingKey,repmat("No",3,1)));
for i=1:3
    rows = g(sprintf('GroupRecords%d',i)).Data;
    assert(isequal(rows.StoredRow,(i:3:18)') && all(rows.Code==i));
    if i==1, capture('members'); end
end
edit('GroupView','Original Order');
assert(isequal(raw,g('Preview').Data) && isequal(hist,g('History').Data));
edit('Operator','Aggregate'); execute('Counted');
assert(isequal(g('Preview').Data.N,[6;6;6])); push('Undo'); assert(strcmp(g('Input1').Value,'Grouped'));
push('Undo'); assert(strcmp(g('Input1').Value,'ChildEye'));
disp('FILTER AND GROUP PASS')
catalog = vizseekwb.operatorRegistry('Sequence');
for spec = catalog.Modes
    edit('Input1','ChildEye'); edit('Operator','Sequence'); edit('Mode',char(spec.Name));
    p = spec.Example; name = ['S_' char(spec.Name)];
    if isfield(p,'Columns')
        push('SuggestNames'); p.Names = "NextCategoryID";
        if spec.Name=="previous", p.Names = "PreviousCategoryID"; end
        assert(contains(join(string(g('Expected').Value)),p.Names));
    elseif spec.Name=="gap"
        push('SuggestNames'); p.Name = 'GapSec';
    end
    if spec.Name=="previous", capture('sequence'); end
    tab('Schematic'); capture(char(spec.Name)); tab('Table');
    ref = engine.execute('Sequence',spec.Name,'ChildEye',p,name);
    execute(name); actual = g('Preview').Data;
    assert(isequaln(actual,ref.Variable.Data),name);
    if spec.Name=="previous"
        assert(isnan(actual.PreviousCategoryID(1))); push('Revise');
        assert(strcmp(g('Names').Data{1},'PreviousCategoryID'));
    elseif spec.Name=="next"
        assert(isnan(actual.NextCategoryID(end)));
    end
    disp(name)
end
edit('Input1','ChildEye'); edit('Operator','Sequence'); edit('UsePartition',true);
assert(strcmp(g('Partition').Data{1},'CategoryID'));
push('SuggestNames'); tab('Schematic'); capture('partition'); tab('Table'); execute('Within');
x = g('Preview').Data.PreviousCategoryID;
assert(all(isnan(x(1:3))) && isequal(x(4:end),raw.Code(4:end)));
edit('Input1','ChildEye'); assert(isequal(raw,g('Preview').Data));
edit('Operator','Sequence');
fill('Names',{'ManualChoice'}); fill('Columns',{'OnsetSec'});
assert(strcmp(g('Names').Data{1},'ManualChoice'));
assert(contains(g('SuggestNames').Text,'PreviousOnsetSec'));
fill('Names',{'Code'}); assert(strcmp(g('Execute').Enable,'off'));
fill('Names',{'ManualChoice'}); execute('Custom'); push('Revise');
assert(strcmp(g('Names').Data{1},'ManualChoice'));
edit('Input1','ChildEye'); edit('Operator','Filter'); edit('Comparison','range');
edit('High',3); edit('Low',1); edit('Inclusive1',false);
assert(contains(join(string(g('Expected').Value)),'1 < CategoryID ≤ 3'));
execute('Bounds'); assert(height(g('Preview').Data)==12); push('Revise');
assert(~g('Inclusive1').Value && g('Inclusive2').Value && strcmp(g('RuleColumn').Value,'Code'));
edit('Input1','ChildEye'); edit('Operator','Mutate'); edit('Mode','constant');
edit('Name','CategoryID'); execute('Collision');
edit('Operator','Filter'); h = g('RuleColumn');
assert(strcmp(h.Items{strcmp(h.ItemsData,'Code')},'CategoryID (behavior)'));
assert(strcmp(h.Items{strcmp(h.ItemsData,'CategoryID')},'CategoryID'));
edit('RuleColumn','CategoryID'); edit('Comparison','eq'); edit('Threshold',1);
execute('UserColumn'); assert(height(g('Preview').Data)==18);
disp('CUSTOM NAMES, ALIAS COLLISION AND ENDPOINTS PASS')
disp('RESEARCH UI PASS')
    function fill(k,values)
        h = g(k); h.Data = values; h.CellEditCallback(h,[]);
    end
    function tab(k)
        t = g('PreviewTabs'); t.SelectedTab = findall(t,'Title',k); t.SelectionChangedFcn(t,[]);
    end
    function edit(k,v)
        h = g(k); h.Value = v; h.ValueChangedFcn(h,[]);
    end
    function push(k)
        h = g(k); assert(strcmp(h.Enable,'on'),k); h.ButtonPushedFcn(h,[]);
    end
    function execute(name)
        edit('Output',name); push('Execute'); assert(strcmp(g('Input1').Value,name),name);
    end
    function capture(k)
        drawnow; pause(.5); exportapp(f,fullfile(folder,[k '.png']));
    end
end
