function tests = testMatch
tests = functiontests(localfunctions);
end

function [w,g] = data(A,B)
w = vizseekwb.VariableWorkspace;
if istable(A), A = vizseekwb.DataAdapter('table',A); end
if istable(B), B = vizseekwb.DataAdapter('table',B); end
w.registerOriginal('a',A); w.registerOriginal('b',B);
g = vizseekwb.OperationEngine(w);
end

function [e,d] = runM(g,family,p,name)
[e,r] = g.execute('Match',family,["a","b"],p,name);
d = r.Diagnostics.Handler;
end

function p = key()
p = struct('Join','inner','Reuse','allow','Keys',["ID","Who"]);
end

function p = temporal(rel)
p = struct('Join','inner','Reuse','allow','SingleScope',true);
p.Time = struct('Relation',rel,'Left',["OnsetSec","OffsetSec"], ...
    'Right',["OnsetSec","OffsetSec"],'Units','s');
end

function v = event(x)
v = vizseekwb.DataAdapter('event',x);
end

function testJoins(t)
A = table([2;1;1;4],'VariableNames',{'ID'});
B = table([1;1;2;3],'VariableNames',{'Who'});
[w,g] = data(A,B);
p = key();
modes = ["inner","left","right","full","semi","anti"];
sizes = [5 6 6 7 3 1];
for k=1:6
    p.Join = modes(k);
    [e,d] = runM(g,'key',p,modes(k));
    verifyEqual(t,height(e.Variable.Data),sizes(k));
    verifyEqual(t,d.DuplicateKeys,[1 1]);
    verifyEqual(t,d.SelectedPairs,5);
end
M = w.get('full').Variable.Metadata.Workbench.Match;
verifyEqual(t,M.LeftRows,[1;2;2;3;3;4;NaN]);
verifyEqual(t,M.RightRows,[3;1;2;1;2;NaN;4]);
verifyEqual(t,w.get('semi').Variable.Metadata.Workbench.Match.RightSets{2},[1;2]);
verifyEqual(t,w.get('a').Variable.Data,A);
verifyEqual(t,w.get('b').Variable.Data,B);
end

function testKeys(t)
A = table([1;1;NaN],["a";"b";"c"],'VariableNames',{'ID','Code'});
B = table([1;NaN],["b";"c"],'VariableNames',{'Who','Label'});
[~,g] = data(A,B);
p = key(); p.Keys = ["ID","Who";"Code","Label"];
e = runM(g,'key',p,'x');
verifyEqual(t,e.Variable.Data.L_Code,"b");
p.MissingKey = 'equal';
e = runM(g,'key',p,'y');
verifyEqual(t,e.Variable.Data.R_Label,["b";"c"]);
p.MissingKey = 'error';
verifyError(t,@()runM(g,'key',p,'z'),'VizSeek:Key');
end

function testSafety(t)
A = table([1;1],'VariableNames',{'ID'});
[w,g] = data(A,A);
p = key(); p.Keys = ["ID","ID"]; p.Cardinality = 'oneToOne';
verifyError(t,@()runM(g,'key',p,'bad'),'VizSeek:Cardinality');
p.Violation = 'report';
[~,d] = runM(g,'key',p,'ok');
verifyTrue(t,d.CardinalityViolation);
p.Prefixes = ["",""];
verifyError(t,@()runM(g,'key',p,'bad'),'VizSeek:Columns');
p.Limit = 3;
verifyError(t,@()runM(g,'key',p,'bad'),'VizSeek:Limit');
verifyFalse(t,w.has('bad'));
verifyEqual(t,g.History(end).Status,'failed');
end

