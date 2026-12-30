function tests = testCoreReview
tests = functiontests(localfunctions);
end

function [w,g] = fixture()
w = vizseekwb.VariableWorkspace;
v = vizseekwb.DataAdapter('cevent',[0 1 1;1 2 2;2 3 3],struct('SubjectID',4,'TrialID',7));
w.registerOriginal('x',v);
w.registerOriginal('y',v);
g = vizseekwb.OperationEngine(w);
end

function testRegistry(t)
[w,g] = fixture();
catalog = vizseekwb.operatorRegistry();
verifyEqual(t,[catalog.ID],compose("OP%02d",1:8));
g.execute('Slice','absolute','x',struct('Policy','clip','Bounds',[0 3]),'s');
k = 0;
for item=catalog
    verifyEqual(t,vizseekwb.operatorRegistry(item.Name),vizseekwb.operatorRegistry(item.ID));
    for mode=item.Modes
        k = k+1;
        inputs = ["x","y"];
        if mode.Name=="registry", inputs = "s"; end
        defs = mode.Parameters;
        if ~isempty(defs)
            verifyTrue(t,all(ismember(string(fieldnames(mode.Example)),[defs.Name])));
            verifyTrue(t,all(isfield(mode.Example,cellstr([defs([defs.Required]).Name]))));
        end
        z = g.execute(item.Name,mode.Name,inputs(1:mode.InputCount),mode.Example,"v"+k);
        verifyEqual(t,string(z.Variable.Type),mode.OutputType);
    end
end
verifyEqual(t,height(w.list()),k+3);
verifyError(t,@()vizseekwb.operatorRegistry("bad"),'VizSeek:Operator');
end

function testOrderedMatrix(t)
% Every cell is executed, including seven expected lineage rejections.
ops = ["Select","Filter","Slice","Match","Group","Mutate","Aggregate","Sequence"];
for i=1:8
    [w,g] = fixture();
    executeCell(g,ops(i),'x','a','Code',true);
    key = 'Code';
    if i==7, key = 'N'; end
    if i==4, key = 'L_Code'; end
    for j=1:8
        out = "out"+j;
        if (j==3 && ismember(i,[3 4 7 8])) || (j==8 && ismember(i,[4 7 8]))
            verifyError(t,@()executeCell(g,ops(j),'a',out,key,false),'VizSeek:Lineage');
            verifyFalse(t,w.has(out));
            continue
        end
        z = executeCell(g,ops(j),'a',out,key,false);
        T = z.Variable.Data;
        L = z.Variable.Metadata.Workbench;
        expected = (1:3)';
        if i==7, expected = 3; end
        if i==2, expected = [2;3]; end
        if j==2, expected = expected(expected>=2); end
        if j==7
            counts = numel(expected);
            if i==5, counts = [1;1;1]; end
            verifyEqual(t,T.Count,counts);
            verifyEqual(t,vertcat(L.RowIDs{:}),wRows(i));
        else
            checkKey = string(key); if j==4, checkKey = "A_"+checkKey; end
            verifyEqual(t,T.(checkKey),expected);
            if j==4
                verifyEqual(t,T.B_Code,expected);
                verifyEqual(t,L.Match.RightRows,expected);
            elseif j==8
                next = [expected(2:end);NaN];
                if i==5, next(:) = NaN; end
                verifyEqual(t,T.Neighbor,next);
            elseif j==6
                verifyEqual(t,T.Second,expected+1);
            elseif j==3
                verifyEqual(t,T.WindowID,ones(numel(expected),1));
            elseif j==5
                verifyEqual(t,L.Group.Count,numel(expected));
            end
        end
        verifyEqual(t,z.Provenance.ParentIDs(1),w.get('a').ID);
    end
end
end

function ids = wRows(i)
ids = (1:3)';
if i==2, ids = [2;3]; end
end

