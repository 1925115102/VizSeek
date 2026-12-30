function tests = testSummaryInspection
tests = functiontests(localfunctions);
end

function [engine,w] = setupData(k,x)
w = vizseekwb.VariableWorkspace();
w.registerOriginal('X',vizseekwb.DataAdapter('table',table(k,x,'VariableNames',{'K','X'})));
engine = vizseekwb.OperationEngine(w);
engine.execute('Group','by','X',struct('Keys','K','Missing','exclude'),'G');
end

function testPagination(t)
[e,w] = setupData((1:101)',ones(101,1));
[page,~,total] = vizseekwb.analysisPage(w.get('G'),struct(),'',0,3);
verifyEqual(t,total,101);
verifyEqual(t,page.GroupID,101);
a = struct('Name','Total','Method','sum','Column','X');
[entry,r] = e.execute('Aggregate','summary','G',struct('Expressions',{{a}}),'S');
p = vizseekwb.analysisPage(entry,r.Diagnostics.Handler,'Total',0,2);
verifyEqual(t,p.ResultRow,(51:100)');
verifyEqual(t,p.K,(51:100)');
end

function testMembers(t)
[e,w] = setupData([NaN;ones(102,1)],[0;NaN;ones(101,1)]);
a = struct('Name','P','Method','proportion','Column','X','Denominator','valid');
[entry,r] = e.execute('Aggregate','summary','G',struct('Expressions',{{a}}),'S');
h = r.Diagnostics.Handler;
p = vizseekwb.analysisPage(entry,h,'P',0,1);
verifyEqual(t,[p.Members p.Contributors p.Missing p.Denominator],[102 101 1 101]);
p = vizseekwb.analysisPage(entry,h,'P',1,1);
verifyFalse(t,p.ParentContributes(1));
p = vizseekwb.analysisPage(entry,h,'P',1,3);
verifyEqual(t,p.OriginalRow,[102;103]);
verifyEqual(t,w.get('X').Variable.Data.X(2),NaN);
end

function testEmpty(t)
[e,w] = setupData([NaN;NaN],[0;NaN]);
[page,~,total] = vizseekwb.analysisPage(w.get('G'),struct(),'',0,1);
verifyEqual(t,total,0); verifyEqual(t,height(page),0);
a = struct('Name','N','Method','countRows');
[entry,r] = e.execute('Aggregate','summary','G',struct('Expressions',{{a}}),'S');
p = vizseekwb.analysisPage(entry,r.Diagnostics.Handler,'N',0,1);
verifyEqual(t,height(p),0);
end
