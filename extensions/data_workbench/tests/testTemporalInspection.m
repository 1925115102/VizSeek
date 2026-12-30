function tests = testTemporalInspection
tests = functiontests(localfunctions);
end

function [e,w] = setupEngine()
w = vizseekwb.VariableWorkspace;
vizseekwb.temporalDemo(w);
e = vizseekwb.OperationEngine(w);
end

function testWindows(t)
[e,~] = setupEngine();
b = [(0:50)' (1:51)';2 1];
q = struct('Bounds',b,'Policy','clip','Coverage',repmat([0 55],52,1));
[x,h] = e.execute('Slice','absolute','X',q,'Intervals');
[page,~,n] = vizseekwb.temporalPage(x,h.Diagnostics.Handler,'Windows',2);
verifyEqual(t,n,52);
verifyEqual(t,page.Status,["empty";"invalid"]);
verifyEqual(t,page.RequestedStart,[50;2]);
verifyTrue(t,isnan(page.EffectiveEnd(2)));
end

function testRoles(t)
[e,~] = setupEngine();
q = struct('Join','left','Keys',["SubjectID" "SubjectID"],'Reuse','allow','Selection','first','OrderBy','OnsetSec');
[x,h] = e.execute('Match','key',["X" "Y"],q,'Pairs');
p = vizseekwb.temporalPage(x,h.Diagnostics.Handler,'Match links',1);
verifyEqual(t,p.RightSource,ones(3,1));
a = vizseekwb.temporalPage(x,h.Diagnostics.Handler,'Anchors',1);
verifyEqual(t,a.Qualifying,3*ones(3,1));
verifyEqual(t,h.Diagnostics.Handler.ReusedRights,1);
end

function testOrder(t)
[e,w] = setupEngine();
original = w.get('Behavior');
q = struct('Order','onset','Columns','Code','Names','Prior');
[x,h] = e.execute('Sequence','previous','Behavior',q,'Lag');
p = vizseekwb.temporalPage(x,h.Diagnostics.Handler,'Sequence links',1);
verifyEqual(t,p.RelatedSource,[NaN;1;2;NaN]);
verifyEqual(t,original.Variable.Data,w.get('Behavior').Variable.Data);
end