function e = executeCell(g,op,src,out,key,first)
inputs = src;
switch op
    case "Select"
        mode = 'include'; p.Columns = string(key);
        if first, p.Columns = ["Code","OnsetSec","OffsetSec"]; end
    case "Filter"
        mode = 'where'; p.Condition = struct('Op','ge','Column',key,'Value',2);
    case "Slice"
        mode = 'absolute'; p.Bounds = [0 3]; p.Policy = 'clip';
    case "Match"
        mode = 'key'; inputs = [string(src),"y"];
        p.Keys = [string(key),"Code"]; p.Join = 'inner'; p.Reuse = 'allow';
        p.Prefixes = ["L_","R_"];
        if ~first, p.Prefixes = ["A_","B_"]; end
    case "Group"
        mode = 'by'; p.Keys = key; p.Missing = 'error';
    case "Mutate"
        mode = 'add'; p.Name = 'Second'; p.Left = struct('Column',key); p.Right = 1;
        if first, p.Name = 'First'; end
    case "Aggregate"
        mode = 'summary'; name = 'Count'; if first, name = 'N'; end
        p.Expressions = {struct('Name',name,'Method','countRows')};
    case "Sequence"
        mode = 'next'; p.Columns = key; p.Names = 'Neighbor'; p.Order = 'onset';
end
e = g.execute(op,mode,inputs,p,out);
end

function testHiddenSubject(t)
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
for name=["x","y"]
    w.registerOriginal(name,vizseekwb.DataAdapter('cevent',[0 1 1;0 1 1], ...
        struct('SubjectID',[1;2],'TrialID',[7;8])));
    g.execute('Select','include',name,struct('Columns','Code'),name+"p");
end
p = struct('Join','inner','Reuse','allow','Keys',["Code","Code"]);
e = g.execute('Match','key',["xp","yp"],p,'joined');
verifyEqual(t,e.Variable.Metadata.Workbench.Match.RightRows,[1;2]);
end

function testUnitGuard(t)
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
T = table(100,400,'VariableNames',{'OnsetSec','OffsetSec'});
T.Properties.VariableUnits = {'ms','ms'};
w.registerOriginal('x',vizseekwb.DataAdapter('table',T));
verifyError(t,@()g.execute('Mutate','duration','x',struct('Name','D'),'bad'),'VizSeek:Time');
verifyFalse(t,w.has('bad'));
end

function testUnknownCoverage(t)
[w,g] = fixture();
g.execute('Slice','absolute','x',struct('Policy','clip','Bounds',[4 5]),'s');
g.execute('Match','registry','s',struct(),'reg');
g.execute('Group','by','s',struct('Keys','WindowID','Missing','error'),'gr');
g.execute('Aggregate','summary','gr',struct('Expressions',{{struct('Name','N','Method','countRows')}}),'agg');
e = g.execute('Match','key',["reg","agg"],struct('Keys',["WindowID","WindowID"],'Join','left','Reuse','allow'),'complete');
verifyEqual(t,e.Variable.Data.MatchStatus,"unknownCoverage");
verifyTrue(t,isnan(e.Variable.Data.R_N));
verifyEqual(t,w.get('x').Variable.Raw,[0 1 1;1 2 2;2 3 3]);
end


function testAuditRoles(t)
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
m = struct('SubjectID',9,'TrialID',4);
w.registerOriginal('src',vizseekwb.DataAdapter('cevent',[1 2 1;1 3 2;2 4 3],m));
w.registerOriginal('labels',vizseekwb.DataAdapter('table',table([1;2;3],[0;NaN;4], ...
    'VariableNames',{'Label','Score'})));
g.execute('Slice','absolute','src',struct('Bounds',[0 4;1 3],'Policy','clip'),'s');
g.execute('Select','include','s',struct('Columns',["Code","OnsetSec","OffsetSec"]),'v');
q = struct('Order','onset','Columns','Code','Names','Following');
z = g.execute('Sequence','pair','v',q,'pairs');
verifyEqual(t,z.Variable.Data.WindowID,[1;1;2;2]);
g.execute('Match','key',["pairs","labels"],struct('Join','left','Reuse','allow','Keys',["Code","Label"]),'link');
g.execute('Filter','where','link',struct('Condition',struct('Op','ge','Column','L_Code','Value',1)),'f');
g.execute('Mutate','multiply','f',struct('Name','Scaled','Left',struct('Column','R_Score'),'Right',2),'v2');
g.execute('Group','by','v2',struct('Keys','L_WindowID','Missing','error'),'gr');
avg = struct('Method','mean','Name','Avg','Column','Scaled');
e = g.execute('Aggregate','summary','gr',struct('Expressions',{{avg}}),'summary');
verifyEqual(t,e.Variable.Data.Avg,[0;0]);
L = e.Variable.Metadata.Workbench; M = L.Match;
verifyEqual(t,L.MatchIndex,{[1;2];[3;4]});
verifyEqual(t,M.Right.SourceID,w.get('labels').ID);
verifyEqual(t,M.Right.SourceRows(M.RightRows),[1;2;1;2]);
S = z.Variable.Metadata.Workbench.Sequence;
for k=1:2
    set = L.MatchIndex{k};
    use = L.Members{k}.Contributes.Avg;
    verifyEqual(t,use,[true;false]);
    role = M.Left.SequenceIndex(M.LeftRows(set));
    verifyEqual(t,S.InputSourceRows(S.Current(role)),[1;2]);
    verifyEqual(t,S.InputSourceRows(S.Related(role)),[2;3]);
    verifyEqual(t,M.Left.Registry.WindowID(k),k);
