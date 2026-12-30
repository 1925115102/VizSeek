function tests = testSlice
tests = functiontests(localfunctions);
end

function [w,g] = fixture(kind,x,m)
if nargin<3, m = struct(); end
w = vizseekwb.VariableWorkspace;
w.registerOriginal('src',vizseekwb.DataAdapter(kind,x,m));
g = vizseekwb.OperationEngine(w);
end

function p = absolute(bounds)
p = struct('Bounds',bounds,'Policy','clip');
end

function testSamples(t)
x = [0 1;1 2;1 3;2 4;NaN 5;1-eps 6];
for kind = ["cont","cstream"]
    [w,g] = fixture(kind,x);
    [e,r] = g.execute('Slice','absolute','src',absolute([1 2;0 1]),'a');
    verifyEqual(t,e.Variable.Data{:,1:2},x([2 3 1 6],:));
    verifyEqual(t,r.Diagnostics.Handler.MissingTemporalRows,1);
    verifyEqual(t,w.get('src').Variable.Raw,x);
end
end

function testPolicies(t)
x = [0 1;1 2;2 3;3 4;0 4;0 2;2 4;2 2;2 1;NaN 4];
[~,g] = fixture('event',x);
names = ["clip","overlap","contained","onsetWithin","offsetWithin"];
expected = {[2;3;5;6;7],[2;3;5;6;7],[2;3],[2;3;7],[2;3;6]};
for j=1:5
    p = absolute([1 3]); p.Policy = names(j);
    [e,r] = g.execute('Slice','absolute','src',p,names(j));
    verifyEqual(t,e.Variable.Metadata.Workbench.RowIDs,expected{j});
    verifyEqual(t,r.Diagnostics.Handler.InvalidIntervals,2);
    if j==1
        verifyEqual(t,e.Variable.Data{:,1:2},[1 2;2 3;1 3;1 2;2 3]);
        verifyEqual(t,r.Diagnostics.Handler.ClippedEvents,3);
    else
        verifyEqual(t,e.Variable.Data{:,1:2},x(expected{j},:));
    end
end
end

function testTrials(t)
m = struct('TrialTimesSec',[0 1;1 2],'ValidTrialRows',[1;4],'SubjectID',19);
[~,g] = fixture('cont',[0 1;1 2;2 3],m);
e = g.execute('Slice','trial','src',struct('Policy','clip'),'q');
R = e.Variable.Metadata.Workbench.Slice.Registry;
verifyEqual(t,R.TrialRows,[1;4]);
verifyEmpty(t,R.TrialID);
verifyEqual(t,R.Selected,[1;1]);
verifyEqual(t,R.SubjectID,[19;19]);
[~,g] = fixture('event',[0 1;0 2;0 3],struct('SubjectID',[1;1;2],'TrialID',[7;9;7]));
p = absolute([0 1;0 1]); p.SubjectID = [1;2]; p.TrialID = [9;7];
[e,r] = g.execute('Slice','trial','src',p,'x');
verifyEqual(t,e.Variable.Metadata.Workbench.RowIDs,[2;3]);
verifyEqual(t,r.Diagnostics.Handler.SubjectConflicts,3);
verifyEqual(t,r.Diagnostics.Handler.TrialConflicts,1);
end

function testRelative(t)
[w,g] = fixture('event',[0 9]);
w.registerOriginal('anc',vizseekwb.DataAdapter('event',[2 4;4 3]));
p = struct('Policy','clip','SharedScope',true,'Offsets',[-1 1],'RelativeTime',true);
for base = ["onset","offset","interval"]
    p.Reference = base;
    if base=="interval"
        verifyError(t,@()g.execute('Slice','relative',["src","anc"],p,'bad'),'VizSeek:Origin');
        p.Origin = 'onset';
    end
    e = g.execute('Slice','relative',["src","anc"],p,base);
    verifyEqual(t,e.Variable.Data.RelativeOnsetSec,-1);
    verifyEqual(t,e.Variable.Data.RelativeOffsetSec,1+2*(base=="interval"));
    verifyEqual(t,e.Variable.Metadata.Workbench.Slice.Registry.Valid,[true;false]);
