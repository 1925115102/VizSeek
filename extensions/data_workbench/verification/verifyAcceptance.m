function verifyAcceptance(folder)
% Real controls, synthetic fixtures. No external data.
if ~isfolder(folder), mkdir(folder); end
f = launchDataWorkbench('temporal'); guard = onCleanup(@()delete(f));
f.Position(3:4) = [1440 900];
g = @(tag)findall(f,'Tag',tag);
init('Observation','Slice','relative','Anchor');
fill('Offsets',{0,3}); execute('Clips');
init('Clips','Sequence','next'); execute('NextEvents');
init('NextEvents','Group','by'); push('Remove'); h = g('Available'); h.Value = 'WindowID';
push('Add'); execute('WindowGroups');
init('WindowGroups','Aggregate','summary'); edit('Method','countValid'); edit('Column','Neighbor');
execute('Counts'); assert(isequal(g('Preview').Data.N,[1;0]));
saved = g('History').Data; command = g('Command').Value;
show('Provenance'); t = g('TraceLinks').Data; assert(isequal(t.Contributes,[true;false]));
assert(isequal(t.EffectiveEnd,[1.5;4])); capture('aggregate');
follow(1); follow(1);
t = g('TraceLinks').Data; assert(isequal(t.Role,["Current";"Next"]));
capture('sequence'); follow(2); t = g('TraceLinks').Data;
assert(t.OriginalEnd(1)==4.5 && t.EffectiveEnd(1)==4 && t.Source(2)=="Anchor");
capture('original');
push('TraceStep'); d = g('DetailTabs'); d.SelectedTab = findall(d,'Title','Parameters'); d.SelectionChangedFcn(d,[]);
assert(contains(join(string(g('Serialized').Value)),'Offsets'));
nav = g('Navigation'); nav.SelectedTab = findall(nav,'Title','Operations'); nav.SelectionChangedFcn(nav,[]);
push('TraceBack'); push('TraceBack'); push('TraceBack');
assert(strcmp(g('Input1').Value,'Counts') && isequal(saved,g('History').Data) && isequal(command,g('Command').Value));
push('Undo'); push('Redo'); assert(isequal(saved,g('History').Data));
init('X','Match','temporal','Y'); edit('UseCategory',true); edit('Selection','first');
edit('OrderBy','OnsetSec'); execute('Pairs');
init('Pairs','Filter','where'); edit('RuleColumn','L_Code'); edit('Comparison','ge'); edit('Threshold',2);
execute('Kept'); init('Kept','Mutate','constant'); execute('Marked');
init('Marked','Aggregate','summary'); execute('MatchedN'); show('Provenance');
follow(1); follow(1); follow(1); t = g('TraceLinks').Data;
assert(isequal(t.Source,["X";"Y"]) && isequal(t.OriginalRow,[2;2]));
f.Position(3:4) = [1050 760]; capture('compact');
init('Behavior','Mutate','duration'); execute('Timed');
init('Timed','Group','by'); execute('Categories');
init('Categories','Aggregate','summary'); edit('Method','sum'); edit('Column','Duration'); edit('StatName','Seconds');
push('NewExpr'); execute('Budget');
assert(isequal(g('Preview').Data.Seconds,[3;.5]) && isequal(g('Preview').Data.N,[3;1]));
disp('Trace UI PASS: nested windows, contributors, clipped records, dual roles, history and E budget')
drawnow; pause(.6)
    function init(input,op,mode,right)
        show('Table'); edit('Input1',input); edit('Operator',op); edit('Mode',mode);
        if nargin>3, edit('Input2',right); end
    end
    function edit(tag,v)
        h = g(tag); h.Value = v; h.ValueChangedFcn(h,[]);
    end
    function fill(tag,a)
        h = g(tag); h.Data = a; h.CellEditCallback(h,[]);
    end
    function push(tag)
        h = g(tag); assert(strcmp(h.Enable,'on'),tag); h.ButtonPushedFcn(h,[]);
    end
    function execute(name)
        edit('Output',name); push('Execute'); assert(strcmp(g('Input1').Value,name));
    end
    function show(name)
        t = g('PreviewTabs'); t.SelectedTab = findall(t,'Title',name); t.SelectionChangedFcn(t,[]);
    end
    function follow(j)
        h = g('TraceLinks'); h.CellSelectionCallback(h,struct('Indices',[j 1])); push('TraceFollow');
    end
    function capture(name)
        drawnow; pause(.6); exportapp(f,fullfile(folder,[name '.png']));
    end
end