end
verifyError(t,@()w.removeDerived('link'),'VizSeek:Dependent');
end

function testPublicSurface(t)
[w,g] = fixture();
item = vizseekwb.operatorRegistry('OP06');
m = item.Modes([item.Modes.Name]=="duration");
[e,r] = g.execute(item.Name,m.Name,'x',m.Example,'derived');
verifyEqual(t,w.preview('derived',2).Data.Derived,[1;1]);
verifyEqual(t,w.get('derived').Provenance.ParentIDs,w.get('x').ID);
verifyEqual(t,g.History(1).Request.Parameters,m.Example);
verifyEqual(t,r.OutputID,e.ID);
verifyEqual(t,r.Diagnostics.Handler.OutputRows,3);
verifyError(t,@()g.execute('Filter','where','derived',struct(),'bad'),'VizSeek:Parameters');
verifyFalse(t,w.has('bad'));
failure = vizseekwb.describeError(g.History(end));
verifyEqual(t,failure.Category,"parameter");
verifyEqual(t,failure.Identifier,"VizSeek:Parameters");
w.removeDerived('derived');
verifyFalse(t,w.has('derived'));
ids = ["Missing","Type","Metadata","Identity","Cardinality","Limit","Unexpected"];
types = ["input","type","metadata","identity","cardinality","limit","internal"];
for i=1:numel(ids)
    err = vizseekwb.describeError(MException(char("VizSeek:"+ids(i)),'detail'));
    verifyEqual(t,err.Category,types(i));
    verifyEqual(t,err.Detail,"detail");
end
end

function testStatisticalUnit(t)
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
w.registerOriginal('source',vizseekwb.DataAdapter('cont',[0 0;1 0;2 0;3 1;4 NaN], ...
    struct('SubjectID',[1;1;1;2;2])));
a = struct('Name','P','Method','proportion','Column','Value','Denominator','valid');
s = struct('Expressions',{{a}});
e = g.execute('Aggregate','summary','source',s,'byEvent');
verifyEqual(t,e.Variable.Data.P,.25);
g.execute('Group','by','source',struct('Keys','SubjectID','Missing','error'),'persons');
g.execute('Aggregate','summary','persons',s,'subjectRates');
b = struct('Name','Avg','Method','mean','Column','P');
e = g.execute('Aggregate','summary','subjectRates',struct('Expressions',{{b}}),'equalPerson');
verifyEqual(t,e.Variable.Data.Avg,.5);
verifyEqual(t,e.Variable.Metadata.Workbench.Members{1}.SourceLengths,[3;2]);
end

function testRegistryPolicies(t)
cat = vizseekwb.operatorRegistry('Match');
mode = cat.Modes([cat.Modes.Name]=="key");
p = mode.Parameters;
verifyEqual(t,p([p.Name]=="Limit").Default,100000);
verifyEqual(t,p([p.Name]=="OrderBy").RequiredWhen.Values,["first","last","topK"]);
verifyFalse(t,p([p.Name]=="Reuse").HasDefault);
[w,g] = fixture();
g.execute('Select','include','y',struct('Columns',["OnsetSec","OffsetSec"]),'anchor');
a = g.execute('Slice','event',["x","anchor"],struct('Policy','clip'),'z');
verifyEqual(t,a.Variable.Metadata.Workbench.Slice.Registry.AnchorSourceID,w.get('y').ID);
end
