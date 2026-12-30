function tests = testResearcherUI
tests = functiontests(localfunctions);
end
function testRules(t)
c = struct('Column','Code','Op','range','Value',[1 3]);
a = ["Code","CategoryID"];
verifyEqual(t,vizseekwb.ruleText(c,a),"1 ≤ CategoryID ≤ 3");
c.Inclusive = [false true];
verifyEqual(t,vizseekwb.ruleText(c,a),"1 < CategoryID ≤ 3");
x = struct('Column','Code','Op','in','Value',[1 2]);
y = struct('Op','not','Args',{{struct('Column','Score','Op','ismissing')}});
z = struct('Op','or','Args',{{x,y}});
q = struct('Op','and','Args',{{z,c}});
verifyEqual(t,vizseekwb.ruleText(q,a),"((CategoryID in {1, 2} OR NOT (Score is missing)) AND 1 < CategoryID ≤ 3)");
verifyEqual(t,vizseekwb.ruleText(struct('Column','Code','Op','le'),a),"CategoryID ≤ [Enter value]");
end
function testNames(t)
w = vizseekwb.VariableWorkspace; g = vizseekwb.OperationEngine(w);
a = w.registerOriginal('Stream',vizseekwb.DataAdapter('cstream',[0 1;1 2]));
verifyEqual(t,vizseekwb.categoryAliases(w,a),["Code","CategoryID"]);
x = table(1,2,'VariableNames',{'Code','CategoryID'});
b = w.registerOriginal('Imported',vizseekwb.DataAdapter('table',x));
verifyEmpty(t,vizseekwb.categoryAliases(w,b));
d = g.execute('Mutate','constant','Stream',struct('Name','CategoryID','Value',7),'Conflict');
verifyEqual(t,vizseekwb.categoryAliases(w,d),["Code","CategoryID (behavior)"]);
g.execute('Select','exclude','Stream',struct('Columns','Code'),'NoCategory');
z = g.execute('Mutate','constant','NoCategory',struct('Name','Code','Value',7),'Reused');
verifyEmpty(t,vizseekwb.categoryAliases(w,z));
end
function testPaging(t)
w = vizseekwb.VariableWorkspace; g = vizseekwb.OperationEngine(w);
x = table([ones(102,1);NaN],ones(103,1),'VariableNames',{'A','B'});
w.registerOriginal('Records',vizseekwb.DataAdapter('table',x));
p = struct('Keys',["A","B"],'Missing','exclude');
e = g.execute('Group','by','Records',p,'Grouped');
[z,n] = vizseekwb.groupPage(e,'Grouped View',1,3,[]);
verifyEqual(t,n,102); verifyEqual(t,z.StoredRow,[101;102]);
z = vizseekwb.groupPage(e,'Grouped View',0,1,[]);
verifyEqual(t,z.StoredRow,103);
z = vizseekwb.groupPage(e,'Group Summary',1,1,[]);
verifyEqual(t,z.ShareOfAll,102/103);
p.Missing = 'include';
e = g.execute('Group','by','Records',p,'Included');
z = vizseekwb.groupPage(e,'Group Summary',1,1,[]);
verifyEqual(t,z.MissingKey,[false;true]);
verifyEqual(t,w.get('Records').Variable.Data,x);
end