end
p.TrialBounds = [2 4;2 5];
e = g.execute('Slice','relative',["src","anc"],p,'limited');
verifyEqual(t,e.Variable.Data{:,1:2},[2 4]);
verifyTrue(t,e.Variable.Metadata.Workbench.Slice.Registry.TrialClipped(1));
end

function testEvent(t)
[w,g] = fixture('cstream',[1 2;2 3;3 4],struct('TrialID',[1;2;1],'SubjectID',7));
w.registerOriginal('anc',vizseekwb.DataAdapter('cevent',[1 3 9],struct('TrialID',1,'SubjectID',7)));
[e,r] = g.execute('Slice','event',["src","anc"],struct('Policy','overlap'),'out');
verifyEqual(t,e.Variable.Data.Code,2);
verifyEqual(t,r.Diagnostics.Handler.TrialConflicts,1);
verifyEqual(t,e.Provenance.ParentIDs,[1 2]);
end

function testTable(t)
[~,g] = fixture('table',table([0;2;3],'VariableNames',{'Stamp'}));
p = absolute([1 3]);
verifyError(t,@()g.execute('Slice','absolute','src',p,'x'),'VizSeek:Time');
p.Units = 's'; p.TimeFields = "Stamp";
e = g.execute('Slice','absolute','src',p,'x');
verifyEqual(t,e.Variable.Data.Stamp,2);
end

function testEmpty(t)
[~,g] = fixture('event',[]);
p = absolute([1 2;2 3;3 4;2 2;5 4;NaN 3]);
p.Coverage = [0 2;0 2;NaN NaN;0 6;0 6;0 6];
[e,r] = g.execute('Slice','absolute','src',p,'empty');
verifyEqual(t,height(e.Variable.Data),0);
verifyEqual(t,r.Diagnostics.Handler.Registry.Status, ...
    ["empty";"outsideCoverage";"unknownCoverage";"invalid";"invalid";"invalid"]);
verifyEqual(t,r.Diagnostics.Handler.EmptyWindows,3);
[~,g] = fixture('cont',[],struct('SourceMissing',true));
e = g.execute('Slice','absolute','src',absolute([0 1]),'q');
verifyEqual(t,e.Variable.Metadata.Workbench.Slice.Registry.Status,"missingSource");
end

function testFailure(t)
[w,g] = fixture('cont',[0 1;1 2],struct('SubjectID',[1;2]));
w.registerOriginal('anc',vizseekwb.DataAdapter('event',[0 1]));
verifyError(t,@()g.execute('Slice','absolute','src',absolute([0 1]),'x'),'VizSeek:Identity');
verifyError(t,@()g.execute('Slice','event',["src","anc"],struct('Policy','clip'),'x'),'VizSeek:Identity');
verifyError(t,@()g.execute('Slice','relative','src',struct(),'x'),'VizSeek:Inputs');
verifyError(t,@()g.execute('Slice','absolute','absent',absolute([0 1]),'x'),'VizSeek:Missing');
verifyFalse(t,w.has('x'));
verifyTrue(t,all(strcmp({g.History.Status},'failed')));
end

function testNaming(t)
raw = [0 1.5 7;2.5 4.5 7;6 7 7];
m = struct('SubjectID',[1;1;2],'TrialID',[11;11;22]);
[w,g] = fixture('cevent',raw,m);
w.registerOriginal('names',vizseekwb.DataAdapter('cevent',[1 1.1 7;3 3.1 7;1 1.1 7],m));
g.execute('Select','include','src',struct('Columns',["OnsetSec","OffsetSec","Code"]),'eyes');
p = struct('Policy','clip','Reference','onset','Offsets',[0 3], ...
    'RelativeTime',true,'Coverage',repmat([0 8],3,1));
