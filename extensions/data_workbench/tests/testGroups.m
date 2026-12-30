function tests = testGroups
tests = functiontests(localfunctions);
end

function [w,g] = setupData(data,kind,m)
if nargin<2, kind = 'table'; end
if nargin<3, m = struct(); end
w = vizseekwb.VariableWorkspace;
w.registerOriginal('src',vizseekwb.DataAdapter(kind,data,m));
g = vizseekwb.OperationEngine(w);
end

function e = group(g,keys,policy)
e = g.execute('Group','by','src',struct('Keys',keys,'Missing',policy),'groups');
end

function a = stat(method,name,column)
a = struct('Method',method,'Name',name);
if nargin==3, a.Column = column; end
end

function [e,d] = summary(g,src,varargin)
[e,r] = g.execute('Aggregate','summary',src,struct('Expressions',{varargin}),'result');
d = r.Diagnostics.Handler;
end

function testKeys(t)
T = table([2;1;2;2],categorical([1;2;1;NaN]),["a";"b";"a";"a"],logical([1;0;1;1]), ...
    'VariableNames',{'ID','C','S','L'});
[~,g] = setupData(T);
a = group(g,["ID","C","S","L"],'include');
verifyEqual(t,a.Variable.Data,T);
verifyEqual(t,a.Variable.Metadata.Workbench.Group.ID,[1;2;1;3]);
[e,d] = summary(g,'groups',stat('countRows','N'),stat('countDistinct','K','C'));
verifyEqual(t,e.Variable.Data.N,[2;1;1]);
verifyEqual(t,e.Variable.Data.K,[1;1;0]);
verifyEqual(t,d.Group.MissingByKey,[0 1 0 0]);
verifyEqual(t,e.Variable.Data.ID,[2;1;2]);
end

function testMissing(t)
[~,g] = setupData([0 2;1 NaN;2 2;3 1],'cstream');
verifyError(t,@()group(g,'Code','error'),'VizSeek:MissingKey');
a = group(g,'Code','exclude');
verifyEqual(t,a.Variable.Metadata.Workbench.Group.ID,[1;0;1;2]);
verifyEqual(t,height(a.Variable.Data),4);
[e,d] = summary(g,'groups',stat('countRows','N'));
verifyEqual(t,e.Variable.Data.N,[2;1]);
verifyEqual(t,d.Group.ExcludedRows,1);
g.execute('Group','ungroup','groups',struct(),'all');
a = g.execute('Aggregate','summary','all',struct('Expressions',{{stat('countRows','N')}}),'allN');
verifyEqual(t,a.Variable.Data.N,4);
end

function testChanges(t)
[w,g] = setupData([0 2;1 1;2 2],'cstream');
group(g,'Code','include');
c = struct('Op','gt','Column','TimeSec','Value',0);
a = g.execute('Filter','where','groups',struct('Condition',c),'f');
verifyEqual(t,a.Variable.Metadata.Workbench.Group.Sizes,[1;1]);
verifyEqual(t,a.Variable.Metadata.Workbench.RowIDs,[2;3]);
p = struct('Name','Code','Value',7);
verifyError(t,@()g.execute('Mutate','constant','f',p,'x'),'VizSeek:Columns');
verifyFalse(t,w.has('x'));
p.Name = 'New';
a = g.execute('Mutate','constant','f',p,'x');
verifyEqual(t,a.Variable.Metadata.Workbench.Group.ID,[1;2]);
[a,r] = g.execute('Select','exclude','x',struct('Columns','Code'),'y');
verifyTrue(t,r.Diagnostics.Handler.GroupCleared);
verifyFalse(t,isfield(a.Variable.Metadata.Workbench,'Group'));
end

function testStats(t)
[~,g] = setupData([0 1;1 2;2 3;3 4;4 NaN],'cont');
methods = ["countValid","countMissing","countDistinct","sum","mean","median","min","max","iqr","mad"];
args = cell(1,numel(methods));
for k=1:numel(methods), args{k} = stat(methods(k),methods(k),'Value'); end
q = stat('quantile','Q','Value'); q.Probability = .25;
v = stat('variance','S','Value'); v.Normalization = 'sample';
p = v; p.Name = 'P'; p.Normalization = 'population';
[e,d] = summary(g,'src',args{:},q,v,p);
verifyEqual(t,e.Variable.Data{:,:},[4 1 4 10 2.5 2.5 1 4 2 1 1.5 5/3 1.25],'AbsTol',1e-12);
verifyEqual(t,d.Statistics.S.Denominator,3);
verifyEqual(t,e.Variable.Metadata.Workbench.Members{1}.Contributes.mean,logical([1;1;1;1;0]));
end

function testWeights(t)
T = table([1;1;1;2;3],[1;4;NaN;4;1],[1;2;NaN;-1;0],[1;0;NaN;1;0], ...
    'VariableNames',{'K','X','W','B'});
