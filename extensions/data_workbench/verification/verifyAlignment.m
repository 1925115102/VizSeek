function verifyAlignment(folder)
if ~isfolder(folder), mkdir(folder); end
f = launchDataWorkbench('alignment'); cleanup = onCleanup(@()delete(f));
f.Position(3:4) = [1480 940];
g = @(tag)findall(f,'Tag',tag);
edit('AlignCodes','1,,2'); assert(strcmp(g('AlignRun').Enable,'off'));
edit('AlignCodes','[1,2,3]');
capture('draft');
push('AlignRun'); disp(g('AlignStatus').Value);
assert(height(g('AlignRegistry').Data)==7 && height(g('AlignCoverage').Data)==6);
capture('registry');
views = g('AlignViews');
view('Aligned data'); assert(g('AlignRows').Data.Clipped(3));
capture('interval');
edit('AlignSource','ObjectSize'); assert(height(g('AlignRows').Data)==40);
capture('samples');
view('Timeline'); assert(~isempty(g('AlignAxis').Children));
capture('timeline');
edit('AlignWindow',7); assert(all(g('AlignCoverage').Data.Coverage=="invalid"));
push('Undo'); assert(strcmp(g('Redo').Enable,'on'));
edit('AlignOutput','Aligned'); push('AlignRun');
assert(contains(string(g('AlignStatus').Value(1)),'failed') && strcmp(g('Redo').Enable,'on'));
push('Redo'); push('AlignRevise'); edit('AlignKind','interval'); edit('AlignOrigin','offset');
push('AlignRun'); disp(g('AlignStatus').Value);
assert(numel(g('AlignSaved').Items)==2 && g('AlignRegistry').Data.ReferenceSec(1)==2);
edit('AlignSaved','Aligned'); assert(g('AlignRegistry').Data.ReferenceSec(1)==1);
push('AlignHistory'); assert(strcmp(g('Navigation').SelectedTab.Title,'History'));
capture('history');
disp('Alignment callbacks, timeline, coverage, branching, redo after failure and history PASS')
    function edit(tag,v)
        h=g(tag); h.Value=v;
        if ~isempty(h.ValueChangedFcn), h.ValueChangedFcn(h,[]); end
    end
    function push(tag)
        h=g(tag); h.ButtonPushedFcn(h,[]);
    end
    function view(txt)
        views.SelectedTab=findall(views,'Title',txt);
        views.SelectionChangedFcn(views,[]);
    end
    function capture(key)
        drawnow; pause(.6); exportapp(f,fullfile(folder,[key '.png']));
    end
end
