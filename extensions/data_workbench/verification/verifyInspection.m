function verifyInspection(folder)
% Independent native UI checks for the inspection pages.
if ~isfolder(folder), mkdir(folder); end
f = launchDataWorkbench();
guard = onCleanup(@()dispose(f));
f.Position(3:4) = [1440 900];
g = @(tag)findall(f,'Tag',tag);
original = g('Preview').Data;
edit('Operator','Select'); runStep('Events');
edit('Operator','Mutate'); edit('Mode','duration'); runStep('Durations');
runStep('Half'); push('Undo'); edit('Threshold',.3); runStep('Third');
edit('Operator','Group'); runStep('Grouped');
edit('Operator','Aggregate'); runStep('Totals');
active = g('Input1').Value; cmd = g('Command').Value;
tab('Navigation','History');
assert(size(g('Ledger').Data,1)==11);
for i=6:11
    choose(i); tab('DetailTabs','Parameters'); assert(~isempty(g('Serialized').Value));
    push('OpenMetrics'); assert(numel(g('StepMetrics').Value)>1);
    tab('DetailTabs','Records');
    if i==8, assert(height(g('RecordsTable').Data)==6); end
    if i==11
        edit('RecordGroup',1); assert(ismember('OriginalRow',g('RecordsTable').Data.Properties.VariableNames));
        capture('contributors');
    end
end
choose(8); assert(strcmp(g('Ledger').Data{8,5},'Branch'));
edit('HistoryOperator','Filter'); assert(size(g('Ledger').Data,1)==2);
choose(1); tab('DetailTabs','Records'); capture('branch');
push('InspectOutput'); assert(strcmp(g('AuditSource').Value,'Half'));
push('Generator'); assert(contains(string(g('StepInfo').Value{2}),'Half'));
assert(strcmp(active,g('Input1').Value) && isequal(cmd,g('Command').Value));
push('ReviseHistory'); assert(g('Threshold').Value==.5 && strcmp(g('Input1').Value,'Durations'));
edit('Input1','ChildEye'); assert(isequaln(original,g('Preview').Data));
disp('A/C PASS: five operators, records, read-only navigation and branch revision')
close(f);
f = launchDataWorkbench('temporal'); guard2 = onCleanup(@()dispose(f));
g = @(tag)findall(f,'Tag',tag);
edit('Input1','X'); edit('Operator','Select'); runStep('Keep'); push('Undo');
edit('Operator','Match'); edit('Mode','key'); edit('Input2','Y'); edit('Limit',1);
edit('Output','Pairs'); push('Execute');
assert(strcmp(g('Redo').Enable,'on') && g('Limit').Value==1);
push('InspectStep'); edit('Technical',true);
assert(contains(join(string(g('ErrorDetails').Value)),'VizSeek:Limit')); capture('failure');
tab('Navigation','Operations'); assert(g('Limit').Value==1);
edit('Limit',50); push('Execute'); assert(strcmp(g('Input1').Value,'Pairs'));
tab('Navigation','History'); assert(size(g('Ledger').Data,1)==3);
edit('HistoryStatus','failed'); assert(size(g('Ledger').Data,1)==1);
disp('B PASS: failure detail, Redo, original draft and corrected request')
close(f);
f = launchDataWorkbench('audit'); guard3 = onCleanup(@()dispose(f));
g = @(tag)findall(f,'Tag',tag); original = g('Preview').Data;
f.Position(3:4) = [1050 760]; tab('Navigation','Data Audit');
assert(contains(g('AuditStatus').Text,'Metadata only')); push('AuditRun');
assert(contains(g('AuditStatus').Text,'Full audit'),g('AuditStatus').Text);
a = g('Audit1').Data; assert(a.Observation(a.Check=="Negative durations")=="1");
capture('audit'); tab('AuditViews','Columns'); assert(g('Audit2').Data.Missing(3)==1);
tab('Navigation','Operations'); assert(isequaln(original,g('Preview').Data));
assert(strcmp(g('Undo').Enable,'off'));
close(f);
f = launchDataWorkbench('large'); guard4 = onCleanup(@()dispose(f));
g = @(tag)findall(f,'Tag',tag);
tab('Navigation','Data Audit'); assert(contains(g('AuditStatus').Text,'Metadata only'));
push('AuditRun'); disp(g('AuditStatus').Text); tab('AuditViews','Columns');
assert(g('Audit2').Data.DistinctValid(1)==1000000); capture('million');
tab('AuditViews','Data preview'); push('AuditNext3'); assert(g('Audit3').Data.TimeSec(1)==50);
disp('E PASS: exact audit and paged inspection through 1 million rows')
drawnow; pause(1)
    function tab(tag,name)
        h = g(tag); h.SelectedTab = findall(h,'Title',name); h.SelectionChangedFcn(h,[]);
    end
    function choose(row)
        h = g('Ledger'); h.CellSelectionCallback(h,struct('Indices',[row 1]));
    end
    function edit(tag,v)
        h = g(tag); h.Value = v; h.ValueChangedFcn(h,[]);
    end
    function push(tag)
        h = g(tag); assert(strcmp(h.Enable,'on'),tag); h.ButtonPushedFcn(h,[]);
    end
    function runStep(name)
        edit('Output',name); push('Execute'); assert(strcmp(g('Input1').Value,name));
    end
    function capture(name)
        drawnow; pause(.6); exportapp(f,fullfile(folder,[name '.png']));
    end
end

function dispose(f)
if isvalid(f), delete(f); end
end
