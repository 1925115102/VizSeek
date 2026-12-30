function tests = testInteraction
tests = functiontests(localfunctions);
end
function testNumericSyntax(t)
for s = ["[1, 3, 5]","[1 3 5]","1, 3, 5","1 3 5"]
    verifyEqual(t,vizseekwb.numberList(s,[]),[1 3 5]);
end
verifyEqual(t,vizseekwb.numberList('[-3.1, +.5 0 5e-2 0]',[]),[-3.1 .5 0 .05 0]);
verifyEqual(t,vizseekwb.numberList(sprintf('1\t-2 3'),[]),[1 -2 3]);
verifyEqual(t,vizseekwb.numberList('0,1',false),[0 1]);
end
function testInvalidLiterals(t)
for s = ["","[]","1;2","1:3","[1 2","1,,2",",1","1,","1e500","1e-500","NaN","1i","1 + 2","[1][2]","sqrt(4)"]
    verifyTrue(t,rejected(s,[]),s);
end
verifyTrue(t,rejected("2",false));
verifyTrue(t,rejected("-1",uint8(0)));
verifyTrue(t,rejected("1.5",int16(1)));
end
function bad = rejected(s,col)
bad = false;
try
    vizseekwb.numberList(s,col);
catch
    bad = true;
end
end
function testPresentation(t)
raw = table([0;NaN],[false;true],["";missing],categorical([1;NaN]),{[];false},...
    'VariableNames',{'Value','Flag','Label','Class','Array'});
x = vizseekwb.groupDisplay(raw);
verifyEqual(t,x.Flag,["No";"Yes"]);
verifyEqual(t,x.Value,raw.Value);
verifyEqual(t,x.Label(2),"[missing]");
verifyEqual(t,x.Class(2),"[missing]");
verifyEqual(t,x.Array,{'[]';'No'});
verifyTrue(t,islogical(raw.Flag) && iscategorical(raw.Class) && isempty(raw.Array{1}));
end
function testIndependentRules(t)
f = uifigure('Visible','off'); cleanup = onCleanup(@()delete(f));
host = uigridlayout(f,[1 1]); op = vizseekwb.operatorRegistry('Filter');
T = table([1;2],["A";"B"],'VariableNames',{'Code','Label'});
a = struct('Column','Code','Op','in','Value',[1 3]);
b = struct('Column','Label','Op','in','Value',["A","B"]);
p.Condition = struct('Op','and','Args',{{a,b}});
read = vizseekwb.parameterEditor(host,op.Modes,T([],:),@()disp('draft'),p);
verifyEqual(t,read(),p);
h = findall(host,'Tag','Members_2'); h.Data = {'B';'C'}; h.CellEditCallback(h,[]);
h = findall(host,'Tag','ListInput'); h.Value = '[-1, .5]'; h.ValueChangedFcn(h,[]);
p.Condition.Args{1}.Value = [-1 .5]; p.Condition.Args{2}.Value = ["B","C"];
verifyEqual(t,read(),p);
end
