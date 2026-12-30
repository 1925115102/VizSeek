function tests = testAnalysisSession
tests = functiontests(localfunctions);
end

function [s,w,x] = fixture()
w = vizseekwb.VariableWorkspace;
x = [0 .2 1;1 1.375 2;2 2.5 1;3 4 3];
w.registerOriginal('ChildEye',vizseekwb.DataAdapter('cevent',x,struct('SubjectID',1,'TrialID',1)));
s = vizseekwb.AnalysisSession(w);
end

function e = duration(s)
e = s.execute('Mutate','duration','ChildEye',struct('Name','Duration'),'D');
end

function e = branch(s,value,name)
q = struct('Condition',struct('Op','ge','Column','Duration','Value',value));
e = s.execute('Filter','where',s.Active,q,name);
end

function testBranch(t)
[s,w,x] = fixture();
parent = duration(s);
a = branch(s,.5,'A');
cfg = s.undo();
verifyEqual(t,cfg.Parameters.Condition.Value,.5);
verifyEqual(t,s.ActiveID,parent.ID);
cfg = s.revise(2);
verifyEqual(t,cfg.Parents,{'D'});
verifyEqual(t,cfg.Output,'A');
verifyEqual(t,cfg.Suggestion,"A_rev");
b = branch(s,.3,'B');
[back,forward] = s.available();
verifyTrue(t,back && ~forward);
verifyEqual(t,s.ActiveID,b.ID);
verifyEqual(t,w.get('A').Variable.Metadata.Workbench.RowIDs,[3;4]);
verifyEqual(t,w.get('B').Variable.Metadata.Workbench.RowIDs,[2;3;4]);
verifyEqual(t,[a.Provenance.ParentIDs b.Provenance.ParentIDs],[parent.ID parent.ID]);
verifyEqual(t,a.Provenance.Parameters.Condition.Value,.5);
verifyEqual(t,b.Provenance.Parameters.Condition.Value,.3);
verifyEqual(t,w.get('ChildEye').Variable.Raw,x);
rows = s.recent(2);
verifyEqual(t,rows(:,5),{'Active';'Branch'});
s.select('D'); branch(s,1,'C');
verifyTrue(t,w.has('B') && w.has('A') && w.has('C'));
end

function testNavigation(t)
[s,w] = fixture();
duration(s); e = branch(s,.5,'A');
s.undo(); s.undo();
verifyEqual(t,s.Active,"ChildEye");
verifyTrue(t,w.has('D') && w.has('A'));
s.redo();
verifyEqual(t,s.Active,"D");
c = s.redo();
verifyEqual(t,c.Parameters.Condition.Value,.5);
verifyEqual(t,s.ActiveID,e.ID);
verifyEqual(t,numel(s.Engine.History),2);
verifyEqual(t,s.Path,[1 2]);
verifyError(t,@()s.redo(),'VizSeek:Stale');
end

function testFailedExecution(t)
[s,w] = fixture();
duration(s); branch(s,.5,'A'); s.undo();
verifyError(t,@()branch(s,.3,'A'),'VizSeek:Duplicate');
verifyEqual(t,s.Cursor,1);
verifyEqual(t,s.Active,"D");
verifyEqual(t,s.suggest('A'),"A_2");
verifyEqual(t,s.Engine.History(end).Status,'failed');
s.redo();
verifyEqual(t,s.ActiveID,w.get('A').ID);
verifyEqual(t,numel(s.Engine.History),3);
end

function testRemoval(t)
[s,w] = fixture();
duration(s); branch(s,.5,'A');
verifyError(t,@()s.remove('ChildEye',true),'VizSeek:Original');
verifyError(t,@()s.remove('D',true),'VizSeek:Dependent');
s.undo();
verifyError(t,@()s.remove('A'),'VizSeek:Referenced');
s.remove('A',true);
[back,forward] = s.available();
verifyTrue(t,back && ~forward);
verifyFalse(t,w.has('A'));
verifyEqual(t,numel(s.Engine.History),2);
rows = s.recent(1); verifyEqual(t,rows{1,5},'Deleted');
verifyEqual(t,s.revise(2).Parameters.Condition.Value,.5);
s.remove('D',true);
verifyError(t,@()s.revise(2),'VizSeek:Stale');
end

function testExternalReuse(t)
[s,w] = fixture();
duration(s); e = branch(s,.5,'A'); s.undo();
w.removeDerived('A');
new = w.registerOriginal('A',e.Variable);
verifyNotEqual(t,new.ID,e.ID);
[~,forward] = s.available();
verifyFalse(t,forward);
verifyError(t,@()s.redo(),'VizSeek:Stale');
end

function testEmptyAndTypes(t)
s = vizseekwb.AnalysisSession();
verifyEmpty(t,s.list());
verifyEmpty(t,s.preview());
w = s.Workspace;
w.registerOriginal('src',vizseekwb.DataAdapter('event',[]));
s.available();
verifyEqual(t,s.Active,"src");
verifySize(t,s.preview(),[0 2]);
s.execute('Slice','absolute','src',struct('Bounds',[0 1],'Policy','clip'),'s');
s.execute('Match','registry','s',struct(),'reg');
s.execute('Aggregate','summary','s',struct('Expressions',{{struct('Name','N','Method','countRows')}}),'agg');
verifyEqual(t,s.list().Section,[1;2;4;3]);
end

function testLargePreview(t)
w = vizseekwb.VariableWorkspace;
x = (1:1000000)';
w.registerOriginal('big',vizseekwb.DataAdapter('cont',[x x]));
s = vizseekwb.AnalysisSession(w);
for k=[50 100 500 1000]
    [a,n] = s.preview(1,k);
    verifyEqual(t,n,1e6);
    verifyEqual(t,height(a),k);
    b = s.preview(1000001);
    verifyEqual(t,b.Value(end),1e6);
    verifyEqual(t,height(b),k);
end
q = struct('Condition',struct('Op','gt','Column','Value','Value',500000));
e = s.execute('Filter','where','big',q,'half');
verifyEqual(t,height(e.Variable.Data),500000);
s.preview(42,100);
s.undo();
verifyEqual(t,s.Page,1000);
verifyEqual(t,s.PageSize,1000);
s.redo();
verifyEqual(t,s.ActiveID,e.ID);
verifyEqual(t,numel(s.Engine.History),1);
verifyEqual(t,numel(s.Path),1);
verifyEqual(t,[s.Page s.PageSize],[42 100]);
verifyEqual(t,w.get('big').Variable.Data.Value,x);
end

