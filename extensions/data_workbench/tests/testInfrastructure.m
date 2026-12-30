function tests = testInfrastructure
tests = functiontests(localfunctions);
end

function testFourFormats(t)
cases = {
    'cont',single([3.125 -1;3.25 NaN]),{'TimeSec','Value'};
    'cont',[1 2 3;4 5 6],{'TimeSec','Value1','Value2'};
    'cstream',[10 0;10.1 3;10.2 NaN],{'TimeSec','Code'};
    'cevent',[5 6 7;6 8 1],{'OnsetSec','OffsetSec','Code'};
    'event',[1 3;4 6],{'OnsetSec','OffsetSec'};
    'cevent',[5 6 1 9],{'OnsetSec','OffsetSec','Code','Extra4'}};
for k = 1:size(cases,1)
    x = cases{k,2};
    before = x;
    v = vizseekwb.DataAdapter(cases{k,1},x);
    verifyEqual(t,v.Data.Properties.VariableNames,cases{k,3});
    verifyEqual(t,v.Type,cases{k,1});
    verifyEqual(t,v.Raw,before);
    verifyEqual(t,v.Data{:,:},before);
    verifyEqual(t,x,before);
    verifyFalse(t,isfield(v.Metadata,'Units'));
    verifyFalse(t,ismember('TrialID',v.Data.Properties.VariableNames));
end
end

function testSubjectsTrialsAndIsolation(t)
x = [12.123456789 8; 13 4; 12 5; 12 6];
before = x;
m = struct('Source','synthetic','Variable','cont_demo', ...
    'SubjectID',[101;101;202;202],'TrialID',[1;2;1;2],'Units','mm');
v = vizseekwb.DataAdapter('cont',x,m);
w = vizseekwb.VariableWorkspace();
w.registerOriginal('two-subjects',v);
x(1,1) = 0;
m.TrialID(1) = 99;
entry = w.get('two-subjects');
temp = entry.Variable.Data;
temp.TimeSec(:) = -1;
verifyNotEqual(t,temp.TimeSec,entry.Variable.Data.TimeSec);
p = w.preview('two-subjects',2);
p.Data.Value(:) = 0;
verifyNotEqual(t,x,entry.Variable.Raw);
verifyNotEqual(t,m.TrialID,entry.Variable.Metadata.TrialID);
verifyNotEqual(t,p.Data.Value,entry.Variable.Data.Value(1:2));
entry = w.get('two-subjects');
verifyEqual(t,entry.Variable.Raw,before);
verifyEqual(t,entry.Variable.Data{:,1:2},before);
verifyEqual(t,entry.Variable.Data.SubjectID,[101;101;202;202]);
verifyEqual(t,entry.Variable.Data.TrialID,[1;2;1;2]);
verifyEqual(t,p.Metadata.Units,'mm');
verifyEqual(t,height(p.Data),2);
verifyEqual(t,w.list().Rows,4);
end

function testEmpty(t)
for type = ["cont","cstream","cevent","event"]
    v = vizseekwb.DataAdapter(type,[]);
    verifyEqual(t,v.Raw,[]);
    verifyEqual(t,height(v.Data),0);
    verifyEqual(t,width(v.Data),2+double(type=="cevent"));
end
v = vizseekwb.DataAdapter('cont',zeros(0,4,'single'));
verifyEqual(t,size(v.Data),[0 4]);
verifyClass(t,v.Data.TimeSec,'single');
end

function testMissingInvalidAndOrder(t)
x = [5 4 2;2 2 3;NaN 7 3;2 4 NaN;1 Inf 6;1 5 0];
v = vizseekwb.DataAdapter('cevent',x);
verifyEqual(t,v.Diagnostics.InvalidIntervals,[1;2;3;5]);
verifyEqual(t,v.Diagnostics.MissingRows,[3;4]);
verifyEqual(t,v.Diagnostics.NonfiniteRows,[3;4;5]);
verifyEqual(t,v.Data{:,:},x);
verifyEqual(t,v.Raw,x);
end

function testInvalidInputs(t)
verifyError(t,@()vizseekwb.DataAdapter('other',[]),'VizSeek:Type');
verifyError(t,@()vizseekwb.DataAdapter('cevent',[1 2]),'VizSeek:Width');
verifyError(t,@()vizseekwb.DataAdapter('cont',struct()),'VizSeek:Matrix');
verifyError(t,@()vizseekwb.DataAdapter('event',[2 3],struct('TrialID',[4 5])),'VizSeek:ID');
verifyError(t,@()vizseekwb.DataAdapter('event',[2 3],struct('Ref',{{containers.Map()}})), ...
    'VizSeek:Reference');
verifyError(t,@()vizseekwb.DataAdapter.fromLab(1,'../bad',struct()),'VizSeek:Basename');
end

function testInjectedLabContract(t)
api = struct('type',@(n) 'cevent','path',@(s,n) ['fixture/' n], ...
    'read',@(s,n) [3.125 6 2;8 10 3],'info',@(s,n) struct('units','code'), ...
    'timing',@timingFixture,'times',@(s) [3 5;7 12]);
