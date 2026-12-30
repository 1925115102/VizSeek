function tests = testProductAcceptance
tests = functiontests(localfunctions);
end

function [w,g] = fixture()
w = vizseekwb.VariableWorkspace;
vizseekwb.temporalDemo(w); g = vizseekwb.OperationEngine(w);
end

function testClippingAndSequence(t)
[w,g] = fixture();
p = struct('Reference','onset','Offsets',[0 3],'Policy','clip','Coverage',repmat([0 8],3,1));
g.execute('Slice','relative',["Observation","Anchor"],p,'Clips');
g.execute('Sequence','next','Clips',struct('Order','onset','Columns','Code','Names','Neighbor'),'Pairs');
g.execute('Group','by','Pairs',struct('Keys','WindowID','Missing','error'),'Groups');
a = struct('Name','N','Method','countValid','Column','Neighbor');
g.execute('Aggregate','summary','Groups',struct('Expressions',{{a}}),'Counts');
r = vizseekwb.tracePage(w,'Counts',1,'N',1);
verifyEqual(t,r.Contributes,[true;false]);
verifyEqual(t,r.OriginalRow,[1;2]); verifyEqual(t,r.EffectiveEnd,[1.5;4]);
verifyEqual(t,r.OriginalEnd,[1.5;4.5]);
r = vizseekwb.tracePage(w,'Pairs',1,'',1);
verifyEqual(t,r.Role,["Current";"Next"]); verifyEqual(t,r.ParentRow,[1;2]);
r = vizseekwb.tracePage(w,'Clips',3,'',1);
verifyEqual(t,r.OriginalRow,[2;2]); verifyEqual(t,r.Source,["Observation";"Anchor"]);
verifyEqual(t,r.EffectiveStart(1),3); verifyEqual(t,r.OriginalStart(1),2.5);
verifyEqual(t,r.WindowID(1),"2");
end

function testCompletion(t)
[w,g] = fixture();
p = struct('Reference','onset','Offsets',[0 3],'Policy','clip','Coverage',repmat([0 8],3,1));
g.execute('Slice','relative',["Observation","Anchor"],p,'Clips');
g.execute('Match','registry','Clips',struct(),'Registry');
g.execute('Group','by','Clips',struct('Keys','WindowID','Missing','error'),'Groups');
g.execute('Aggregate','summary','Groups',struct('Expressions',{{struct('Name','N','Method','countRows')}}),'Counts');
g.execute('Match','key',["Registry","Counts"],struct('Join','left','Keys',["WindowID","WindowID"],'Reuse','allow'),'Joined');
a = struct('Op','eq','Column','MatchStatus','Value',"observedEmpty");
b = struct('Op','eq','Column','L_Selected','Value',0);
c = struct('Op','and','Args',{{a,b}});
x = g.execute('Mutate','ifelse','Joined',struct('Condition',c,'Name','N','Then',0,'Else',struct('Column','R_N')),'Filled');
verifyEqual(t,x.Variable.Data.N,[2;1;0]);
r = vizseekwb.tracePage(w,'Filled',3,'',1); verifyEqual(t,r.ParentRow,3);
r = vizseekwb.tracePage(w,'Joined',3,'',1); verifyTrue(t,isnan(r.ParentRow(2)));
verifyEqual(t,r.Source(1),"Anchor"); verifyEqual(t,r.OriginalRow(1),3);
r = vizseekwb.tracePage(w,'Registry',3,'',1); verifyEqual(t,r.Role,"Anchor");
r = vizseekwb.tracePage(w,'Registry',1,'',1); verifyEqual(t,r.Role,["Membership";"Membership";"Anchor"]);
end

function testJointAttentionJ(t)
[w,g] = fixture();
m = struct('SubjectID',9,'TrialID',2);
w.registerOriginal('Left',vizseekwb.DataAdapter('cevent',[0 3 1;4 5 2],m));
w.registerOriginal('Right',vizseekwb.DataAdapter('cevent',[1 3 1;2 4 1;0 2 3;4 4.1 2],m));
p = vizseekwb.operatorRegistry('Match'); q = p.Modes(3).Example;
q.Category = p.Modes(2).Example.Category;
g.execute('Match','temporal',["Left","Right"],q,'Joint');
g.execute('Filter','where','Joint',struct('Condition',struct('Op','ge','Column','OverlapSeconds','Value',.5)),'Kept');
g.execute('Mutate','multiply','Kept',struct('Name','Ms','Left',struct('Column','OverlapSeconds'),'Right',1000),'MillisJoint');
a = struct('Name','Total','Method','sum','Column','Ms');
x = g.execute('Aggregate','summary','MillisJoint',struct('Expressions',{{a}}),'Total');
verifyEqual(t,x.Variable.Data.Total,3000);
r = vizseekwb.tracePage(w,'Total',1,'Total',1);
verifyEqual(t,r.ParentRow,[1;2]); verifyTrue(t,all(isnan(r.OriginalRow)));
r = vizseekwb.tracePage(w,'Kept',2,'',1); verifyEqual(t,r.ParentRow,2);
r = vizseekwb.tracePage(w,'Joint',2,'',1);
verifyEqual(t,r.Source,["Left";"Right"]); verifyEqual(t,r.OriginalRow,[1;2]);
end

