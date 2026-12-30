function tests = testOperators
tests = functiontests(localfunctions);
end

function [w,g] = fixture(type,data,m)
if nargin<3, m = struct(); end
w = vizseekwb.VariableWorkspace;
w.registerOriginal('src',vizseekwb.DataAdapter(type,data,m));
g = vizseekwb.OperationEngine(w);
end

function c = col(name)
c = struct('Column',name);
end

function c = cond(op,name,value)
c = struct('Op',op,'Column',name,'Value',value);
end

function testSelect(t)
[w,g] = fixture('cont',[0 7;0 8],struct('Units','kg','SubjectID',3));
a = g.execute('Select','reorder','src',struct('Columns',["Value","SubjectID","TimeSec"]),'a');
verifyEqual(t,a.Variable.Data{:,:},[7 3 0;8 3 0]);
g.execute('Select','exclude','a',struct('Columns','TimeSec'),'b');
c = g.execute('Select','include','b',struct('Columns','Value'),'c');
verifyEqual(t,c.Variable.Metadata.Workbench.Context.TimeSec,[0;0]);
verifyEqual(t,c.Variable.Metadata.Units,'kg');
verifyEqual(t,c.Variable.Data.Properties.VariableNames,{'Value'});
verifyEqual(t,w.get('src').Variable.Data.Value,[7;8]);
end

function testFilter(t)
[~,g] = fixture('cstream',[1 1;1 2;2 NaN;3 3]);
a = cond('in','Code',[1 2]);
b = struct('Op','not','Args',{{cond('ne','Code',2)}});
c = struct('Op','and','Args',{{a,b}});
[e,r] = g.execute('Filter','where','src',struct('Condition',c),'a');
verifyEqual(t,e.Variable.Data.Code,2);
d = r.Diagnostics.Handler;
verifyEqual(t,[d.InputRows d.OutputRows d.RejectedRows d.Condition.UnknownRows],[4 1 3 1]);
verifyEqual(t,d.Rejected.RowIDs,[1;3;4]);
c = struct('Op','or','Args',{{c,struct('Op','ismissing','Column','Code')}});
e = g.execute('Filter','where','src',struct('Condition',c),'b');
verifyEqual(t,e.Variable.Data.Code,[2;NaN]);
c = cond('range','Code',[1 3]);
c.Inclusive = [false true];
e = g.execute('Filter','where','src',struct('Condition',c),'c');
verifyEqual(t,e.Variable.Data.Code,[2;3]);
end

function testComparisons(t)
[~,g] = fixture('cont',[0 0;1 1;2 2;3 NaN]);
ops = ["eq","ne","lt","le","gt","ge"];
answers = {1,[0;2],0,[0;1],2,[1;2]};
for i=1:numel(ops)
    e = g.execute('Filter','where','src',struct('Condition',cond(ops(i),'Value',1)),ops(i));
    verifyEqual(t,e.Variable.Data.Value,answers{i});
end
end

function testMath(t)
[~,g] = fixture('table',table([-1;0;4;NaN],[2;0;2;1],'VariableNames',{'X','Y'}));
ops = ["add","subtract","multiply","divide","ratio","abs","log","sqrt"];
answers = [1 -3 -2 -.5 -.5 1 NaN NaN;0 0 0 NaN NaN 0 NaN 0;6 2 8 2 2 4 log(4) 2;nan(1,8)];
for i=1:numel(ops)
    if i<=5
        p = struct('Name','Z','Left',col('X'),'Right',col('Y'));
    else
        p = struct('Name','Z','Column','X');
    end
    [e,r] = g.execute('Mutate',ops(i),'src',p,ops(i));
    verifyEqual(t,e.Variable.Data.Z,answers(:,i));
    if i==4, verifyEqual(t,r.Diagnostics.Handler.Transform.ZeroDenominators,1); end
end
end

function testCategories(t)
[~,g] = fixture('cstream',[0 0;1 1;2 2;3 NaN;4 3]);
p = struct('Name','Label','Column','Code','Keys',[0 1],'Values',["A","B"]);
e = g.execute('Mutate','map','src',p,'a');
verifyEqual(t,e.Variable.Data.Label,["A";"B";missing;missing;missing]);
p = struct('Name','Z','Condition',cond('eq','Label',"A"),'Then',col('Code'),'Else',-1);
e = g.execute('Mutate','ifelse','a',p,'b');
verifyEqual(t,e.Variable.Data.Z,[0;-1;NaN;NaN;NaN]);
p = struct('Name','Bin','Column','Code','Edges',[0 1 2]);
e = g.execute('Mutate','bin','b',p,'c');
verifyEqual(t,e.Variable.Data.Bin,[1;2;2;NaN;NaN]);
e = g.execute('Mutate','constant','c',struct('Name','K','Value',"test"),'d');
verifyEqual(t,e.Variable.Data.K,repmat("test",5,1));
end

