function results = benchmarkWorkbench(destination,sizes)
% Synthetic only. Timing covers execute calls, not fixture creation or whos.
if nargin<1, destination = ''; end
if nargin<2, sizes = [1000 10000 100000 1000000]; end
validateattributes(sizes,{'double'},{'vector','positive','integer','<=',1e6});
cases = ["Select","Filter","Slice","SliceOverlap","Match","MatchDense", ...
    "Group","Mutate","Aggregate","Sequence","Pipeline","WindowPipeline"];
results = table();
measure(100,'Select');
stop = false(size(cases));
for n = sort(sizes(:))'
    for k=1:numel(cases)
        label = cases(k);
        r = struct('Case',label,'InputRows',n,'RightRows',0,'OutputRows',NaN, ...
            'Seconds',NaN,'InputBytes',NaN,'OutputBytes',NaN,'LineageBytes',NaN, ...
            'ReportBytes',NaN,'Candidates',NaN,'Groups',NaN,'Windows',NaN,'Status',"ok");
        [u,~] = memory;
        if stop(k) || u.MemAvailableAllArrays < 2e9 || u.MaxPossibleArrayBytes<512e6
            r.Status = "skipped: resource guard";
        else
            try
                r = measure(n,label,r);
                stop(k) = r.Seconds>20 || r.OutputBytes+r.LineageBytes+r.ReportBytes>512e6;
            catch err
                r.Status = "error: "+string(err.identifier);
                stop(k) = true;
            end
        end
        results = [results;struct2table(r)]; %#ok<AGROW>
        if ~isempty(destination), writetable(results,destination); end
    end
end
end

function r = measure(n,label,r)
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
t = (0:n-1)';
data = [t t+1 mod(t,10)];
v = vizseekwb.DataAdapter('cevent',data,struct('SubjectID',1,'TrialID',1));
w.registerOriginal('a',v);
if nargin==2
    g.execute('Select','include','a',struct('Columns','Code'),'warm');
    r = [];
    return
end
r.InputBytes = footprint(v.Data);
args = {'a'};
p = struct();
method = label;
group = struct('Keys','Code','Missing','error');
summary = struct('Expressions',{{struct('Method','countRows','Name','N'), ...
    struct('Method','mean','Column','OnsetSec','Name','Avg')}});
slice = struct('Policy','clip','Bounds',[0 n/2;n/2 n]);
switch label
    case "Select"
        mode = 'include'; p.Columns = ["Code","OnsetSec"];
    case "Filter"
        mode = 'where'; p.Condition = struct('Column','Code','Op','lt','Value',5);
    case {"Slice","SliceOverlap"}
        method = "Slice"; mode = 'absolute'; p = slice; r.Windows = 2;
        if label=="SliceOverlap", p.Bounds = [0 .75*n;.25*n n]; end
    case {"Match","MatchDense"}
        method = "Match"; mode = 'key';
        density = 1+3*(label=="MatchDense");
        m = min(n,20000);
        right = table(mod((0:m*density-1)',m),'VariableNames',{'Key'});
        w.registerOriginal('b',vizseekwb.DataAdapter('table',right));
        args = {["a","b"]};
        p = struct('Keys',["OnsetSec","Key"],'Reuse','allow','Join','inner');
        r.InputBytes = r.InputBytes+footprint(right);
        r.RightRows = height(right);
        r.Candidates = height(right);
    case "Group"
        mode = 'by'; p = group; r.Groups = 10;
    case "Mutate"
        mode = 'duration'; p.Name = 'D';
    case "Aggregate"
        mode = 'summary'; p = summary; r.Groups = 1;
    case "Sequence"
        mode = 'gap'; p = struct('Order','onset','Name','Gap','Difference',["OffsetSec","OnsetSec"]);
    case {"Pipeline","WindowPipeline"}
        method = "Aggregate"; mode = 'summary'; p = summary; r.Groups = 10;
end
clock = tic;
if label=="Pipeline" || label=="WindowPipeline"
    if label=="WindowPipeline"
        g.execute('Slice','absolute','a',slice,'s');
        g.execute('Sequence','gap','s',struct('Order','onset','Name','Gap', ...
            'Difference',["OffsetSec","OnsetSec"]),'d');
        group.Keys = ["WindowID","Code"];
        r.Windows = 2;
    else
        g.execute('Mutate','duration','a',struct('Name','D'),'d');
    end
    h = g.execute('Group','by','d',group,'by');
    args = {'by'};
    r.Groups = h.Variable.Metadata.Workbench.Group.Count;
end
[e,report] = g.execute(method,mode,args{1},p,'out');
r.Seconds = toc(clock);
r.OutputRows = height(e.Variable.Data);
r.OutputBytes = footprint(e.Variable.Data);
r.LineageBytes = footprint(e.Variable.Metadata.Workbench)+footprint(e.Provenance);
r.ReportBytes = footprint(g.History);
if method=="Match", assert(report.Diagnostics.Handler.CandidatePairs==r.Candidates); end
end

function b = footprint(x)
if isempty(x), b = 0; return; end
s = whos('x');
b = s.bytes;
end