function testCategories(t)
A = table(ones(2,1),[1;2],'VariableNames',{'ID','Code'});
B = table(ones(3,1),[1;2;NaN],'VariableNames',{'Who','Code'});
[~,g] = data(A,B);
p = key(); p.Category = struct('Left','Code','Right','Code','Rule','same','Missing','exclude');
[e,d] = runM(g,'category',p,'same');
verifyEqual(t,e.Variable.Data.R_Code,[1;2]);
verifyEqual(t,d.MissingCategories,2);
p.Category.Rule = 'different';
e = runM(g,'category',p,'diff');
verifyEqual(t,e.Variable.Data.R_Code,[2;1]);
p.Category.Rule = 'target'; p.Category.Missing = 'label';
map = table(1,2,'VariableNames',{'Left','Right'});
p.Category.Map = map;
p.Category.Unmapped = 'label';
e = runM(g,'category',p,'labels');
verifyEqual(t,e.Variable.Data.CategoryRelation,["Unmapped";"Target";"Missing";"Unmapped";"Unmapped";"Missing"]);
p.Category.Map = struct('Left',[1;2],'Right',[2;1]);
e = runM(g,'category',p,'target');
verifyEqual(t,e.Variable.Data.CategoryRelation(1),"Other");
p.Category.Rule = 'mapped'; p.Category.Missing = 'exclude'; p.Category.Unmapped = 'exclude';
e = runM(g,'category',p,'mapped');
verifyEqual(t,e.Variable.Data.R_Code,[2;1]);
end

function testRelations(t)
A = event([2 4]); B = event([1 2;1 3;2 4;3 5;4 6;1 5;3 3;4 3;NaN 3]);
[~,g] = data(A,B);
rels = ["overlap","contains","containedBy","coversOnset","coversOffset","startsWithin","endsWithin","before","after","relative"];
expected = {[2;3;4;6],3,[3;6],[2;3;6],[3;4;6],[3;4],[2;3],1,5,[3;4]};
for k=1:numel(rels)
    p = temporal(rels(k));
    if k==10, p.Time.Offsets = [0 2]; p.Time.Reference = 'start'; end
    [e,d] = runM(g,'temporal',p,rels(k));
    verifyEqual(t,e.Variable.Metadata.Workbench.Match.RightRows,expected{k});
    verifyEqual(t,d.MissingTemporalValues,[0 1]);
    verifyEqual(t,nnz(d.InvalidRight),3);
end
end

function testSelection(t)
[~,g] = data(event([2 6]),event([3 5;1 4;3 6]));
policies = ["first","last","nearest","maxOverlap","topK"];
expected = {2,1,1,3,[2;1]};
for k=1:5
    p = temporal('overlap'); p.Selection = policies(k);
    if ismember(k,[1 2 5]), p.OrderBy = 'OnsetSec'; end
    if k==5, p.K = 2; end
    [e,d] = runM(g,'temporal',p,policies(k));
    verifyEqual(t,e.Variable.Metadata.Workbench.Match.RightRows,expected{k});
    if k==3, verifyEqual(t,d.Ties,2); end
end
end

function testExclusive(t)
[~,g] = data(event([0 2;1 4;6 7;7 7]),event([1 2]));
p = temporal('overlap'); p.Join = 'left';
[e,d] = runM(g,'temporal',p,'reuse');
verifyEqual(t,d.ReusedRights,1);
verifyEqual(t,e.Variable.Data.MatchStatus,["matched";"matched";"unknownCoverage";"invalidAnchor"]);
p.Reuse = 'exclusive'; p.Assignment = 'leftInput'; p.Coverage = true;
[e,d] = runM(g,'temporal',p,'exclusive');
verifyEqual(t,e.Variable.Data.MatchStatus,["matched";"rejected";"observedEmpty";"invalidAnchor"]);
verifyEqual(t,d.CompetingAnchors,[1;2]);
verifyEqual(t,sum(d.ExclusiveRejected),1);
end

function testPointAndIdentity(t)
A = vizseekwb.DataAdapter('event',[1 3],struct('SubjectID',3,'TrialID',7));
B = vizseekwb.DataAdapter('cont',[1 4;1 5;1 6;3 7],struct('SubjectID',[3;3;2;3],'TrialID',[7;8;7;7]));
[~,g] = data(A,B);
p = temporal('startsWithin'); p.Time.Right = 'TimeSec'; p.SingleScope = false;
[e,d] = runM(g,'temporal',p,'points');
verifyEqual(t,e.Variable.Data.R_Value,4);
verifyEqual(t,d.IdentityConflicts,2);
end

