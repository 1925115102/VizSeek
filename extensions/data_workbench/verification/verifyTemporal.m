function verifyTemporal(folder,sections)
% Use visible native controls, independent direct-engine references and synthetic rows.
if nargin<2, sections = "MABC"; end
if ~isfolder(folder), mkdir(folder); end
f = launchDataWorkbench('temporal');
guard = onCleanup(@()delete(f));
f.Position(3:4) = [1440 900];
g = @(tag)findall(f,'Tag',tag);
view = g('Preview');
if contains(sections,"M"), modes(); end
if contains(sections,"A"), naming(); end
if contains(sections,"B"), behavior(); end
if contains(sections,"C"), completion(); end
if contains(sections,"D")
    n = g('Navigation'); n.SelectedTab = findall(n,'Title','History'); n.SelectionChangedFcn(n,[]);
    assert(strcmp(g('HistoryPrev').Enable,'on'));
    push('HistoryPrev'); push('HistoryNext');
    for targetName = ["Response","Clips","Unknown","Complete"]
        edit('HistoryVariable',char(targetName));
        ledger = g('Ledger'); pos = find(strcmp(ledger.Data(:,6),targetName),1);
        assert(~isempty(pos)); ledger.CellSelectionCallback(ledger,struct('Indices',[pos 1]));
        d = g('DetailTabs'); d.SelectedTab = findall(d,'Title','Records'); d.SelectionChangedFcn(d,[]);
        t = g('RecordsTable').Data;
        switch targetName
            case "Response"
                assert(t.Status(3)=="observedEmpty" && t.Qualifying(2)==2);
                edit('RecordKind','Match links'); assert(g('RecordsTable').Data.RightSource(2)==2);
            case "Clips"
                assert(t.Empty(3) && t.CoverageKnown(3));
            case "Unknown"
                assert(t.Status(3)=="unknownCoverage"); capture('unknownAudit');
            case "Complete"
                edit('RecordKind','Match links'); assert(g('RecordsTable').Data.Status(3)=="observedEmpty");
        end
    end
    disp('D PASS: history paging, two-sided provenance, coverage and unmatched anchors')