function testVocabularyK(t)
[w,g] = fixture();
A = table([3;1;2],[4;5;NaN],[1;2;3],'VariableNames',{'SubjectID','Looking','TrialID'});
B = table([1;1;3;5],[11;NaN;55;65],[9;9;8;8],'VariableNames',{'Who','Vocabulary','TrialID'});
w.registerOriginal('Behavioral',vizseekwb.DataAdapter('table',A));
w.registerOriginal('Vocabulary',vizseekwb.DataAdapter('table',B));
q = struct('Keys',["SubjectID","Who"],'Join','full','Reuse','allow','Cardinality','oneToOne','Violation','report');
[x,r] = g.execute('Match','key',["Behavioral","Vocabulary"],q,'Joined');
verifyEqual(t,x.Variable.Data.R_Vocabulary,[55;11;NaN;NaN;65]);
verifyTrue(t,r.Diagnostics.Handler.CardinalityViolation);
expr = struct('Method','countRows','Name','N');
[z,h] = g.execute('Aggregate','summary','Joined',struct('Expressions',{{expr}}),'Total');
[page,~,n] = vizseekwb.analysisPage(z,h.Diagnostics.Handler,'N',1,1);
verifyEqual(t,n,5); verifyEqual(t,page.ParentRow,(1:5)');
a = vizseekwb.tracePage(w,'Joined',5,'',1);
verifyTrue(t,isnan(a.OriginalRow(1))); verifyEqual(t,a.OriginalRow(2),4);
end

function testRestoration(t)
[w,g] = fixture();
c = struct('Op','range','Column','Code','Value',[1;2]);
a = struct('Name','N','Method','countRows'); b = struct('Name','S','Method','sum','Column','Code');
requests = {struct('Columns',{{'Code';'TrialID'}}),struct('Condition',c),...
    struct('Keys',{{'SubjectID';'TrialID'}},'Missing','include'),...
    struct('Name','Mapped','Column','Code','Keys',[1;2],'Values',[2;3]),...
    struct('Expressions',{{a;b}})};
ops = ["Select","Filter","Group","Mutate","Aggregate"]; modes = ["include","where","by","map","summary"];
for i=1:numel(ops)
    p = requests{i}; [q,converted] = vizseekwb.restoreParameters(ops(i),p);
    verifyTrue(t,converted);
    x = g.execute(ops(i),modes(i),'X',p,"Original"+i);
    y = g.execute(ops(i),modes(i),'X',q,"Converted"+i);
    verifyEqual(t,x.Variable.Data,y.Variable.Data);
    verifyEqual(t,x.Variable.Metadata.Workbench,y.Variable.Metadata.Workbench);
    verifyEqual(t,g.History(2*i-1).Request.Parameters,p);
end
verifyEqual(t,w.get('X').Variable.Raw,[0 1 1;1 2 2;2 3 3]);
end

function testMembershipPaging(t)
w = vizseekwb.VariableWorkspace; g = vizseekwb.OperationEngine(w);
w.registerOriginal('Samples',vizseekwb.DataAdapter('cont',[(1:101)' (1:101)']));
a = struct('Method','countRows','Name','N');
g.execute('Aggregate','summary','Samples',struct('Expressions',{{a}}),'S');
[r,n] = vizseekwb.tracePage(w,'S',1,'N',3);
verifyEqual(t,n,101); verifyEqual(t,r.TimeSec,101);
end
function testChain(t)
[w,g] = fixture();
g.execute('Select','include','Behavior',struct('Columns',["OnsetSec","OffsetSec","Code","SubjectID","TrialID"]),'Columns');
g.execute('Mutate','duration','Columns',struct('Name','Duration'),'Timed');
c = struct('Column','Duration','Op','ge','Value',1);
g.execute('Filter','where','Timed',struct('Condition',c),'Valid');
g.execute('Group','by','Valid',struct('Keys','SubjectID','Missing','error'),'Grouped');
a = struct('Method','sum','Column','Duration','Name','Seconds');
x = g.execute('Aggregate','summary','Grouped',struct('Expressions',{{a}}),'Budget');
verifyEqual(t,x.Variable.Data.Seconds,3);
r = vizseekwb.tracePage(w,'Budget',1,'Seconds',1);
verifyEqual(t,r.OriginalRow,[1;3;4]);
for name = ["Grouped","Valid","Timed","Columns","Behavior"]
    r = vizseekwb.tracePage(w,name,1+(name=="Grouped" || name=="Valid")+2*ismember(name,["Timed","Columns","Behavior"]),'',1);
    verifyEqual(t,r.OriginalRow,3);
end
end

function testExternalEditor(t)
[w,~] = fixture();
f = uifigure('Visible','off'); guard = onCleanup(@()delete(f));
host = uigridlayout(f);
spec = vizseekwb.operatorRegistry('Filter');
p = struct('Condition',struct('Op','range','Column','Code','Value',[1;2]));
q = vizseekwb.restoreParameters('Filter',p);
schema = w.get('X').Variable.Data;
read = vizseekwb.parameterEditor(host,spec.Modes,schema([],:),@()disp('changed'),q);
verifyEqual(t,read(),q);
end

