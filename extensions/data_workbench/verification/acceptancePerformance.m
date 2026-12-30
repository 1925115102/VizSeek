function acceptancePerformance(folder)
% Single-run elapsed seconds, no participant data. Logical sizes are not RSS peaks.
if ~isfolder(folder), mkdir(folder); end
result = cell(0,5);
for n = [1000 10000 100000 1000000]
    w = vizseekwb.VariableWorkspace;
    i = (0:n-1)';
    T = table(i,i/10,i/10+.2,mod(i,50)+1,mod(floor(i/50),4)+1,...
        categorical(mod(i,5)),repmat("object",n,1),sin(i),...
        'VariableNames',{'ID','Start','Stop','SubjectID','TrialID','Category','Label','Score'});
    T.Score(1:17:end) = NaN;
    T.Label(2:2:end) = "person";
    T.Properties.VariableUnits = {'','s','s','','','','',''};
    original = w.registerOriginal('Mixed',vizseekwb.DataAdapter('table',T));
    s = vizseekwb.AnalysisSession(w);
    ticID = tic; s.select('Mixed'); saveTime('Select variable',n,toc(ticID),0);
    ticID = tic; chunk = s.preview(ceil(n/50),50); saveTime('Prepare last 50',n,toc(ticID),bytes(chunk));
    ticID = tic; a = vizseekwb.auditVariable(original,true); saveTime('Full audit',n,toc(ticID),0);
    assert(a.Columns.DistinctValid(6)==5 && a.Columns.DistinctValid(7)==2);
    ticID = tic; grouped = s.execute('Group','by','Mixed',struct('Keys',["SubjectID","TrialID"],'Missing','error'),'G');
    saveTime('Group execution',n,toc(ticID),bytes(grouped));
    ticID = tic; chunk = vizseekwb.analysisPage(grouped,struct(),'',0,1);
    saveTime('Group inspection',n,toc(ticID),bytes(chunk));
    a = struct('Name','Avg','Column','Score','Method','mean');
    ticID = tic; [agg,r] = s.execute('Aggregate','summary','G',struct('Expressions',{{a}}),'A');
    saveTime('Aggregate execution',n,toc(ticID),bytes(agg));
    ticID = tic; chunk = vizseekwb.analysisPage(agg,r.Diagnostics.Handler,'Avg',1,1);
    saveTime('Contributor page',n,toc(ticID),bytes(chunk));
    ticID = tic; chunk = vizseekwb.tracePage(w,'A',1,'Avg',1);
    saveTime('Provenance page',n,toc(ticID),bytes(chunk));
    ticID = tic; x = vizseekwb.operationDetail(s,2); saveTime('Diagnostics',n,toc(ticID),bytes(x));
    ticID = tic; s.undo(); saveTime('Undo',n,toc(ticID),0);
    ticID = tic; s.redo(); saveTime('Redo',n,toc(ticID),0);
    assert(s.ActiveID==agg.ID && numel(s.Engine.History)==2);
    if n<=100000
        m = struct('SubjectID',1,'TrialID',1);
        w.registerOriginal('Events',vizseekwb.DataAdapter('event',[i i+.5],m));
        bounds = [(0:49)' (1:50)']*(n/50);
        ticID = tic; [slice,r] = s.execute('Slice','absolute','Events',struct('Policy','clip','Bounds',bounds),'S');
        saveTime('Slice execution',n,toc(ticID),bytes(slice));
        ticID = tic; chunk = vizseekwb.temporalPage(slice,r.Diagnostics.Handler,'Windows',1);
        saveTime('Registry page',n,toc(ticID),bytes(chunk));
        w.registerOriginal('Keys',vizseekwb.DataAdapter('table',table(i,mod(i,50)+1,'VariableNames',{'ID','SubjectID'})));
        p = struct('Join','inner','Keys',["ID" "ID"],'Reuse','allow','Limit',n);
        ticID = tic; [pairs,r] = s.execute('Match','key',["Mixed","Keys"],p,'Pairs');
        saveTime('Key Match execution',n,toc(ticID),bytes(pairs));
        ticID = tic; chunk = vizseekwb.temporalPage(pairs,r.Diagnostics.Handler,'Match links',1);
        saveTime('Match page',n,toc(ticID),bytes(chunk));
    end
    disp(n)
    write();
end
w = vizseekwb.VariableWorkspace;
w.registerOriginal('Source',vizseekwb.DataAdapter('cont',[(1:1000)' (1:1000)']));
s = vizseekwb.AnalysisSession(w);
retained = 0;
for j=1:250
    p = struct('Condition',struct('Op','ge','Column','Value','Value',j));
    ticID = tic; e = s.execute('Filter','where','Source',p,"Out"+j); elapsed = toc(ticID);
    retained = retained+bytes(e);
    s.undo();
    if ismember(j,[1 50 100 250])
        history = s.Engine.History;
        result(end+1,:) = {'Session','Branch execution',j,elapsed,retained}; %#ok<AGROW>
        ticID = tic; vizseekwb.historyPage(s,strings(1,4),ceil(j/20)); saveTime('History page',j,toc(ticID),bytes(history));
        ticID = tic; vizseekwb.historyPage(s,["","","Out"+j,""],1); saveTime('Filtered history',j,toc(ticID),0);
    end
end
assert(height(w.list())==251);
write();
f = launchDataWorkbench('large'); guard = onCleanup(@()delete(f));
f.Position(3:4) = [1440 900]; drawnow; pause(.5);
h = findall(f,'Tag','Last'); ticID = tic; h.ButtonPushedFcn(h,[]);
saveTime('UI last page callback',1e6,toc(ticID),0);
ticID = tic; drawnow; saveTime('UI drawnow after page',1e6,toc(ticID),0);
assert(findall(f,'Tag','Preview').Data.TimeSec(end)==999999);
ticID = tic; exportapp(f,fullfile(folder,'page.png')); saveTime('UI exportapp',1e6,toc(ticID),0);
write(); disp('PERFORMANCE PASS')
    function saveTime(task,count,timer,logicalSize)
        result(end+1,:) = {'Synthetic',task,count,timer,logicalSize};
    end
    function write()
        writetable(cell2table(result,'VariableNames',{'Scope','Task','Size','Seconds','LogicalBytes'}),fullfile(folder,'measurements.csv'));
    end
end
function nbytes = bytes(value) %#ok<INUSD>
info = whos('value'); nbytes = info.bytes;
end


