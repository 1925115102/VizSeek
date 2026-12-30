function entries = operatorRegistry(query)
% operatorRegistry() returns OP01..OP08. Query by exact ID or name.
% Example parameters use a cevent snapshot with SubjectID and TrialID.
persistent registry
if isempty(registry)
    registry = build();
end
entries = registry;
if nargin
    key = string(vizseekwb.DataAdapter.name(query));
    entries = entries([entries.ID]==key | [entries.Name]==key);
    assert(~isempty(entries),'VizSeek:Operator','Unknown operator.');
end
end

function all = build()
all = struct([]);
col = struct('Column','Code');
condition = struct('Op','ge','Column','Code','Value',1);
cols = param("Columns","column list",true);
name = param("Name","new column",true);
column = param("Column","column",true);
policy = param("Policy","enum",true,["clip","overlap","contained","onsetWithin","offsetWithin"]);
bounds = param("Bounds","N x 2 seconds",true);
units = param("Units","enum",false,"s",[],"Required with TimeFields");
tf = param("TimeFields","1 or 2 columns",false,[],[],"Ordinary tables only, point or start/end");
cond = param("Condition","predicate",true,["eq","ne","gt","ge","lt","le","in","range","ismissing","and","or","not"]);
cond.Children = [param("Op","enum",true,cond.Allowed), ...
    param("Column","column",false,[],[],"leaf"),param("Value","scalar or vector",false,[],[],"leaf except ismissing"), ...
    param("Args","predicate cell",false,[],[],"and/or >=2, not exactly 1"), ...
    param("Inclusive","logical pair",false,[],[true true],"range only")];
for k = ["include","exclude","reorder"]
    add(1,"Select","列投影与重排",k,1,cols,struct('Columns',"Code"),"projection","Nonempty distinct names. reorder needs all columns.");
end
all(1).Modes(3).Example.Columns = ["OnsetSec","OffsetSec","Code","SubjectID","TrialID"];
add(2,"Filter","三值条件筛选","where",1,cond,struct('Condition',condition),"row subset","Only true survives. Missing is unknown.");
for k = ["absolute","trial","event","relative"]
    base = [policy,tf,units,param("Coverage","N x 2 seconds",false,[],[],"one per window or NaN pair"), ...
        param("SharedScope","logical",false,[],false,"Confirm missing shared identity on anchored slices")];
    p = struct('Policy','clip');
    count = 1;
    if ismember(k,["absolute","trial"])
        b = bounds; b.Required = k=="absolute"; b.Constraint = "trial can use TrialTimesSec";
        common = [base b param("SubjectID","ID scalar/vector",false) param("TrialID","ID scalar/vector",false)];
        p.Bounds = [0 3];
    else
        count = 2;
        common = [base param("TrialBounds","N x 2 seconds",false)];
        if k=="relative"
            common = [base param("TrialBounds","N x 2 seconds",false) param("Reference","enum",true,["onset","offset","interval"]), ...
                param("Offsets","1 x 2 seconds",true),param("RelativeTime","logical",false,[],false), ...
                param("Origin","enum",false,["onset","offset"],[],"iff interval and RelativeTime")];
            p.Reference = 'onset'; p.Offsets = [0 1];
        end
    end
    add(3,"Slice","按实验秒截取窗口",k,count,common,p,"WindowID and Slice registry","Unsliced pre-summary rows only. Table requires TimeFields and Units. No Sequence or Match results.");
