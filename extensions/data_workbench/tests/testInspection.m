function tests = testInspection
tests = functiontests(localfunctions);
end

function s = example()
w = vizseekwb.VariableWorkspace;
w.registerOriginal('Raw',vizseekwb.DataAdapter('cont',[(1:115)' (1:115)']));
s = vizseekwb.AnalysisSession(w);
end

function testHistory(t)
s = example();
for k=1:23
    s.execute('Select','include','Raw',struct('Columns',"TimeSec"),"View"+k);
end
[r,more] = vizseekwb.historyPage(s,strings(1,4),1);
verifyTrue(t,more); verifyEqual(t,size(r,1),20);
[r,more] = vizseekwb.historyPage(s,strings(1,4),2);
verifyFalse(t,more); verifyEqual(t,r{1,1},21);
r = vizseekwb.historyPage(s,["select","incl","View22","succeeded"],1);
verifyEqual(t,r{1,1},22); verifyEqual(t,size(r,1),1);
end

function testReadOnly(t)
s = example(); c = struct('Column','Value','Op','gt','Value',100);
s.execute('Filter','where','Raw',struct('Condition',c),'High');
s.undo(); before = s.Engine.History;
detail = vizseekwb.operationDetail(s,1);
verifyTrue(t,detail.Revise && detail.Output);
[p,~,n] = vizseekwb.diagnosticPage(s,1,'Rejected',2,0);
verifyEqual(t,p.Value,(51:100)'); verifyEqual(t,n,100);
verifyEqual(t,before,s.Engine.History);
verifyEqual(t,s.Active,"Raw");
[~,redo] = s.available(); verifyTrue(t,redo);
s.execute('Select','include','Raw',struct('Columns',"TimeSec"),'Alt');
r = vizseekwb.historyPage(s,strings(1,4),1);
verifyEqual(t,r{1,5},'Branch');
s.remove('High',true);
s.execute('Select','include','Raw',struct('Columns',"Value"),'High');
detail = vizseekwb.operationDetail(s,1);
verifyFalse(t,detail.Output);
end

function testFailure(t)
s = example();
verifyError(t,@()s.execute('Select','include','Raw',struct('Columns',"NoSuch"),'Bad'),'VizSeek:Columns');
d = vizseekwb.operationDetail(s,1);
verifyTrue(t,contains(d.Technical,"VizSeek:Columns"));
verifyFalse(t,d.Revise || d.Output);
end

function testAudit(t)
w = vizseekwb.VariableWorkspace;
v = vizseekwb.DataAdapter('cevent',[0 2 1;0 2 1;1 3 2;4 3 NaN;5 5 2;NaN 7 3;8 9 1],...
    struct('SubjectID',[1;1;1;1;1;1;NaN],'TrialID',1));
e = w.registerOriginal('Raw',v);
lite = vizseekwb.auditVariable(e,false); verifyTrue(t,all(isnan(lite.Columns.Missing)));
a = vizseekwb.auditVariable(e,true);
for key = ["Duplicate visible rows","Negative durations","Zero durations","Missing timestamp rows",...
        "SubjectID missing / nonfinite","Repeated starts within scope"]
    verifyEqual(t,a.Findings.Observation(a.Findings.Check==key),"1");
end
verifyEqual(t,a.Findings.Observation(startsWith(a.Findings.Check,"Intervals overlapping")),"2");
verifyEqual(t,a.Columns.MissingFraction(3),1/7);
verifyEqual(t,w.get('Raw').Variable.Raw,v.Raw);
end

function testScope(t)
w = vizseekwb.VariableWorkspace;
w.registerOriginal('Raw',vizseekwb.DataAdapter('event',[1 2;1 2],struct('SubjectID',[1;2])));
s = vizseekwb.AnalysisSession(w);
e = s.execute('Select','include','Raw',struct('Columns',["OnsetSec","OffsetSec"]),'Hidden');
a = vizseekwb.auditVariable(e,true);
verifyEqual(t,a.Findings.Observation(startsWith(a.Findings.Check,"Intervals overlapping")),"0");
end

function testUnknown(t)
s = example();
e = s.execute('Slice','absolute','Raw',struct('Bounds',[200 201],'Policy','clip'),'Window');
a = vizseekwb.auditVariable(e,true);
verifyEqual(t,a.Findings.Observation(a.Findings.Check=="Unknown coverage"),"1");
verifyEqual(t,a.Findings.Observation(a.Findings.Check=="Empty windows"),"1");
end

function testLarge(t)
w = vizseekwb.VariableWorkspace; time = (0:999999)';
e = w.registerOriginal('Million',vizseekwb.DataAdapter('cont',[time time]));
a = vizseekwb.auditVariable(e,true);
verifyEqual(t,a.Columns.DistinctValid,[1e6;1e6]);
verifyEqual(t,w.get('Million').Variable.Data.TimeSec,time);
fprintf('Million exact full audit %.3f s\n',a.Seconds);
end
