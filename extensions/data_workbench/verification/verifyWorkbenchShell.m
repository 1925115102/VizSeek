function verifyWorkbenchShell(folder)
% Visible-window smoke test, independent of the analytical unit-test suite.
% Exercise native callback handles after changing the corresponding values.
if ~isfolder(folder), mkdir(folder); end
sentinel = uifigure('Visible','off','Name','Isolation control');
guard = onCleanup(@()dispose(sentinel));
f = launchDataWorkbench();
cleanup = onCleanup(@()dispose(f));
findTag = @(tag)findall(f,'Tag',tag);
assert(strcmp(f.Visible,'on') && strcmp(f.Resize,'on'));
nav = findTag('Navigation');
for tab = nav.Children(:)'
    nav.SelectedTab = tab;
    drawnow
    assert(nav.SelectedTab==tab);
end
nav.SelectedTab = findall(nav,'Type','uitab','Title','Operations');
op = findTag('Operator'); mode = findTag('Mode');
items = vizseekwb.operatorRegistry();
assert(isequal(string(op.Items(:)),[items.Name]'));
for item = items
    op.Value = char(item.Name); op.ValueChangedFcn(op,[]);
    assert(isequal(string(mode.ItemsData(:)),[item.Modes.Name]'));
    for spec = item.Modes
        mode.Value = char(spec.Name); mode.ValueChangedFcn(mode,[]);
        assert(strcmp(findTag('Input2').Visible,'on')==(spec.InputCount==2));
        text = join(string(findTag('Command').Value));
        assert(contains(text,item.Name) && contains(text,spec.Name));
    end
end
assert(strcmp(findTag('Execute').Enable,'on'));
disp('Navigation, 8 operators and 34 modes passed')
tree = findTag('WorkspaceTree'); preview = findTag('Preview');
views = findTag('PreviewTabs');
checked = 0;
leaves = findall(tree,'Type','uitreenode');
for name = string({leaves.Text})
    leaf = findall(tree,'Text',name);
    if isempty(leaf.NodeData), continue; end
    choose(leaf);
    checked = checked+1;
    for tab = views.Children(:)'
        views.SelectedTab = tab;
        views.SelectionChangedFcn(views,[]);
        if strcmp(tab.Title,'Schematic')
            assert(isvalid(findTag('Schematic')));
        elseif strcmp(tab.Title,'Table')
            assert(height(preview.Data)<=50);
        else
            assert(~isempty(findTag(tab.Title).Data));
        end
    end
end
assert(checked==11);
showTab('Table');
search = findTag('Search');
search.Value = 'signal'; search.ValueChangedFcn(search,[]);
leaves = findall(tree,'Type','uitreenode');
assert(numel(leaves)==5);
choose(findall(tree,'Text','Demo_Signal'));
assert(height(preview.Data)==50 && preview.Data.TimeSec(1)==0);
next = findTag('Next'); prev = findTag('Previous');
next.ButtonPushedFcn(next,[]);
assert(preview.Data.TimeSec(1)==2.5);
for j=1:3, next.ButtonPushedFcn(next,[]); end
assert(height(preview.Data)==40 && strcmp(next.Enable,'off'));
prev.ButtonPushedFcn(prev,[]);
assert(preview.Data.TimeSec(1)==7.5);
search.Value = ''; search.ValueChangedFcn(search,[]);
disp('Demo previews, search, page navigation passed')
op.Value = 'Slice'; op.ValueChangedFcn(op,[]);
mode.Value = 'relative'; mode.ValueChangedFcn(mode,[]);
choose(findall(tree,'Text','Demo_GazeEvents'));
f.Position(3:4) = [1440 900]; drawnow; pause(1);
assert(isequal(preview.Data.Code(1:3),[1;2;1]));
exportapp(f,fullfile(folder,'operations.png'));
large = preview.Position(3);
f.Position(3:4) = [1050 760]; drawnow; pause(1);
assert(preview.Position(3)<large && preview.Position(3)>360);
assert(isequal(op.Parent.Parent.Layout.Column,3));
assert(op.Parent.RowHeight{10}==128);
choose(findall(tree,'Text','Demo_Signal'));
next.ButtonPushedFcn(next,[]);
op.Value = 'Filter'; op.ValueChangedFcn(op,[]);
drawnow; pause(1);
exportapp(f,fullfile(folder,'compact.png'));
f.Position(3:4) = [1300 860];
choose(findall(tree,'Text','Demo_Counts'));
showTab('Provenance');
op.Value = 'Aggregate'; op.ValueChangedFcn(op,[]);
drawnow; pause(1);
exportapp(f,fullfile(folder,'provenance.png'));
close(f);
assert(~isvalid(f) && isvalid(sentinel));
disp('Resize, exportapp and independent close passed')

    function choose(node)
        tree.SelectedNodes = node;
        tree.SelectionChangedFcn(tree,struct('SelectedNodes',node));
    end

    function showTab(name)
        views.SelectedTab = findall(views,'Title',name);
        views.SelectionChangedFcn(views,[]);
    end
end

function dispose(f)
if isvalid(f), delete(f); end
end