function testEvent(t)
[~,g] = fixture('event',[2 1;1 1;0 3;NaN 4]);
e = g.execute('Mutate','duration','src',struct('Name','D'),'d');
verifyEqual(t,e.Variable.Data.D,[NaN;NaN;3;NaN]);
end

function testEmpty(t)
[~,g] = fixture('cont',[]);
g.execute('Select','include','src',struct('Columns','Value'),'x');
g.execute('Filter','where','x',struct('Condition',cond('gt','Value',1)),'y');
e = g.execute('Mutate','constant','y',struct('Name','Z','Value',7),'z');
verifySize(t,e.Variable.Data,[0 2]);
verifySize(t,e.Variable.Metadata.Workbench.RowIDs,[0 1]);
end

function testFailures(t)
[w,g] = fixture('cont',[0 1]);
bad = {'Select','include',struct('Columns','bad'),'VizSeek:Columns';
    'Select','include',struct('Columns',["Value","Value"]),'VizSeek:Columns';
    'Filter','where',struct('Condition',cond('bad','Value',1)),'VizSeek:Condition';
    'Filter','where',struct('Condition',cond('eq','Value',"x")),'VizSeek:Type';
    'Mutate','constant',struct('Name','Value','Value',2),'VizSeek:Columns';
    'Mutate','constant',struct('Name','1x','Value',2),'VizSeek:Columns';
    'Mutate','add',struct('Name','X','Left',1,'Right',"a"),'VizSeek:Type';
    'Mutate','sqrt',struct('Name','Z'),'VizSeek:Parameters'};
for i=1:size(bad,1)
    verifyError(t,@()g.execute(bad{i,1},bad{i,2},'src',bad{i,3},'out'),bad{i,4});
    verifyFalse(t,w.has('out'));
end
verifyError(t,@()g.execute('Select','include','src',struct('Columns','Value'),'src'),'VizSeek:Duplicate');
verifyTrue(t,all(strcmp({g.History.Status},'failed')));
verifyEqual(t,numel(g.History),size(bad,1)+1);
verifyEqual(t,w.get('src').Variable.Raw,[0 1]);
end

function testPipeline(t)
raw = [0 .25 1;0 .5 2;0 1 2;1 1.25 3];
m = struct('SubjectID',[1;1;2;2],'TrialID',[1;2;1;2]);
[w,g] = fixture('cevent',raw,m);
a = g.execute('Select','include','src',struct('Columns',["Code","OnsetSec","OffsetSec"]),'events');
b = g.execute('Mutate','duration','events',struct('Name','D'),'dur');
c = g.execute('Filter','where','dur',struct('Condition',cond('ge','D',.5)),'long');
d = g.execute('Mutate','multiply','long',struct('Name','Milliseconds','Left',col('D'),'Right',1000),'ms');
verifyEqual(t,a.Variable.Data{:,:},[1 0 .25;2 0 .5;2 0 1;3 1 1.25]);
verifyEqual(t,b.Variable.Data{:,:},[1 0 .25 .25;2 0 .5 .5;2 0 1 1;3 1 1.25 .25]);
verifyEqual(t,c.Variable.Data{:,:},[2 0 .5 .5;2 0 1 1]);
verifyEqual(t,d.Variable.Data{:,:},[2 0 .5 .5 500;2 0 1 1 1000]);
verifyEqual(t,d.Variable.Metadata.SubjectID,[1;2]);
verifyEqual(t,d.Variable.Metadata.Workbench.Context.TrialID,[2;1]);
verifyEqual(t,d.Variable.Metadata.Workbench.RowIDs,[2;3]);
verifyEqual(t,d.Variable.Metadata.Workbench.SourceID,w.get('src').ID);
verifyEqual(t,d.Provenance.ParentIDs,c.ID);
verifyTrue(t,all(strcmp({g.History.Status},'succeeded')));
[e,r] = g.execute('Filter','where','ms',struct('Condition',cond('gt','D',.5)),'again');
verifyEqual(t,e.Variable.Metadata.Workbench.RowIDs,3);
verifyEqual(t,r.Diagnostics.Handler.Rejected.RowIDs,2);
verifyEqual(t,w.get('src').Variable.Raw,raw);
verifyEqual(t,w.get('src').Variable.Metadata,m);
end

function testEmptyAfterFiltering(t)
[~,g] = fixture('event',[0 1;2 3],struct('SubjectID',[7;8],'TrialID',1));
g.execute('Filter','where','src',struct('Condition',cond('eq','SubjectID',7)),'one');
e = g.execute('Filter','where','one',struct('Condition',cond('eq','SubjectID',8)),'none');
verifyEmpty(t,e.Variable.Metadata.SubjectID);
verifyEqual(t,e.Variable.Metadata.TrialID,1);
verifySize(t,e.Variable.Metadata.Workbench.RowIDs,[0 1]);
end