end
for k = ["key","category","temporal"]
    p = struct('Join','inner','Reuse','allow','Keys',["Code","Code"]);
    cat = param("Category","struct",k=="category");
    cat.Children = [param("Left","column",true) param("Right","column",true) ...
        param("Rule","enum",true,["same","different","mapped","target"]) ...
        param("Missing","enum",true,["exclude","error","label"],[],"label only for target") ...
        param("Map","table or struct",false,[],[],"Left and Right columns, required for mapped") ...
        param("Unmapped","enum",false,["exclude","error","label"],[],"iff Map, label only for target")];
    time = param("Time","struct",k=="temporal");
    time.Children = [param("Left","1 or 2 columns",true),param("Right","1 or 2 columns",true), ...
        param("Units","enum",true,"s"),param("Relation","enum",true, ...
        ["overlap","contains","containedBy","coversOnset","coversOffset","startsWithin","endsWithin","before","after","relative"]), ...
        param("Reference","enum",false,["start","end"],[],"iff relative"), ...
        param("Offsets","1 x 2 seconds",false,[],[],"iff relative, increasing")];
    if k=="category"
        p.Category = struct('Left','Code','Right','Code','Rule','same','Missing','exclude');
    elseif k=="temporal"
        p.Time = struct('Left',["OnsetSec","OffsetSec"],'Right',["OnsetSec","OffsetSec"],'Units','s','Relation','overlap');
    end
    defs = [param("Join","enum",true,["inner","left","right","full","semi","anti"]), ...
        param("Reuse","enum",true,["allow","exclusive"]),param("Assignment","enum",false,"leftInput",[],"iff exclusive"), ...
        param("Keys","N x 2 string",k=="key",[],[],"Required without Time"),cat,time, ...
        param("MissingKey","enum",false,["exclude","equal","error"],"exclude"), ...
        param("Selection","enum",false,["all","first","last","nearest","maxOverlap","topK"],"all","nearest needs Time, maxOverlap needs intervals"), ...
        param("OrderBy","numeric column",false,[],[],"iff first, last or topK"), ...
        param("K","positive integer",false,[],[],"iff topK"), ...
        param("SingleScope","logical",false,[],false),param("Coverage","logical scalar/vector",false), ...
        param("Limit","positive integer",false,[],100000), ...
        param("Prefixes","string pair",false,[],["L_","R_"]),param("LeftNames","string vector",false,[],[],"all left columns"), ...
        param("RightNames","string vector",false,[],[],"all right columns"), ...
        param("Cardinality","enum",false,["oneToOne","oneToMany","manyToOne","manyToMany"],"manyToMany"), ...
        param("Violation","enum",false,["error","report"],"error")];
    add(4,"Match","键、类别与时间关系",k,2,defs,p,"MatchStatus and role columns","Time excludes aggregate and prior Match. Temporal identities must agree. Limit guards candidates and output.");
end
add(4,"Match","键、类别与时间关系","registry",1,[],struct(),"one row per requested window","Requires Workbench.Slice, not an arbitrary table.");
add(5,"Group","声明或取消分组","by",1,[param("Keys","column list",true), ...
    param("Missing","enum",true,["include","exclude","error"])],struct('Keys','Code','Missing','include'),"unchanged rows with Group","Keys must be distinct scalar-valued columns.");
add(5,"Group","声明或取消分组","ungroup",1,[],struct(),"unchanged rows without Group","Empty struct.");
for k = ["add","subtract","multiply","divide","ratio","duration","abs","log","sqrt","constant","ifelse","map","bin"]
    p = struct('Name','Derived'); defs = name;
    switch k
        case {"add","subtract","multiply","divide","ratio"}
            defs = [name param("Left","operand",true) param("Right","operand",true)];
            p.Left = col; p.Right = 2;
        case {"abs","log","sqrt"}
            defs = [name column]; p.Column = 'Code';
        case "constant"
            defs = [name param("Value","scalar",true)]; p.Value = 1;
        case "ifelse"
            defs = [name cond param("Then","operand",true) param("Else","operand",true)];
            p.Condition = condition; p.Then = 1; p.Else = 0;
        case "map"
            defs = [name column param("Keys","unique vector",true) param("Values","same length vector",true)];
            p.Column = 'Code'; p.Keys = [1 2]; p.Values = [2 1];
        case "bin"
            defs = [name column param("Edges","strictly increasing numeric vector",true)];
            p.Column = 'Code'; p.Edges = [0 1 3];
    end
    add(6,"Mutate","逐行新增一列",k,1,defs,p,"same rows plus named column","No overwrite. Operand is scalar or struct with Column. duration needs OnsetSec and OffsetSec in seconds.");
end
expr = param("Expressions","nonempty cell vector of structs",true);
expr.Children = [name param("Method","enum",true,["countRows","countValid","countMissing","countDistinct","sum","mean","median","std","variance","min","max","quantile","iqr","mad","weightedMean","proportion"]), ...
    param("Column","column",false,[],[],"all except countRows"), ...
    param("Normalization","enum",false,["sample","population"],[],"iff std or variance"), ...
    param("Probability","scalar [0,1]",false,[],[],"iff quantile"),param("Weight","numeric column",false,[],[],"iff weightedMean"), ...
    param("Denominator","enum",false,["rows","valid"],[],"iff proportion, binary column")];
add(7,"Aggregate","按组或全表汇总","summary",1,expr,struct('Expressions',{{struct('Name','N','Method','countRows')}}), ...
    "ungrouped summary table","Unique output names. Non-count methods need numeric or logical data.");