function testEmpty(t)
[~,g] = data(event([0 1]),vizseekwb.DataAdapter('event',[],struct('SourceMissing',true)));
p = temporal('overlap'); p.Join = 'left';
e = runM(g,'temporal',p,'missing');
verifyEqual(t,e.Variable.Data.MatchStatus,"missingSource");
verifyTrue(t,isnan(e.Variable.Data.R_OnsetSec));
[~,g] = data(event([]),event([]));
e = runM(g,'temporal',p,'empty');
verifyEqual(t,height(e.Variable.Data),0);
end

function testNamingH(t)
m = struct('SubjectID',1,'TrialID',1);
A = vizseekwb.DataAdapter('cevent',[2 2.1 7;6 6.1 7;10 10.1 7],m);
B = vizseekwb.DataAdapter('cevent',[1 3 7;6.4 7 7;8 9 7],m);
[~,g] = data(A,B);
g.execute('Sequence','next','a',struct('Order','onset','Columns','OnsetSec','Names','NextOn'),'seq');
g.execute('Mutate','subtract','seq',struct('Left',struct('Column','NextOn'),'Right',.1,'Name','Cut'),'cut');
q = struct('Condition',struct('Op','ismissing','Column','NextOn'),'Then',12,'Else',struct('Column','Cut'),'Name','Stop');
a = g.execute('Mutate','ifelse','cut',q,'windows');
verifyEqual(t,a.Variable.Data.Stop,[5.9;9.9;12],'AbsTol',1e-12);
p = temporal('coversOnset'); p.SingleScope = false; p.Join = 'left'; p.Coverage = true;
p.Time.Left = ["OnsetSec","Stop"];
p.Category = struct('Rule','same','Left','Code','Right','Code','Missing','exclude');
p.Keys = ["SubjectID","SubjectID"];
already = g.execute('Match','temporal',["windows","b"],p,'already');
verifyEqual(t,already.Variable.Data.MatchStatus,["matched";"observedEmpty";"observedEmpty"]);
p.Time.Relation = 'startsWithin'; p.Selection = 'first'; p.OrderBy = 'OnsetSec';
[e,r] = g.execute('Match','temporal',["windows","b"],p,'first');
verifyEqual(t,e.Variable.Data.R_OnsetSec,[NaN;6.4;NaN]);
verifyEqual(t,e.Variable.Metadata.Workbench.Match.Left.SequenceIndex,(1:3)');
verifyEqual(t,r.Diagnostics.Handler.QualifyingPerAnchor,[0;2;0]);
lag = e.Variable.Data.R_OnsetSec-e.Variable.Data.L_OnsetSec;
verifyEqual(t,lag(2),.4,'AbsTol',1e-12);
eligible = already.Variable.Data.MatchStatus~="matched";
verifyEqual(t,nnz(eligible & lag>=0 & lag<=1)/nnz(eligible),.5);
verifyEqual(t,e.Variable.Data.MatchStatus(3),"observedEmpty");
end

function testVocabularyK(t)
A = table([3;1;2],[4;5;NaN],[1;2;3],'VariableNames',{'SubjectID','Looking','TrialID'});
B = table([1;1;3;5],[11;NaN;55;65],[9;9;8;8],'VariableNames',{'Who','Vocabulary','TrialID'});
[~,g] = data(A,B);
p = key(); p.Keys = ["SubjectID","Who"]; p.Join = 'full';
p.Violation = 'report'; p.Cardinality = 'oneToOne';
[e,d] = runM(g,'key',p,'summary');
verifyEqual(t,d.DuplicateKeys,[0 1]);
verifyEqual(t,d.UnmatchedRight,4);
verifyEqual(t,e.Variable.Data.R_Vocabulary,[55;11;NaN;NaN;65]);
verifyEqual(t,e.Variable.Data.L_Looking,[4;5;5;NaN;NaN]);
M = e.Variable.Metadata.Workbench.Match;
verifyEqual(t,M.LeftRows,[1;2;2;3;NaN]);
verifyEqual(t,M.RightRows,[3;1;2;NaN;4]);
verifyEqual(t,[M.Left.SourceID M.Right.SourceID],[1 2]);
end

function testRegistryF(t)
m = struct('SubjectID',[1;1;2],'TrialID',[11;11;22]);
A = vizseekwb.DataAdapter('cevent',[0 1.5 7;2.5 4.5 7;6 7 7],m);
B = vizseekwb.DataAdapter('cevent',[1 1.1 7;3 3.1 7;1 1.1 7],m);
[~,g] = data(A,B);
q = struct('Policy','clip','Reference','onset','Offsets',[0 3],'Coverage',repmat([0 8],3,1));
g.execute('Slice','relative',["a","b"],q,'s');
g.execute('Match','registry','s',struct(),'registry');
g.execute('Mutate','duration','s',struct('Name','D'),'dur');
g.execute('Group','by','dur',struct('Keys','WindowID','Missing','error'),'by');
a = struct('Name','Total','Method','sum','Column','D');
b = struct('Name','N','Method','countRows');
g.execute('Aggregate','summary','by',struct('Expressions',{{a,b}}),'stats');
p = key(); p.Keys = ["WindowID","WindowID"]; p.Join = 'left';
e = g.execute('Match','key',["registry","stats"],p,'complete');
T = e.Variable.Data;
verifyEqual(t,T.R_Total,[2;1.5;NaN]);
verifyEqual(t,T.R_N,[2;1;NaN]);
verifyEqual(t,T.L_WindowID,[1;2;3]);
verifyEqual(t,T.MatchStatus,["matched";"matched";"observedEmpty"]);
verifyEqual(t,e.Variable.Metadata.Workbench.Match.Right.SourceRows,{[1;2];2});
verifyEqual(t,e.Variable.Metadata.Workbench.Match.Right.SliceIndex,{[1;2];3});
z = T.R_Total;
z(T.MatchStatus=="observedEmpty" & T.L_Selected==0) = 0;
verifyEqual(t,z,[2;1.5;0]);
q.Coverage(3,:) = NaN;
g.execute('Slice','relative',["a","b"],q,'u');
g.execute('Match','registry','u',struct(),'unknown');
verifyError(t,@()g.execute('Match','key',["unknown","stats"],p,'wrong'),'VizSeek:Identity');
g.execute('Group','by','u',struct('Keys','WindowID','Missing','error'),'uBy');
g.execute('Aggregate','summary','uBy',struct('Expressions',{{b}}),'uStats');
e = g.execute('Match','key',["unknown","uStats"],p,'uJoin');
verifyEqual(t,e.Variable.Data.MatchStatus(3),"unknownCoverage");
verifyTrue(t,isnan(e.Variable.Data.R_N(3)));
time = temporal('overlap'); time.SingleScope = false;
e = g.execute('Match','temporal',["s","s"],time,'within');
verifyEqual(t,e.Variable.Data.L_WindowID,e.Variable.Data.R_WindowID);
verifyEqual(t,height(e.Variable.Data),3);
end

function testJoint(t)
m = struct('SubjectID',9,'TrialID',2);
A = vizseekwb.DataAdapter('cevent',[0 3 1;4 5 2],m);
B = vizseekwb.DataAdapter('cevent',[1 3 1;2 4 1;0 2 3;4 4.1 2],m);
[~,g] = data(A,B);
p = temporal('overlap'); p.SingleScope = false;
p.Category = struct('Rule','same','Left','Code','Right','Code','Missing','exclude');
[e,d] = runM(g,'temporal',p,'joint');
verifyEqual(t,e.Variable.Data.OverlapStart,[1;2;4]);
verifyEqual(t,e.Variable.Data.OverlapEnd,[3;3;4.1]);
verifyEqual(t,d.CategoryMismatches,5);
g.execute('Select','include','joint',struct('Columns',["L_SubjectID","OverlapSeconds"]),'project');
g.execute('Filter','where','project',struct('Condition',struct('Op','ge','Column','OverlapSeconds','Value',.5)),'f');
g.execute('Mutate','multiply','f',struct('Name','Ms','Left',struct('Column','OverlapSeconds'),'Right',1000),'ms');
g.execute('Group','by','ms',struct('Keys','L_SubjectID','Missing','error'),'by');
a = struct('Name','Total','Method','sum','Column','Ms');
b = struct('Name','N','Method','countRows');
e = g.execute('Aggregate','summary','by',struct('Expressions',{{a,b}}),'stats');
verifyEqual(t,e.Variable.Data{:,:},[9 3000 2]);
L = e.Variable.Metadata.Workbench;
verifyEqual(t,L.MatchIndex{1},[1;2]);
verifyEqual(t,L.Match.RightRows(L.MatchIndex{1}),[1;2]);
end

function testRankFailureAndLimits(t)
A = table([1;2],'VariableNames',{'ID'});
B = table([1;3],[NaN;2],'VariableNames',{'Who','Score'});
[w,g] = data(A,B);
p = key(); p.Selection = 'first'; p.OrderBy = 'Score';
verifyError(t,@()runM(g,'key',p,'bad'),'VizSeek:Rank');
p = key(); p.Join = 'full'; p.Limit = 2;
verifyError(t,@()runM(g,'key',p,'bad'),'VizSeek:Limit');
verifyFalse(t,w.has('bad'));
verifyEqual(t,height(w.list()),2);
end

function testMissingRegistry(t)
[~,g] = data(vizseekwb.DataAdapter('event',[],struct('SourceMissing',true)),event([0 1]));
q = struct('Policy','clip','SharedScope',true,'Coverage',[0 1]);
g.execute('Slice','event',["a","b"],q,'s');
g.execute('Match','registry','s',struct(),'registry');
g.execute('Group','by','s',struct('Keys','WindowID','Missing','error'),'by');
a = struct('Method','countRows','Name','N');
g.execute('Aggregate','summary','by',struct('Expressions',{{a}}),'stats');
p = key(); p.Keys = ["WindowID","WindowID"]; p.Join = 'left';
e = g.execute('Match','key',["registry","stats"],p,'complete');
verifyEqual(t,e.Variable.Data.MatchStatus,"missingSource");
verifyTrue(t,isnan(e.Variable.Data.R_N));
end

function testScope(t)
[~,g] = data(event([0 1]),event([0 1]));
p = temporal('overlap'); p.SingleScope = false;
verifyError(t,@()runM(g,'temporal',p,'bad'),'VizSeek:Identity');
p = temporal('overlap'); p.Reuse = 'exclusive';
verifyError(t,@()runM(g,'temporal',p,'bad'),'VizSeek:Parameters');
end

function testNamedOuter(t)
A = table([1;2],'VariableNames',{'ID'});
B = table(1,categorical("yes"),'VariableNames',{'Who','Label'});
[~,g] = data(A,B);
p = key(); p.Join = 'left'; p.LeftNames = "Participant"; p.RightNames = ["ID","Answer"];
e = runM(g,'key',p,'named');
verifyEqual(t,e.Variable.Data.Participant,[1;2]);
verifyEqual(t,ismissing(e.Variable.Data.Answer),[false;true]);
end

function testDerivedAnchor(t)
[~,g] = data(event([0 1]),event([0 1;1 2]));
g.execute('Filter','where','b',struct('Condition',struct('Op','gt','Column','OnsetSec','Value',0)),'filtered');
g.execute('Slice','event',["a","filtered"],struct('Policy','clip','SharedScope',true),'s');
e = g.execute('Match','registry','s',struct(),'windows');
verifyEqual(t,e.Variable.Metadata.Workbench.SourceName,'b');
verifyEqual(t,e.Variable.Data.AnchorRows,2);
verifyEqual(t,e.Variable.Data.AnchorName,"filtered");
end

function testSubjectOnlyGuard(t)
A = table([1;2],[1;1],[1;1],'VariableNames',{'SubjectID','TrialID','ID'});
B = table([1;2],[2;3],[1;1],'VariableNames',{'SubjectID','TrialID','Who'});
[~,g] = data(A,B);
[e,d] = runM(g,'key',key(),'subject');
verifyEqual(t,e.Variable.Data.L_SubjectID,e.Variable.Data.R_SubjectID);
verifyEqual(t,e.Variable.Data.R_TrialID,[2;3]);
verifyEqual(t,d.IdentityConflicts,2);
end
