function tests = testAlignment
tests = functiontests(localfunctions);
end

function [s,p,inputs] = setupDemo()
w = vizseekwb.VariableWorkspace;
vizseekwb.alignmentDemo(w);
s = vizseekwb.AnalysisSession(w);
s.select('ParentNaming');
p = struct('Window','onset','Origin','onset','Offsets',[-2 3],'Policy','clip','Categories',[1 2 3]);
inputs = w.list().Name';
end

function e = align(s,p,names,name)
e = s.execute('Workflow','eventAlignment',names,p,name);
end

function testDirectSlice(t)
[s,p,names] = setupDemo();
w = s.Workspace;
e = align(s,p,names,'Result');
W = e.Variable.Data;
verifyEqual(t,W.WindowID,(1:7)');
f.Condition = struct('Op','in','Column','Code','Value',p.Categories);
s.execute('Filter','where',names(1),f,'Selected');
params = struct('Policy','clip','Reference','onset','Offsets',[-2 3], ...
    'TrialBounds',repmat([0 12],7,1),'RelativeTime',true);
for j=2:6
    src = names(j);
    direct = s.execute('Slice','relative',[src "Selected"],params,"S"+j);
    S = direct.Variable.Metadata.Workbench.Slice;
    b = e.Variable.Metadata.Alignment(j-1);
    verifyEqual(t,b.WindowID,S.WindowID);
    verifyEqual(t,b.SourceRow,S.SourceRows);
    verifyEqual(t,b.Clipped,S.Clipped);
    verifyEqual(t,S.Registry.Requested,[W.RequestedStart W.RequestedEnd]);
    verifyEqual(t,S.Origin,W.ReferenceSec);
    if j<5
        verifyEqual(t,b.Relative,direct.Variable.Data{:,{'RelativeOnsetSec','RelativeOffsetSec'}});
    else
        verifyEqual(t,b.Relative,direct.Variable.Data.RelativeTimeSec);
    end
end
T = vizseekwb.alignedPage(w,'Result','ChildGaze',1,1);
verifyEqual(t,T.OriginalOffsetSec,[1;2;5]);
verifyEqual(t,T.EffectiveOffsetSec,[1;2;4]);
verifyEqual(t,T.RelativeOnsetSec,[-1;0;1]);
verifyEqual(t,T.SourceRow,[1;2;3]);
verifyEqual(t,T.SourceID,repmat(w.get('ChildGaze').ID,3,1));
T = vizseekwb.alignedPage(w,'Result','ObjectSize',1,1);
verifyEqual(t,nnz(isnan(T.Value)),5);
verifyEqual(t,T.RelativeTimestampSec,T.TimestampSec-1);
end

function testIdentityCoverage(t)
[s,p,names] = setupDemo(); w = s.Workspace;
e = align(s,p,names,'R'); W = e.Variable.Data;
verifyTrue(t,W.TrialClipped(1) && ~W.Valid(7));
verifyEqual(t,W.RequestedStart(1),-1);
verifyEqual(t,W.EffectiveStart(1),0);
for j=1:7
    for source=names(2:end)
        [T,C] = vizseekwb.alignedPage(w,'R',source,j,1);
        if j==7, verifyEqual(t,C.Coverage,"invalid"); end
        if ~isempty(T)
            verifyTrue(t,all(T.SubjectID==W.SubjectID(j) & T.TrialID==W.TrialID(j) & T.WindowID==j));
        end
    end
end
[~,c] = vizseekwb.alignedPage(w,'R','GazeSamples',3,1);
verifyEqual(t,c.Coverage,"partial"); verifyEqual(t,c.CoveredSec,3);
[~,c] = vizseekwb.alignedPage(w,'R','ChildGaze',6,1);
verifyTrue(t,c.Available && c.Rows==0 && c.Coverage=="unknown");
[~,c] = vizseekwb.alignedPage(w,'R','Unavailable',1,1);
verifyTrue(t,~c.Available && c.Rows==0 && c.Coverage=="unavailable");
end

function testOverlapAndLineage(t)
[s,p,names] = setupDemo(); w = s.Workspace;
p.Categories = [2 1];
e = align(s,p,names,'R');
verifyEqual(t,e.Variable.Data.BaseRow,[1;2;3;4;5;7]);
T = vizseekwb.alignedPage(w,'R','ChildGaze',1,1);
U = vizseekwb.alignedPage(w,'R','ChildGaze',2,1);
verifyEqual(t,T.SourceRow,U.SourceRow);
verifyEqual(t,T.Uses,[2;3;3]);
link = vizseekwb.tracePage(w,'R',6,'',1);
verifyEqual(t,link.OriginalRow,7); verifyEqual(t,link.WindowID,"6");
g = s.execute('Group','by','R',struct('Keys','SubjectID','Missing','error'),'Grouped');
verifyFalse(t,isfield(g.Variable.Metadata,'Alignment'));
verifyEqual(t,g.Variable.Data,e.Variable.Data);
end

function testReversible(t)
[s,p,names] = setupDemo(); w = s.Workspace; raw = w.get(names(1));
e = align(s,p,names,'R'); s.undo();
verifyError(t,@()align(s,p,names,'R'),'VizSeek:Duplicate');
[~,canRedo] = s.available(); verifyTrue(t,canRedo);
s.redo(); verifyEqual(t,s.ActiveID,e.ID); verifyEqual(t,numel(s.Engine.History),2);
s.undo(); cfg = s.revise(1); p = cfg.Parameters; p.Window = 'interval'; p.Origin = 'offset';
next = align(s,p,cfg.Parents,cfg.Suggestion);
verifyEqual(t,next.Variable.Data.RequestedEnd(1),5);
verifyEqual(t,next.Variable.Data.ReferenceSec(1),2);
verifyEqual(t,w.get('R'),e); verifyEqual(t,w.get(names(1)),raw);
end

function testPolicies(t)
[s,p,names] = setupDemo(); p.Categories = []; p.Window = 'original'; p.Offsets = [0 0];
for policy=["clip","overlap","onsetWithin","offsetWithin","contained"]
    p.Policy = policy;
    align(s,p,names(1:2),policy);
    T = vizseekwb.alignedPage(s.Workspace,policy,names(2),1,1);
    verifyEqual(t,T.SourceRow,2);
end
p.Window = 'offset'; p.Offsets = [-1 1]; p.Origin = 'onset';
e = align(s,p,names([4 5]),'Events');
verifyEqual(t,e.Variable.Data.RequestedStart(1),1);
verifyEqual(t,e.Variable.Data.ReferenceSec(1),0);
T = vizseekwb.alignedPage(s.Workspace,'Events',names(5),1,1);
verifyEqual(t,T.TimestampSec,1);
end

function testInvalidScope(t)
[s,p,names] = setupDemo(); w = s.Workspace;
w.registerOriginal('NoTrial',vizseekwb.DataAdapter('event',[0 1],struct('SubjectID',1)));
verifyError(t,@()align(s,p,[names(1) "NoTrial"],'R'),'VizSeek:Identity');
verifyFalse(t,w.has('R'));
m = struct('SubjectID',1,'TrialID',2,'AlignmentTrialBounds',[0 5;0 6]);
w.registerOriginal('Ambiguous',vizseekwb.DataAdapter('event',[1 2;2 3],m));
p.Categories = [];
verifyError(t,@()align(s,p,["Ambiguous" names(2)],'R'),'VizSeek:Identity');
verifyFalse(t,w.has('R'));
end

function testEmptyAndPaging(t)
[s,p,names] = setupDemo(); w = s.Workspace;
p.Categories = 99; e = align(s,p,names,'None');
verifyEqual(t,height(e.Variable.Data),0);
m = struct('SubjectID',1,'TrialID',1,'AlignmentCoverage',[0 .1]);
w.registerOriginal('Dense',vizseekwb.DataAdapter('cont',[(0:.01:1)' ones(101,1)],m));
p.Categories = 1; align(s,p,[names(1) "Dense"],'Pages');
[T,c,n] = vizseekwb.alignedPage(w,'Pages','Dense',1,3);
verifyEqual(t,T.SourceRow,101); verifyEqual(t,n,101); verifyTrue(t,c.Conflict);
end
