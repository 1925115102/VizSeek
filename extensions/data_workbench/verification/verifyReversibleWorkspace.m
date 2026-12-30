function verifyReversibleWorkspace(folder)
% Synthetic UI integration checks using the actual controls and callbacks.
if ~isfolder(folder), mkdir(folder); end
f = launchDataWorkbench();
guard = onCleanup(@()dispose(f));
get = @(tag)findall(f,'Tag',tag);
f.Position(3:4) = [1440 900];
tableView = get('Preview'); input = get('Input1');
log = get('History'); output = get('Output');
assert(strcmp(input.Value,'ChildEye') && strcmp(get('Delete').Enable,'off'));
original = tableView.Data;
output.Value = 'Durations'; push('Execute');
assert(strcmp(input.Value,'Durations') && height(tableView.Data)==18);
assert(strcmp(get('Operator').Value,'Filter'));
threshold = get('Threshold'); threshold.Value = .5; threshold.ValueChangedFcn(threshold,[]);
assert(size(log.Data,1)==6);
output.Value = 'AtLeast_05'; push('Execute');
assert(height(tableView.Data)==12);
assert(strcmp(input.Value,'AtLeast_05'));
push('Undo');
assert(strcmp(input.Value,'Durations') && strcmp(get('Redo').Enable,'on'));
assert(strcmp(log.Data{1,5},'Undone'));
threshold = get('Threshold'); threshold.Value = .8;
push('Revise');
threshold = get('Threshold'); assert(threshold.Value==.5 && ~strcmp(output.Value,'AtLeast_05'));
threshold.Value = .3; threshold.ValueChangedFcn(threshold,[]);
output.Value = 'AtLeast_05'; output.ValueChangedFcn(output,[]);
assert(strcmp(get('Execute').Enable,'off') && strcmp(input.Value,'Durations'));
assert(strcmp(get('Redo').Enable,'on'));
output.Value = 'AtLeast_03'; output.ValueChangedFcn(output,[]); push('Execute');
assert(height(tableView.Data)==15 && strcmp(log.Data{1,5},'Active'));
assert(strcmp(log.Data{2,5},'Branch') && strcmp(get('Redo').Enable,'off'));
capture('branches');
choose('AtLeast_05');
views = get('PreviewTabs');
show('Provenance');
prov = get('Provenance');
assert(strcmp(prov.Data{1,2},'Duration >= 0.5'));
choose('AtLeast_03');
assert(strcmp(prov.Data{1,2},'Duration >= 0.3'));
capture('provenance');
show('Table');
push('Undo'); push('Undo');
assert(strcmp(input.Value,'ChildEye') && isequal(tableView.Data,original));
assert(strcmp(get('Undo').Enable,'off'));
push('Redo'); push('Redo');
assert(strcmp(input.Value,'AtLeast_03') && height(tableView.Data)==15);
assert(size(log.Data,1)==8);
log.CellSelectionCallback(log,struct('Indices',[2 1]));
push('Revise');
threshold = get('Threshold'); assert(threshold.Value==.5 && strcmp(input.Value,'Durations'));
f.Position(3:4) = [1050 760];
capture('revise');
choose('Durations'); push('Delete');
assert(contains(string(get('StatusSummary').Value{1}),'Still used'));
assert(strcmp(input.Value,'Durations'));
close(f);
disp('Branches, revision, failure, role inspection, protected deletion and navigation passed')
empty = launchDataWorkbench('empty');
emptyGuard = onCleanup(@()dispose(empty));
assert(strcmp(findall(empty,'Tag','Execute').Enable,'off'));
assert(isempty(findall(empty,'Tag','Preview').Data));
close(empty);
large = launchDataWorkbench('large');
largeGuard = onCleanup(@()dispose(large));
large.Position(3:4) = [1250 810];
sizes = findall(large,'Tag','PageSize');
view = findall(large,'Tag','Preview');
for k=[50 100 500 1000]
    sizes.Value = num2str(k); sizes.ValueChangedFcn(sizes,[]);
    assert(height(view.Data)==k);
    last = findall(large,'Tag','Last'); last.ButtonPushedFcn(last,[]);
    assert(view.Data.TimeSec(end)==999999 && height(view.Data)==k);
    first = findall(large,'Tag','First'); first.ButtonPushedFcn(first,[]);
    assert(view.Data.TimeSec(1)==0);
end
last.ButtonPushedFcn(last,[]);
drawnow; pause(.8); exportapp(large,fullfile(folder,'million.png'));
close(large);
disp('Empty and million-row UI checks passed')

    function show(name)
        views.SelectedTab = findall(views,'Title',name);
        views.SelectionChangedFcn(views,[]);
    end

    function choose(name)
        tree = get('WorkspaceTree');
        node = findall(tree,'Text',name);
        tree.SelectedNodes = node;
        tree.SelectionChangedFcn(tree,struct('SelectedNodes',node));
    end

    function push(tag)
        button = get(tag);
        assert(strcmp(button.Enable,'on'),tag);
        button.ButtonPushedFcn(button,[]);
    end

    function capture(name)
        drawnow; pause(.8); exportapp(f,fullfile(folder,[name '.png']));
    end
end

function dispose(fig)
if isvalid(fig), delete(fig); end
end

