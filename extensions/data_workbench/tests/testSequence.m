function tests = testSequence
tests = functiontests(localfunctions);
end

function [w,g] = fixture(x,kind,m)
if nargin<2, kind = 'cevent'; end
if nargin<3, m = struct(); end
w = vizseekwb.VariableWorkspace;
w.registerOriginal('src',vizseekwb.DataAdapter(kind,x,m));
g = vizseekwb.OperationEngine(w);
end

function p = pair()
p = struct('Order','onset','SingleScope',true,'Columns',["OnsetSec","Code"],'Names',["NextOn","NextCode"]);
end

function testHistorical(t)
x = [0 1 1;1.5 2 2;3 4 1;10 11 1];
[w,g] = fixture(x,'cevent',struct('SubjectID',3,'TrialID',[1;1;1;2]));
g.execute('Select','include','src',struct('Columns',["OnsetSec","OffsetSec","Code"]),'events');
p = rmfield(pair(),'SingleScope');
c = struct('Op','eq','Column','Code','Value',1);
g.execute('Filter','where','events',struct('Condition',c),'onlyA');
inputs = ["events","onlyA"];
answers = {[.5;1],2};
for j=1:2
    [e,r] = g.execute('Sequence','pair',inputs(j),p,"pairs"+j);
    verifyEqual(t,r.Diagnostics.Handler.Singletons,1);
    verifyEqual(t,e.Variable.Type,'table');
    calc = struct('Name','Gap','Left',struct('Column','NextOn'),'Right',struct('Column','OffsetSec'));
    a = g.execute('Mutate','subtract',"pairs"+j,calc,"gaps"+j);
    verifyEqual(t,a.Variable.Data.Gap,answers{j});
    expr = struct('Name','Avg','Method','mean','Column','Gap');
    z = g.execute('Aggregate','summary',"gaps"+j,struct('Expressions',{{expr}}),"avg"+j);
    verifyEqual(t,z.Variable.Data.Avg,mean(answers{j}));
    L = z.Variable.Metadata.Workbench;
    verifyEqual(t,L.SequenceIndex{1},(1:numel(answers{j}))');
    verifyEqual(t,L.Sequence.InputSourceRows(L.Sequence.Related(end)),3);
end
other = c; other.Column = 'NextCode';
a = g.execute('Filter','where','pairs1',struct('Condition',struct('Op','and','Args',{{c,other}})),'AA');
verifyEqual(t,height(a.Variable.Data),0);
verifyEmpty(t,a.Variable.Metadata.Workbench.SequenceIndex);
verifyEqual(t,w.get('src').Variable.Raw,x);
end

function testPositional(t)
[w,g] = fixture([2 3 3;0 1 1;1 2 2;2 4 4]);
p = pair(); p.Offset = 2;
[e,r] = g.execute('Sequence','next','src',p,'lead');
verifyEqual(t,e.Variable.Data.NextCode,[NaN;3;4;NaN]);
verifyEqual(t,r.Diagnostics.Handler.DuplicateOrdering,1);
verifyTrue(t,r.Diagnostics.Handler.AmbiguousOrder);
verifyEqual(t,r.Diagnostics.Handler.MissingNext,2);
e = g.execute('Sequence','previous','src',p,'lag');
verifyEqual(t,e.Variable.Data.NextCode,[1;NaN;NaN;2]);
verifyEqual(t,e.Variable.Metadata.Workbench.Sequence.Related,[2;NaN;NaN;3]);
verifyEqual(t,w.get('src').Variable.Data.Code,[3;1;2;4]);
end

function testGaps(t)
[~,g] = fixture([0 3;2 4;4 7;NaN 9],'event');
names = ["OffsetSec","OnsetSec";"OnsetSec","OnsetSec";"OffsetSec","OffsetSec";"OnsetSec","OffsetSec"];
answ = [-1 2 1 4;0 2 3 5;NaN NaN 2 5];
for j=1:4
    p = struct('Order','onset','SingleScope',true,'Name','D','Difference',names(j,:));
    [e,r] = g.execute('Sequence','gap','src',p,"g"+j);
    verifyEqual(t,e.Variable.Data.D,answ(:,j));
    d = r.Diagnostics.Handler;
    verifyEqual(t,d.MissingTimestamps,1);
    verifyEqual(t,d.OverlappingEvents,1);
    if j==1, verifyEqual(t,[d.NegativeGaps d.ZeroGaps],[1 1]); end
end
end

function testTransitions(t)
[~,g] = fixture([0 1;1 1;2 NaN;3 2;4 1],'cstream');
p = struct('Order','timestamp','SingleScope',true,'Category','Code','Missing','break');
e = g.execute('Sequence','transition','src',p,'a');
verifyEqual(t,e.Variable.Data{:,{'From','To'}},[1 1;2 1]);
p.ExcludeSelf = true;
e = g.execute('Sequence','transition','src',p,'b');
verifyEqual(t,e.Variable.Data.From,2);
p.Missing = 'include';
e = g.execute('Sequence','transition','src',p,'c');
verifyEqual(t,e.Variable.Data.To,[NaN;2;1]);
p.Missing = 'error';
verifyError(t,@()g.execute('Sequence','transition','src',p,'d'),'VizSeek:Category');
end

function testRun(t)
[~,g] = fixture([0 1 1;1.5 2 1;3 4 1;4 6 2;5 7 2;7 8 NaN;8 9 NaN]);
p = struct('Order','onset','SingleScope',true,'Category','Code','Missing','break','MaxGap',.5);
e = g.execute('Sequence','run','src',p,'a');
verifyEqual(t,e.Variable.Data.RunID,[1;1;2;3;3;4;5]);
verifyEqual(t,e.Variable.Data.RunPosition,[1;2;1;1;2;1;1]);
verifyEqual(t,e.Variable.Data.RunLength,[2;2;1;2;2;1;1]);
S = e.Variable.Metadata.Workbench.Sequence;
verifyEqual(t,S.First,[1;1;3;4;4;6;7]);
verifyEqual(t,S.Last,[2;2;3;5;5;6;7]);
p.Missing = 'include';
e = g.execute('Sequence','run','src',p,'b');
verifyEqual(t,e.Variable.Data.RunLength(end),2);
end

function testPartition(t)
m = struct('SubjectID',[1;2;1;1;2;1],'TrialID',[1;1;2;1;1;1]);
[~,g] = fixture([0 1 1;0 1 1;1 2 1;2 3 2;2 3 1;3 4 1],'cevent',m);
g.execute('Group','by','src',struct('Keys','Code','Missing','error'),'grouped');
[e,r] = g.execute('Sequence','pair','grouped',pair(),'x');
S = e.Variable.Metadata.Workbench.Sequence;
verifyEqual(t,S.Current,[1;2]);
verifyEqual(t,S.Related,[6;5]);
verifyEqual(t,r.Diagnostics.Handler.SequenceSizes,[2;2;1;1]);
p = pair(); p.Partition = "Code";
e = g.execute('Sequence','pair','src',p,'by');
verifyEqual(t,e.Variable.Metadata.Workbench.Sequence.Related,[6;5]);
end

function testWindow(t)
[w,g] = fixture([1 1.5 1;2 2.5 2;3 3.5 3], 'cevent',struct('SubjectID',7,'TrialID',9));
w.registerOriginal('names',vizseekwb.DataAdapter('event',[0 .1;1 1.1],struct('SubjectID',7,'TrialID',9)));
g.execute('Slice','relative',["src","names"],struct('Policy','clip','Reference','onset','Offsets',[0 3]),'s');
g.execute('Select','exclude','s',struct('Columns','WindowID'),'projected');
e = g.execute('Sequence','pair','projected',pair(),'pairs');
L = e.Variable.Metadata.Workbench;
S = L.Sequence;
verifyEqual(t,e.Variable.Data.WindowID,[1;2;2]);
verifyEqual(t,S.InputSourceRows(S.Current),[1;1;2]);
verifyEqual(t,S.InputSourceRows(S.Related),[2;2;3]);
verifyEqual(t,L.Slice.WindowID(S.InputSliceIndex(S.Current)),L.Slice.WindowID(S.InputSliceIndex(S.Related)));
g.execute('Group','by','pairs',struct('Keys','WindowID','Missing','error'),'by');
q = struct('Method','countRows','Name','N');
a = g.execute('Aggregate','summary','by',struct('Expressions',{{q}}),'counts');
verifyEqual(t,a.Variable.Data.N,[1;2]);
verifyEqual(t,a.Variable.Metadata.Workbench.SequenceIndex,{1;[2;3]});
verifyEqual(t,a.Variable.Metadata.Workbench.Slice.Registry.Selected,[2;3]);
end

function testTable(t)
T = table([3;0;1],[5;1;2],["B";"A";"A"],'VariableNames',{'Start','Stop','Label'});
[~,g] = fixture(T,'table');
p = struct('Order','columns','OrderBy',["Label","Start"],'TimeFields',["Start","Stop"], ...
    'Units','s','SingleScope',true,'Name','Delta','Difference',["Stop","Start"]);
e = g.execute('Sequence','gap','src',p,'g');
verifyEqual(t,e.Variable.Data.Delta,[0;1]);
p.Units = 'ms';
verifyError(t,@()g.execute('Sequence','gap','src',p,'bad'),'VizSeek:Time');
end

function testSample(t)
[~,g] = fixture([2 20;1 10;3 30],'cont');
p = struct('Order','input','SingleScope',true,'Name','Delta','Difference',["TimeSec","TimeSec"]);
e = g.execute('Sequence','gap','src',p,'a');
verifyEqual(t,e.Variable.Data.Delta,[-1;2]);
p.Order = 'timestamp';
e = g.execute('Sequence','gap','src',p,'b');
verifyEqual(t,e.Variable.Data.Delta,[1;1]);
end

function testEmpty(t)
for x = {[],[1 2 1]}
    [~,g] = fixture(x{1});
    e = g.execute('Sequence','pair','src',pair(),'a');
    verifyEqual(t,height(e.Variable.Data),0);
    e = g.execute('Sequence','next','src',pair(),'b');
    verifyTrue(t,all(isnan(e.Variable.Data.NextCode)));
    e = g.execute('Sequence','run','src',struct('Order','offset','SingleScope',true,'Category','Code','Missing','break'),'c');
    verifyEqual(t,height(e.Variable.Data),size(x{1},1));
end
end

function testFailure(t)
[w,g] = fixture([0 1 1;2 3 2]);
verifyError(t,@()g.execute('Sequence','pair','src',rmfield(pair(),'SingleScope'),'bad'),'VizSeek:Identity');
p = pair(); p.Names = ["Code","X"];
verifyError(t,@()g.execute('Sequence','next','src',p,'bad'),'VizSeek:Columns');
p = pair(); p.Offset = 0;
try
    g.execute('Sequence','previous','src',p,'bad');
catch err
    verifyNotEmpty(t,err.identifier);
end
verifyFalse(t,w.has('bad'));
verifyTrue(t,all(strcmp({g.History.Status},'failed')));
end

function testSingleRunAndGroupExclusion(t)
T = table(categorical([1;1;1]),[1;NaN;1],'VariableNames',{'C','K'});
[~,g] = fixture(T,'table');
p = struct('Order','input','SingleScope',true,'Category','C','Missing','break');
e = g.execute('Sequence','run','src',p,'one');
verifyEqual(t,e.Variable.Data.RunPosition,[1;2;3]);
verifyEqual(t,e.Variable.Metadata.Workbench.Sequence.Last,[3;3;3]);
g.execute('Group','by','src',struct('Keys','K','Missing','exclude'),'grouped');
p = struct('Order','input','SingleScope',true,'Columns','C','Names','Prev');
[e,r] = g.execute('Sequence','previous','grouped',p,'prev');
verifyEqual(t,ismissing(e.Variable.Data.Prev),[true;true;false]);
verifyEqual(t,e.Variable.Data.SequenceID,[1;0;1]);
verifyEqual(t,r.Diagnostics.Handler.ExcludedRecords,1);
end

function testConflictingIdentity(t)
T = table([1;2],[4;4],'VariableNames',{'SubjectID','TrialID'});
[w,g] = fixture(T,'table',struct('SubjectID',1));
p = struct('Order','input','Columns','TrialID','Names','NextTrial');
verifyError(t,@()g.execute('Sequence','next','src',p,'bad'),'VizSeek:Identity');
verifyEqual(t,g.History(end).Diagnostics.Handler.IdentityConflicts,1);
verifyFalse(t,w.has('bad'));
end

function testTransitionProbability(t)
[~,g] = fixture([0 1;1 2;2 1;3 2;4 1;5 1],'cstream');
p = struct('Order','timestamp','SingleScope',true,'Category','Code','Missing','break');
g.execute('Sequence','transition','src',p,'transitions');
g.execute('Filter','where','transitions',struct('Condition',struct('Op','eq','Column','From','Value',1)),'fromA');
a = struct('Expressions',{{struct('Method','countRows','Name','N')}});
total = g.execute('Aggregate','summary','fromA',a,'total');
g.execute('Group','by','fromA',struct('Keys','To','Missing','error'),'byTo');
g.execute('Aggregate','summary','byTo',a,'counts');
p = struct('Name','P','Left',struct('Column','N'),'Right',total.Variable.Data.N);
e = g.execute('Mutate','ratio','counts',p,'prob');
verifyEqual(t,e.Variable.Data{:,:},[2 2 2/3;1 1 1/3]);
verifyEqual(t,e.Variable.Metadata.Workbench.SequenceIndex,{[1;3];5});
end