for k = ["previous","next","pair","gap","transition","run"]
    p = struct('Order','onset');
    base = [param("Order","enum",true,["input","onset","offset","timestamp","columns"]), ...
        param("OrderBy","column list",false,[],[],"iff columns"),param("Partition","column list",false), ...
        param("SingleScope","logical",false,[],false),tf,units];
    switch k
        case {"previous","next","pair"}
            args = [base cols param("Names","column list",true,[],[],"one new name per column")]; defs = args;
            p.Columns = 'Code'; p.Names = 'Neighbor';
            if k~="pair", defs = [args param("Offset","positive integer",false,[],1)]; end
        case "gap"
            defs = [base name param("Difference","string pair",true,[],[],"current then next temporal column")];
            p.Name = 'Gap'; p.Difference = ["OffsetSec","OnsetSec"];
        otherwise
            args = [base param("Category","column",true) param("Missing","enum",true,["include","break","error"])];
            p.Category = 'Code'; p.Missing = 'break';
            if k=="transition"
                defs = [args param("ExcludeSelf","logical",false,[],false)];
            else
                defs = [args param("MaxGap","nonnegative seconds",false)];
            end
    end
    output = "same rows with sequence annotations";
    if ismember(k,["pair","transition","gap"]), output = "adjacent pair table"; end
    add(8,"Sequence","分区内有序关系",k,1,defs,p,output,"No aggregate, prior Sequence or Match. Preserve SubjectID, TrialID and WindowID. Declare missing scope.");
end

    function add(id,label,description,mode,count,params,example,output,limits)
        if id>numel(all)
            item = struct('SchemaVersion',1,'ID',compose("OP%02d",id),'Name',label,'Description',description,'Modes',struct([]));
            all = [all item];
        end
        types = {["cont","cstream","event","cevent","table"]};
        if count==2
            types{2} = types{1};
            if id==3, types{2} = ["event","cevent","table"]; limits = limits+" Second input needs original event/cevent lineage."; end
        end
        if mode=="registry", types{1} = "table"; end
        if isempty(params), params = repmat(name,0,1); end
        params = dependencies(params,label);
        row = struct('Name',mode,'InputCount',count,'InputTypes',{types},'Parameters',params, ...
            'Example',example,'OutputType',"table",'Output',output,'Limitations',limits);
        all(id).Modes = [all(id).Modes row];
    end
end

function s = param(name,type,required,allowed,default,condition)
if nargin<4, allowed = []; end
if nargin<5, default = []; end
if nargin<6, condition = ""; end
s = struct('Name',name,'Type',type,'Required',required,'Allowed',allowed, ...
    'Default',default,'HasDefault',~isempty(default),'Constraint',condition,'RequiredWhen',struct([]),'Children',struct([]));
end



function defs = dependencies(defs,scope)
% Declarative sibling-field requirements for parameter editors. The engine
% remains authoritative for data-dependent checks and forbidden fields.
for i=1:numel(defs)
    k = defs(i).Name;
    if ~isempty(defs(i).Children)
        defs(i).Children = dependencies(defs(i).Children,k);
    end
    field = ""; values = strings(1,0); test = "in";
    switch scope+"."+k
        case "Match.Assignment", field = "Reuse"; values = "exclusive";
        case "Match.OrderBy", field = "Selection"; values = ["first","last","topK"];
        case "Match.K", field = "Selection"; values = "topK";
        case "Match.Keys", field = "Time"; test = "absent";
        case "Match.Time", field = "Selection"; values = ["nearest","maxOverlap"];
        case "Time.Reference", field = "Relation"; values = "relative";
        case "Time.Offsets", field = "Relation"; values = "relative";
        case "Category.Map", field = "Rule"; values = "mapped";
        case "Category.Unmapped", field = "Map"; test = "present";
        case "Sequence.OrderBy", field = "Order"; values = "columns";
        case {"Sequence.Units","Slice.Units"}, field = "TimeFields"; test = "present";
        case {"Sequence.TimeFields","Slice.TimeFields"}, field = "Units"; test = "present";
        case "Expressions.Normalization", field = "Method"; values = ["variance","std"];
        case "Expressions.Probability", field = "Method"; values = "quantile";
        case "Expressions.Weight", field = "Method"; values = "weightedMean";
        case "Expressions.Denominator", field = "Method"; values = "proportion";
        case "Expressions.Column", field = "Method"; values = "countRows"; test = "notIn";
        case "Condition.Args", field = "Op"; values = ["and","or","not"];
        case "Condition.Column", field = "Op"; values = ["and","or","not"]; test = "notIn";
        case "Condition.Value", field = "Op"; values = ["and","or","not","ismissing"]; test = "notIn";
    end
    if field~=""
        defs(i).RequiredWhen = struct('Field',field,'Test',test,'Values',values);
    end
end
end