[~,g] = setupData(T);
group(g,'K','include');
a = stat('weightedMean','M','X'); a.Weight = 'W';
b = stat('proportion','A','B'); b.Denominator = 'valid';
c = b; c.Name = 'R'; c.Denominator = 'rows';
[e,d] = summary(g,'groups',a,b,c);
verifyEqual(t,e.Variable.Data.M,[3;NaN;NaN]);
verifyEqual(t,e.Variable.Data.A,[.5;1;0]);
verifyEqual(t,e.Variable.Data.R,[1/3;1;0]);
verifyEqual(t,d.Statistics.M.InvalidWeights,[0;1;0]);
verifyEqual(t,d.Statistics.M.MissingWeights,[1;0;0]);
verifyEqual(t,d.Statistics.M.Denominator,[3;NaN;0]);
end

function testEmpty(t)
[~,g] = setupData([],'event');
group(g,'OnsetSec','include');
a = stat('countRows','N');
b = stat('sum','S','OffsetSec');
e = summary(g,'groups',a,b);
verifySize(t,e.Variable.Data,[0 3]);
[e,d] = g.execute('Aggregate','summary','src',struct('Expressions',{{a,b}}),'empty');
verifyEqual(t,e.Variable.Data{:,:},[0 NaN]);
verifyTrue(t,d.Diagnostics.Handler.Statistics.S.Undefined);
end

function testAllMissing(t)
[~,g] = setupData([0 NaN;0 NaN],'cont');
group(g,'TimeSec','include');
e = summary(g,'groups',stat('countRows','N'),stat('countValid','V','Value'), ...
    stat('sum','S','Value'),stat('mean','M','Value'));
verifyEqual(t,e.Variable.Data{:,:},[0 2 0 NaN NaN]);
end

function testFailure(t)
[w,g] = setupData([0 1],'cont');
a = stat('countRows','N');
verifyError(t,@()summary(g,'src',a,stat('proportion','P','Value')),'VizSeek:Parameters');
verifyError(t,@()summary(g,'src',a,a),'VizSeek:Columns');
verifyError(t,@()group(g,'bad','include'),'VizSeek:Columns');
verifyFalse(t,w.has('result'));
verifyEqual(t,height(w.list()),1);
verifyTrue(t,all(strcmp({g.History.Status},'failed')));
end

function testBehavior(t)
raw = [0 1 2;0 .25 2;0 3 2;0 2 1;0 4 1;0 .5 2];
m = struct('SubjectID',[2;2;2;2;2;1],'TrialID',[1;1;1;2;2;1]);
[w,g] = setupData(raw,'cevent',m);
g.execute('Select','include','src',struct('Columns',["SubjectID","TrialID","Code","OnsetSec","OffsetSec"]),'a');
g.execute('Mutate','duration','a',struct('Name','D'),'b');
g.execute('Filter','where','b',struct('Condition',struct('Op','ge','Column','D','Value',.5)),'c');
h = g.execute('Group','by','c',struct('Keys',["SubjectID","TrialID","Code"],'Missing','error'),'h');
sd = stat('std','SD','D'); sd.Normalization = 'sample';
[e,d] = summary(g,'h',stat('countRows','N'),stat('sum','Total','D'),stat('mean','Avg','D'), ...
    stat('median','Med','D'),sd,stat('countValid','Valid','D'));
verifyEqual(t,e.Variable.Data{:,:},[2 1 2 2 4 2 2 sqrt(2) 2;2 2 1 2 6 3 3 sqrt(2) 2;1 1 2 1 .5 .5 .5 NaN 1],'AbsTol',1e-12);
r = e.Variable.Metadata.Workbench;
verifyEqual(t,r.RowIDs,{[1;3];[4;5];6});
verifyEqual(t,r.ParentID,h.ID);
verifyEqual(t,r.SourceID,w.get('src').ID);
verifyEqual(t,r.Members{2}.ParentRows,[3;4]);
verifyEqual(t,d.Group.Sizes,[2;2;1]);
verifyEqual(t,w.get('src').Variable.Raw,raw);
verifyEqual(t,w.get('src').Variable.Metadata,m);
verifyEqual(t,e.Variable.Type,'table');
f = g.execute('Filter','where','result',struct('Condition',struct('Op','eq','Column','N','Value',1)),'f');
verifyEqual(t,f.Variable.Metadata.Workbench.RowIDs,{6});
end
function testNested(t)
[~,g] = setupData([0 1;0 3;1 NaN;2 7],'cont');
group(g,'TimeSec','include');
summary(g,'groups',stat('mean','M','Value'));
g.execute('Mutate','constant','result',struct('Name','K','Value',1),'k');
g.execute('Group','by','k',struct('Keys','K','Missing','error'),'again');
a = stat('sum','S','M');
e = g.execute('Aggregate','summary','again',struct('Expressions',{{a}}),'twice');
r = e.Variable.Metadata.Workbench;
verifyEqual(t,e.Variable.Data.S,9);
verifyEqual(t,r.Members{1}.SourceLengths,[2;1;1]);
verifyEqual(t,r.Members{1}.Contributes.S,logical([1;0;1]));
verifyEqual(t,r.RowIDs{1},(1:4)');
end

function testAllExcluded(t)
[~,g] = setupData(table([NaN;NaN],'VariableNames',{'Key'}));
group(g,'Key','exclude');
[e,d] = summary(g,'groups',stat('countRows','N'));
verifySize(t,e.Variable.Data,[0 2]);
verifyEqual(t,d.Group.ExcludedRows,2);
end