v = vizseekwb.DataAdapter.fromLab(101,'cevent_demo',api);
verifyEqual(t,v.Metadata.TrialFrames,[1 61;-1 -1;121 271]);
verifyEqual(t,v.Metadata.ValidTrialRows,[1;3]);
verifyEqual(t,v.Metadata.TrialTimesSec,[3 5;7 12]);
verifyEqual(t,v.Metadata.Units,'code');
verifyEqual(t,v.Metadata.Source,'injected');
verifyEqual(t,v.Metadata.Path,'fixture/cevent_demo');
verifyEqual(t,v.Data.SubjectID,[101;101]);
verifyEqual(t,v.Data.OffsetSec,[6;10]);
verifyFalse(t,ismember('TrialID',v.Data.Properties.VariableNames));
api.info = @(s,n) [];
api.times = @(s) [3 5];
verifyError(t,@()vizseekwb.DataAdapter.fromLab(101,'cevent_demo',api),'VizSeek:Timing');
end

function m = timingFixture(s,flag)
assert(s==101 && strcmp(flag,'include_missing'));
m.trials = [1 61;-1 -1;121 271];
end

function testWorkspace(t)
w = vizseekwb.VariableWorkspace();
verifyEqual(t,height(w.list()),0);
v = vizseekwb.DataAdapter('event',[1 3]);
a = w.registerOriginal('a',v);
verifyError(t,@()w.registerOriginal('a',v),'VizSeek:Duplicate');
verifyError(t,@()w.removeDerived('a'),'VizSeek:Original');
verifyError(t,@()w.registerDerived('bad',v,'z','Fixture','copy',struct()),'VizSeek:Missing');
b = w.registerDerived('b',v,'a','Fixture','copy',struct());
c = w.registerDerived('c',v,["a","b"],'Fixture','copy',struct());
verifyEqual(t,c.Provenance.ParentIDs,[a.ID b.ID]);
verifyError(t,@()w.removeDerived('b'),'VizSeek:Dependent');
w.removeDerived('c');
w.removeDerived('b');
verifyFalse(t,w.has('b'));
verifyEqual(t,w.get('a'),a);
end

function testEngine(t)
w = vizseekwb.VariableWorkspace();
v = vizseekwb.DataAdapter('cstream',[1 1;2 NaN]);
src = w.registerOriginal('src',v);
engine = vizseekwb.OperationEngine(w);
args = struct('Marker',17);
[out,r] = engine.execute('Fixture','copy',{'src'},args,'copy1',@copyFixture);
verifyEqual(t,out.Provenance.ParentIDs,src.ID);
verifyEqual(t,out.Provenance.Parameters,args);
verifyEqual(t,out.Variable.Metadata.Marker,17);
verifyEqual(t,r.Diagnostics.Handler.Rows,2);
verifyEqual(t,r.Diagnostics.Result.MissingRows,2);
verifyEqual(t,r.Status,'succeeded');
verifyError(t,@()engine.execute('Fixture','copy','src',args,'src',@copyFixture),'VizSeek:Duplicate');
verifyError(t,@()engine.execute('Fixture','copy','unknown',args,'fail',@copyFixture),'VizSeek:Missing');
verifyError(t,@()engine.execute('Fixture','bad','src',args,'fail',@copyFixture),'Fixture:Mode');
verifyError(t,@()engine.execute('Fixture','copy','src',42,'fail',@copyFixture),'VizSeek:Parameters');
verifyError(t,@()engine.execute('Fixture','copy','src',args,'fail',@badFixture),'VizSeek:Diagnostics');
verifyFalse(t,w.has('fail'));
verifyEqual(t,w.get('src'),src);
verifyEqual(t,numel(engine.History),6);
verifyEqual(t,engine.History(4).ErrorID,'Fixture:Mode');
verifyEqual(t,engine.History(6).Status,'failed');
w.removeDerived('copy1');
replacement = engine.execute('Fixture','copy','src',args,'copy1',@copyFixture);
verifyNotEqual(t,replacement.ID,engine.History(1).OutputID);
end

function [v,d] = copyFixture(inputs,params,mode)
assert(strcmp(mode,'copy'),'Fixture:Mode','Unknown fixture mode.');
v = vizseekwb.DataAdapter(inputs{1}.Type,inputs{1}.Raw,params);
d.Rows = height(v.Data);
end

function [v,d] = badFixture(inputs,~,~)
v = inputs{1};
d = containers.Map();
end


function testUnavailableOptionalMetadata(t)
missing = @missingFixture;
api = struct('type',@(n) 'cont','path',@(s,n) n, ...
    'read',@(s,n) [1.125 7],'info',missing, ...
    'timing',missing,'times',missing);
v = vizseekwb.DataAdapter.fromLab(9,'cont_fixture',api);
verifyEqual(t,v.Raw,[1.125 7]);
verifyEqual(t,numel(v.Diagnostics.MetadataWarnings),2);
verifyFalse(t,isfield(v.Metadata,'TrialFrames'));
verifyFalse(t,isfield(v.Metadata,'Units'));
api.read = missing;
verifyError(t,@()vizseekwb.DataAdapter.fromLab(9,'cont_fixture',api),'Fixture:Missing');
end

function out = missingFixture(sid,varargin)
if sid == 9
    error('Fixture:Missing','No fixture supplied.');
end
out = [];
end

function testSummaryTable(t)
w = vizseekwb.VariableWorkspace();
w.registerOriginal('source',vizseekwb.DataAdapter('event',[2 3]));
data = table("sample",1,'VariableNames',{'Group','Count'});
v = vizseekwb.DataAdapter('table',data,struct('Units','events'));
w.registerDerived('summary',v,'source','Fixture','table',struct());
p = w.preview('summary');
verifyEqual(t,p.Data,data);
verifyEqual(t,p.Type,'table');
verifyEqual(t,p.Metadata.Units,'events');
data.Properties.UserData = {containers.Map()};
verifyError(t,@()vizseekwb.DataAdapter('table',data),'VizSeek:Reference');
end