end
drawnow; pause(1); drawnow;
disp('TEMPORAL PASS')
    function init(input,op,mode,right)
        show('Table'); edit('Input1',input); edit('Operator',op); edit('Mode',mode);
        if nargin>3, edit('Input2',right); end
    end
    function edit(tag,v)
        h = g(tag); assert(isscalar(h),'Missing %s',tag);
        h.Value = v; h.ValueChangedFcn(h,[]);
    end
    function fill(tag,a)
        h = g(tag); h.Data = a; h.CellEditCallback(h,[]);
    end
    function push(tag)
        h = g(tag); assert(isscalar(h) && strcmp(h.Enable,'on'),'%s %s',tag,join(string(g('Command').Value)));
        h.ButtonPushedFcn(h,[]);
    end
    function execute(name)
        edit('Output',name); push('Execute');
        assert(strcmp(g('Input1').Value,name),'%s %s',name,join(string(g('StatusSummary').Value)));
    end
    function show(name)
        t = g('PreviewTabs'); t.SelectedTab = findall(t,'Title',name);
        t.SelectionChangedFcn(t,[]);
    end
    function capture(name)
        drawnow; pause(.5); exportapp(f,fullfile(folder,[name '.png']));
    end
    function modes()
        w = vizseekwb.VariableWorkspace(); vizseekwb.temporalDemo(w); engine = vizseekwb.OperationEngine(w);
        catalog = vizseekwb.operatorRegistry();
        count = 0;
        for item = catalog([3 8 4])
            for spec = item.Modes
                op = char(item.Name); mode = char(spec.Name); disp(mode)
                name = ['check_' mode]; parents = ["X","Y"];
                if strcmp(mode,'registry'), parents(1) = "check_absolute"; end
                parents = parents(1:spec.InputCount);
                inputs = cellstr(parents);
                if numel(inputs)==2, init(inputs{1},op,mode,inputs{2}); else, init(inputs{1},op,mode); end
                q = spec.Example;
                switch mode
                    case 'absolute'
                        fill('Bounds',{0,2;1,3}); q.Bounds = [0 2;1 3];
                    case 'trial'
                        edit('Policy','contained'); q.Policy = 'contained';
                    case 'event'
                        edit('Policy','overlap'); q.Policy = 'overlap';
                    case 'relative'
                        edit('Reference','interval'); edit('RelativeTime',true);
                        edit('Origin','offset'); fill('Offsets',{-1,1});
                        q.Reference = 'interval'; q.RelativeTime = true; q.Origin = 'offset'; q.Offsets = [-1 1];
                    case {'previous','next'}
                        edit('Offset',2); q.Offset = 2;
                    case 'pair'
                        edit('Order','columns'); fill('OrderBy',{'OnsetSec'});
                        edit('UsePartition',true); fill('Partition',{'TrialID'});
                        q.Order = 'columns'; q.OrderBy = "OnsetSec"; q.Partition = "TrialID";
                    case 'gap'
                        edit('Name','Delay'); q.Name = 'Delay';
                    case 'transition'
                        edit('ExcludeSelf',true); q.ExcludeSelf = true;
                    case 'run'
                        edit('UseMaxGap',true); edit('MaxGap',.5); q.MaxGap = .5;
                    case 'key'
                        fill('Keys',{'Code','Code';'TrialID','TrialID'});
                        q.Keys = ["Code","Code";"TrialID","TrialID"];
                        edit('Join','full'); q.Join = 'full'; edit('Limit',100); q.Limit = 100;
                    case 'category'
                        edit('Category.Rule','mapped'); fill('Category.Map',{1,2;2,1;3,3});
                        q.Category.Rule = 'mapped'; q.Category.Map = struct('Left',[1;2;3],'Right',[2;1;3]);
                        q.Category.Unmapped = 'exclude';
                    case 'temporal'
                        edit('Time.Relation','relative'); fill('Time.Offsets',{-1,2});
                        edit('Selection','topK'); edit('K',2); edit('Reuse','exclusive');
                        q.Time.Relation = 'relative'; q.Time.Reference = 'start'; q.Time.Offsets = [-1 2];
                        q.Selection = 'topK'; q.OrderBy = 'OnsetSec'; q.K = 2;
                        q.Reuse = 'exclusive'; q.Assignment = 'leftInput';
                end
                expected = engine.execute(op,mode,parents,q,name);
                cmd = string(g('Command').Value); execute(name);
                assert(isequaln(view.Data,expected.Variable.Data),mode);
                show('Analysis'); t = g('Analysis').Data;
                ref = expected.Variable.Metadata.Workbench;
                if strcmp(op,'Sequence')
                    assert(isequaln(t.Related,ref.Sequence.Related));
                elseif strcmp(op,'Slice')
                    assert(isequal(t.Selected,ref.Slice.Registry.Selected));
                    edit('Metric','Window links'); assert(isequal(g('Analysis').Data.OriginalRow,ref.RowIDs));
                elseif strcmp(mode,'registry')
                    assert(isequal(t.WindowID,expected.Variable.Data.WindowID));
                else
                    assert(isequaln(t.RightRow,ref.Match.RightRows) && isequaln(t.LeftRow,ref.Match.LeftRows));
                end
                show('Table'); push('Undo'); edit('Output',name);
                assert(strcmp(g('Execute').Enable,'off') && strcmp(g('Redo').Enable,'on'));
                push('Redo'); assert(isequaln(view.Data,expected.Variable.Data)); push('Revise');
                assert(strcmp(g('Input1').Value,inputs{1}));
                if numel(inputs)>1, assert(strcmp(g('Input2').Value,inputs{2})); end
                restored = string(g('Command').Value);
                assert(isequal(restored(2:end),cmd(2:end)),mode);
                execute([name '_alt']); assert(isequaln(view.Data,expected.Variable.Data));
                edit('Input1',name); assert(isequaln(view.Data,expected.Variable.Data));
                count = count+1;
            end
        end
        assert(count==14); disp('14 modes direct comparison, links, restore, branch and duplicate refusal PASS')
    end
    function naming()
        init('ChildEye','Slice','relative','ParentNaming');
        fill('Offsets',{0,3}); execute('FixedAudit');
        show('Analysis'); assert(height(g('Analysis').Data)==3); capture('windows');
        init('ParentNaming','Sequence','next'); fill('Columns',{'OnsetSec'}); fill('Names',{'NextOn'}); execute('Following');
        init('Following','Mutate','subtract'); edit('Left','NextOn'); edit('Right',.1); edit('Name','Cut'); execute('Cutoff');
        init('Cutoff','Mutate','ifelse'); edit('RuleColumn','NextOn'); edit('Comparison','ismissing');
        edit('Then',12); edit('ElseType','Column'); edit('Else','Cut'); edit('Name','Stop'); execute('Limits');
        assert(all(abs(view.Data.Stop-[5.9;9.9;12])<1e-10));
        init('Limits','Match','temporal','ChildEye');
        edit('Join','left'); edit('UseKeys',true); fill('Keys',{'SubjectID','SubjectID'});
        edit('UseCategory',true); edit('UseCoverage',true); fill('Coverage',{true});
        fill('Time.Left',{'OnsetSec';'Stop'}); edit('Time.Relation','coversOnset');
        show('Schematic'); capture('covers'); execute('Already');
        assert(isequal(view.Data.MatchStatus,["matched";"observedEmpty";"observedEmpty"]));
        push('Revise'); edit('Time.Relation','startsWithin'); edit('Selection','first'); edit('OrderBy','OnsetSec');
        execute('Response'); assert(isequaln(view.Data.R_OnsetSec,[NaN;6.4;NaN]));
        show('Analysis'); capture('match'); edit('Metric','Anchors');
        assert(isequal(g('Analysis').Data.Qualifying,[0;2;0]));
        init('Response','Mutate','subtract'); edit('Name','Latency'); edit('Left','R_OnsetSec');
        edit('RightType','Column'); edit('Right','L_OnsetSec'); execute('Lags');
        assert(abs(view.Data.Latency(2)-.4)<1e-12);
        init('Lags','Match','key','Already'); fill('Keys',{'L_OnsetSec','L_OnsetSec'}); execute('Both');
        init('Both','Filter','where'); edit('RuleColumn','R_MatchStatus'); edit('Threshold','observedEmpty'); execute('Eligible');
        assert(height(view.Data)==2);
        init('Eligible','Mutate','ifelse'); edit('RuleColumn','L_Latency'); edit('Comparison','range');
        push('And'); edit('RuleColumn','L_MatchStatus'); edit('Threshold','matched');
        edit('Name','Hit'); execute('Hits'); assert(isequal(view.Data.Hit,[1;0]));
        init('Hits','Aggregate','summary'); edit('Method','proportion'); edit('Column','Hit'); edit('Denominator','rows');
        edit('StatName','Rate'); execute('Rate1'); assert(view.Data.Rate==.5);
        edit('Input1','Hits'); push('Revise'); rule = g('Rule'); edit('Rule',rule.Items{2}); edit('High',.3); execute('Strict');
        assert(isequal(view.Data.Hit,[0;0])); edit('Input1','Rate1'); assert(view.Data.Rate==.5);
        disp('A PASS: already looking excluded, latency 0.4, rate 0.5, alternative 0.3 s branch')
    end
    function behavior()
        init('Behavior','Select','include');
        for k = {'SubjectID','TrialID'}
            h = g('Selected'); h.Value = k{1}; push('Remove');
        end
        execute('Events');
        init('Events','Sequence','gap'); execute('AllGaps'); assert(isequal(view.Data.Gap,[.5;1]));
        show('Analysis'); assert(isequal(g('Analysis').Data.RelatedSource,[2;3])); capture('sequence');
        init('Events','Filter','where'); edit('Comparison','eq'); edit('Threshold',1); execute('OnlyA');
        init('OnlyA','Sequence','gap'); execute('AGap'); assert(isequal(view.Data.Gap,2));
        init('Events','Sequence','transition'); execute('Transitions');
        assert(isequal(view.Data.From,[1;2]) && isequal(view.Data.To,[2;1]));
        init('Transitions','Filter','where'); edit('RuleColumn','From'); edit('Comparison','eq'); edit('Threshold',1);
        push('And'); edit('RuleColumn','To'); edit('Comparison','eq'); edit('Threshold',1); execute('AA');
        assert(isempty(view.Data));
        init('Observation','Sequence','next'); execute('Scoped'); assert(isequaln(view.Data.Neighbor,[7;NaN;NaN]));
        init('X','Match','temporal','Y'); edit('Time.Relation','overlap'); execute('Touch');
        assert(height(view.Data)==3); show('Analysis'); edit('Metric','Anchors');
        assert(all(g('Analysis').Data.Selected==1));
        init('X','Match','key','Y'); fill('Keys',{'SubjectID','SubjectID'}); edit('Join','semi');
        execute('Many'); show('Analysis'); assert(contains(g('Analysis').Data.RightSet(1),'3 total'));
        init('Ties','Sequence','gap'); execute('OverlapGap'); assert(isequal(view.Data.Gap,[-2;0]));
        show('Analysis'); assert(contains(join(string(g('Overview').Value)),'DuplicateOrdering 1'));
        init('Unscoped','Sequence','next'); edit('Output','Refused'); push('Execute'); assert(strcmp(g('History').Data{1,5},'Failed'));
        disp('B PASS: protected trial and subject, gaps 0.5/1 vs 2, AA empty, ties and negative gaps')
    end
    function completion()
        init('Observation','Slice','relative','Anchor'); fill('Offsets',{0,3});
        edit('UseCoverage',true); fill('Coverage',num2cell(repmat([0 8],3,1))); execute('Clips');
        show('Analysis'); capture('coverage'); assert(isequal(g('Analysis').Data.Selected,[2;1;0]));
        init('Clips','Match','registry'); execute('Registry');
        init('Clips','Mutate','duration'); edit('Name','D'); execute('Dur');
        init('Dur','Group','by'); push('Remove'); h = g('Available'); h.Value = 'WindowID';
        push('Add'); edit('Missing','error'); execute('ByWindow');
        init('ByWindow','Aggregate','summary'); edit('Method','sum'); edit('Column','D');
        edit('StatName','Total'); push('NewExpr'); execute('Stats');
        init('Registry','Match','key','Stats'); fill('Keys',{'WindowID','WindowID'}); edit('Join','left'); execute('Complete');
        assert(isequaln(view.Data.R_Total,[2;1.5;NaN]) && isequaln(view.Data.R_N,[2;1;NaN]));
        assert(view.Data.MatchStatus(3)=="observedEmpty"); show('Analysis'); capture('complete');
        init('Complete','Mutate','ifelse'); edit('Name','Confirmed');
        edit('RuleColumn','MatchStatus'); edit('Threshold','observedEmpty'); push('And');
        edit('RuleColumn','L_Selected'); edit('Comparison','eq'); edit('Threshold',0);
        edit('Then',0); edit('ElseType','Column'); edit('Else','R_Total'); execute('Filled');
        assert(isequal(view.Data.Confirmed,[2;1.5;0]));
        init('Observation','Slice','relative','Anchor'); fill('Offsets',{0,3}); execute('Unknown');
        show('Analysis'); assert(g('Analysis').Data.Status(3)=="unknownCoverage");
        push('Undo'); init('X','Match','key','Y'); edit('Limit',1); edit('Output','OverLimit'); push('Execute');
        assert(strcmp(g('History').Data{1,5},'Failed') && strcmp(g('Redo').Enable,'on'));
        push('Redo'); assert(strcmp(g('Input1').Value,'Unknown'));
        init('Millis','Slice','absolute'); edit('UseTimeFields',true); fill('TimeFields',{'A';'B'});
        edit('Output','BadTime'); push('Execute'); assert(strcmp(g('History').Data{1,5},'Failed'));
        init('Empty','Slice','absolute'); execute('NoRows'); show('Analysis'); assert(g('Analysis').Data.Empty(1));
        f.Position(3:4) = [1050 760]; init('X','Match','temporal','Y'); show('Schematic'); capture('compact');
        disp('C PASS: completion [2 1.5 NaN], explicit confirmed zero, unknown coverage and limit failure')
    end
end