[e,r] = g.execute('Slice','relative',["eyes","names"],p,'s');
d = r.Diagnostics.Handler;
verifyEqual(t,d.Registry.Selected,[2;1;0]);
verifyEqual(t,d.Registry.Status,["selected";"selected";"empty"]);
verifyEqual(t,d.Registry.AnchorRows,[1;2;3]);
verifyEqual(t,[d.ReusedSourceRows d.OverlappingWindows d.ClippedEvents],[1 2 3]);
verifyEqual(t,e.Variable.Data.RelativeOnsetSec,[0;1.5;0]);
verifyEqual(t,e.Variable.Metadata.Workbench.Slice.OriginalTimes,raw([1 2 2],1:2));
verifyEqual(t,e.Variable.Data.Code,[7;7;7]);
g.execute('Mutate','duration','s',struct('Name','D'),'dur');
g.execute('Group','by','dur',struct('Keys','WindowID','Missing','error'),'windows');
a = struct('Method','sum','Name','Total','Column','D');
b = struct('Method','countRows','Name','N');
z = g.execute('Aggregate','summary','windows',struct('Expressions',{{a,b}}),'summary');
verifyEqual(t,z.Variable.Data{:,:},[1 2 2;2 1.5 1]);
L = z.Variable.Metadata.Workbench;
verifyEqual(t,L.RowIDs,{[1;2];2});
verifyEqual(t,L.SliceIndex,{[1;2];3});
verifyEqual(t,L.Slice.Registry.Selected,[2;1;0]);
denominator = [3;3;3];
proportions = z.Variable.Data.Total ./ denominator(z.Variable.Data.WindowID);
verifyEqual(t,proportions,[2/3;.5]);
g.execute('Select','exclude','s',struct('Columns','Code'),'proj');
f = g.execute('Filter','where','proj',struct('Condition',struct('Op','eq','Column','WindowID','Value',2)),'last');
verifyEqual(t,f.Variable.Metadata.Workbench.SliceIndex,3);
verifyEqual(t,w.get('src').Variable.Raw,raw);
end
function testTrialGuard(t)
m = struct('SubjectID',8,'TrialTimesSec',[0 3;3 7]);
[w,g] = fixture('event',[1 2;3 4],m);
verifyError(t,@()g.execute('Slice','trial','src',absolute([1 4]),'bad'),'VizSeek:Identity');
verifyFalse(t,w.has('bad'));
[~,g] = fixture('event',[],struct('SubjectID',8));
e = g.execute('Slice','absolute','src',absolute([0 1]),'empty');
verifyEqual(t,e.Variable.Metadata.Workbench.Slice.Registry.SubjectID,8);
end

function testTableUnits(t)
T = table([0;2],[2;3],'VariableNames',{'A','B'});
T.Properties.VariableUnits = {'ms','ms'};
[~,g] = fixture('table',T);
p = absolute([1 2]); p.TimeFields = ["A","B"]; p.Units = 's';
verifyError(t,@()g.execute('Slice','absolute','src',p,'x'),'VizSeek:Time');
T.Properties.VariableUnits = {'s','s'};
[~,g] = fixture('table',T);
e = g.execute('Slice','absolute','src',p,'x');
verifyEqual(t,e.Variable.Data{:,:},[1 2 1]);
end

function testEmptyAnchors(t)
[w,g] = fixture('cont',[0 1]);
w.registerOriginal('anc',vizseekwb.DataAdapter('event',[]));
[e,r] = g.execute('Slice','event',["src","anc"],struct('Policy','clip'),'none');
verifyEqual(t,height(e.Variable.Data),0);
verifyEqual(t,r.Diagnostics.Handler.RequestedWindows,0);
end
function testAmbiguousTrials(t)
[~,g] = fixture('event',[0 1;1 2]);
p = absolute([0 2;0 2]); p.TrialID = [10;11];
verifyError(t,@()g.execute('Slice','trial','src',p,'x'),'VizSeek:Identity');
p.Bounds = [0 1;1 2];
e = g.execute('Slice','trial','src',p,'ok');
verifyEqual(t,e.Variable.Metadata.Workbench.Slice.Registry.TrialID,[10;11]);
end
