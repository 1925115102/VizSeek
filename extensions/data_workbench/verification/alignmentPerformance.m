function report = alignmentPerformance(path)
% Estimated value payloads, not process peak memory. First scale warms up.
sizes = [5 1000;25 10000;100 100000;300 500000];
results = zeros(3,10);
for j=1:size(sizes,1)
    k = sizes(j,1); n = sizes(j,2);
    w = vizseekwb.VariableWorkspace;
    m = struct('SubjectID',1,'TrialID',1);
    t = (0:n-1)'/1000;
    a = linspace(1,t(end)-1,k)';
    w.registerOriginal('Base',vizseekwb.DataAdapter('event',[a a+.4],m));
    w.registerOriginal('Signal',vizseekwb.DataAdapter('cont',[t sin(t)],m));
    w.registerOriginal('Codes',vizseekwb.DataAdapter('cstream',[t mod((1:n)',7)],m));
    w.registerOriginal('Look',vizseekwb.DataAdapter('cevent',[a a+1 ones(k,1)],m));
    s = vizseekwb.AnalysisSession(w); s.select('Base');
    p = struct('Origin','onset','Window','onset','Offsets',[-2 3],'Policy','clip','Categories',[]);
    watch = tic;
    [e,r] = s.execute('Workflow','eventAlignment',w.list().Name,p,'Result');
    elapsed = toc(watch);
    d = r.Diagnostics.Handler;
    W = e.Variable.Data; A = e.Variable.Metadata.Alignment;
    assert(height(W)==k);
    prov = e.Provenance;
    prov.Workbench = e.Variable.Metadata.Workbench;
    for i=1:numel(A)
        prov.Index(i) = struct('SourceID',A(i).SourceID,'Rows',A(i).SourceRow, ...
            'WindowID',A(i).WindowID,'Clipped',A(i).Clipped,'Uses',A(i).Uses);
    end
    info = whos('W','A'); links = whos('prov');
    times = zeros(10,1);
    for i=1:10
        watch = tic;
        T = vizseekwb.alignedPage(w,'Result','Signal',ceil(k/2),1);
        times(i) = toc(watch);
        assert(height(T)==50);
    end
    if j>1
        results(j-1,:) = [k n sum(arrayfun(@(x)numel(x.SourceRow),A)) d.WindowSec d.ExtractionSec ...
            d.RelativeSec elapsed sum([info.bytes]) links.bytes median(times)*1000];
    end
end
report = array2table(results,'VariableNames',{'Windows','PerStream','Memberships','BuildSec','ExtractSec', ...
    'RelativeSec','TotalSec','RegistryAndSeriesBytes','LineageBytes','PageMedianMs'});
disp(report);
writetable(report,path);
end


