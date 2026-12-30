# 15　Data Workbench 基础设施 · Sprint 1

## 范围和目录

独立 MATLAB 包位于 `extensions/data_workbench/`，仅添加包的父目录即可。无需运行原应用，未修改启动脚本、实验室库、媒体控制器、界面布局或时间转换。八类操作的设计边界见 [14](14_core_operator_specification.md)。

|相对文件|实际职责|
|---|---|
|`+vizseekwb/DataAdapter.m`|12 起构造只读快照，90 起读取 multi-lib，138 起检查名称与值类型|
|`+vizseekwb/VariableWorkspace.m`|9–67 注册、查询、预览和删除，68 起解析父引用，95 起内部登记|
|`+vizseekwb/OperationEngine.m`|12 起绑定工作区，18 起校验执行请求、调用受信处理函数、登记结果及历史|
|`tests/testInfrastructure.m`|MATLAB 函数式测试与仅在测试文件内定义的回调|

### 从 VizSeek 根目录开始

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root)
w = vizseekwb.VariableWorkspace();
m = struct('Source','synthetic','Variable','cont_demo', ...
           'SubjectID',[101;101;202],'TrialID',[1;2;1],'Units','mm');
x = [10.125 7; 20.25 NaN; 10.125 4];
v = vizseekwb.DataAdapter('cont',x,m);
w.registerOriginal('demo',v);
disp(w.list())
disp(w.preview('demo',2))
original = w.get('demo');
assert(isequaln(original.Variable.Raw,x))
engine = vizseekwb.OperationEngine(w);
```

示例的 ID 和数据均为人工值。仅在当前 MATLAB 会话添加路径，不需要 savepath、genpath 或持久化配置。销毁所有持有该工作区的引用后内存记录不再保留。

## 1　DataAdapter

`v = vizseekwb.DataAdapter(type,raw,metadata)` 的 metadata 可省，默认空标量结构体。类型区分大小写。快照为 sealed 值类，Type、Raw、Data、Metadata、Diagnostics 五个属性只能在类内设置。Raw 保留输入矩阵、尺寸、数值类和行序。Data 是具名 table。输入矩阵必须是实数、非稀疏、二维原生数值。未自动换单位、重采样、填缺失、按时间排序或裁剪。

|type|最低列数与表字段|额外规则|
|---|---|---|
|cont|2，TimeSec、Value|多通道用 Value1、Value2 等|
|cstream|2，TimeSec、Code|附加列用 Extra3 起，不解释为 trial|
|cevent|3，OnsetSec、OffsetSec、Code|附加列用 Extra4 起|
|event|2，OnsetSec、OffsetSec|没有自动生成类别码|
|table|普通 MATLAB table，按原列名保留|只供非时间分析结果使用，不是新的 multi-lib 类型。不支持 timetable 或自定义属性；列和 UserData 也要符合值类型限制|

裸 [] 在 Raw 仍是 0×0，表视图按声明类型补空列。0×N 输入按实际宽度验证。列名 Sec 表示本接口的实验秒输入约定，不推测数值单位或数据采样率。合成调用者须提供符合该约定的时间。Units 仅在显式提供时存在，保存在 Metadata，不自动写入 VariableUnits。

矩阵模式下，metadata.SubjectID 和 TrialID 可分别为数值或 string 标量或逐行向量。标量在表视图内广播，向量个数必须等于行数，原 metadata 保持不变。没有给出的 ID 不生成列。调用者负责 ID 的业务有效性和作用域。表模式不自动加列。

**诊断**　RowCount 为行数，矩阵另给 MissingRows（任一列 NaN）、NonfiniteRows（含 Inf）和 InvalidIntervals（事件端点非有限或结束不晚于开始）。均为 MATLAB 1 基源行索引。标记不删除行，不将负值或类别 0 自动视为无效。表结果仅统计行数。未来对类别字典、排序、试次合法性和数据质量的校验由具体操作负责。

### 只读实验室路径

`v = vizseekwb.DataAdapter.fromLab(sid,variable)` 需要实验室已配置 path 和读取权限。只接受数值整数 SID 和不带路径或 .mat 后缀的基名。引用 [02](02_data_interface.md) 和 [05](05_variable_contract.md) 的接口，顺序如下。

1. get_data_type 与 get_variable_path 解析名称和来源，get_variable 读取完整记录。未调用 get_variable_by_trial_cat，避免丢失跨试次事件的完整端点。返回非数值结构或不支持的前缀会报错，不以空数据代替读取失败。
2. Metadata.Source 为 multi-lib，Variable、Path、SubjectID 分别记录基名、解析路径和请求主体。var_info 结果保留在 Info。若有标量结构体字段 info.units，另存 Units；其他字段原样保留，不猜测单位。
3. get_timing(sid,'include_missing') 的 trials 保存为 TrialFrames。ValidTrialRows 是剔除任一端为 −1 后保留的原始行号。get_trial_times(sid) 提供 TrialTimesSec，若行数不符抛 VizSeek:Timing。保留原帧和库返回的秒，没有另行计算。没有把 trial 行号、类别或第一个相交窗口强行写为逐行 TrialID。
4. var_info 或 timing 调用异常时保留已读的原始值和可取得的字段，Diagnostics.MetadataWarnings 保存文字。Info=[] 也可能表示旧变量缺来源。使用试次信息前必须核对这些警告和字段是否存在。实验室结果的路径、Info 和错误文本可能包含敏感信息，本包不自动导出。
5. 测试可传第三参 api，字段 type、path、read、info、timing、times 分别是上述函数对应的 MATLAB 句柄，Source 为 injected。仅用于隔离模拟。工具没有向实验室目录发布的接口。

## 2　VariableWorkspace

`w = vizseekwb.VariableWorkspace()` 为内存 handle。名称是大小写敏感、无首尾空格的文本，可与源 variable 不同。同一名称跨主体不会自动合并，多次载入同名变量应显式选择不同的工作区别名。

|调用|返回及限制|
|---|---|
|`e = w.registerOriginal(name,v)`|创建原始记录；原始与派生命名空间共享，禁止覆盖|
|`e = w.registerDerived(name,v,parents,operator,mode,parameters)`|登记已计算的快照，父变量必须存在。可用于导入内存结果。此方法记录来源，不执行算法或写引擎历史|
|`w.has(name)`、`e = w.get(name)`|存在性及值副本。e 含 Name、ID、Original、Variable、Provenance。找不到时 get 抛 VizSeek:Missing|
|`w.list()`|返回 Name、ID、Original、Type、Rows 表，不复制整列数据|
|`w.preview(name,n)`|默认前 5 行，返回上述身份、来源、类型、元数据、诊断与 Data 预览，不返回 Raw|
|`w.removeDerived(name)`|只能删无子项的派生结果。原始条目报 VizSeek:Original，仍被引用报 VizSeek:Dependent|
|`[p,inputs] = w.resolve(parents,operator,mode,parameters)`|供引擎解析引用，按给定顺序返回来源结构和快照 cell|

派生 Provenance 包含 Operator、Mode、Parameters、Parents、ParentIDs。ID 在单工作区内递增，删除并重用名称后 ID 不复用。没有自动生成行级 lineage。用户修改自己取得的表或结构体副本不会改变原始条目。为避免引用泄漏，元数据、参数与处理函数诊断仅允许原生数值、logical、char、string 以及这些值构成的 struct 或 cell。拒绝嵌套 handle 和函数句柄。暂不支持 categorical、datetime、duration 等作为用户输入值。

## 3　OperationEngine

`engine = vizseekwb.OperationEngine(w)` 持有同一工作区。`[e,r] = engine.execute(operator,mode,inputs,parameters,output,handler)` 接收单个输入名、string 向量或名称 cell 向量。参数和处理函数返回的诊断都必须为标量 struct。处理函数约定见 [14](14_core_operator_specification.md)。本轮没有随包分发实际算子，测试文件中的 copyFixture 仅验证传递、登记和错误行为。

引擎先校验输入和输出名，调用处理函数，验证快照与诊断，并在写入前复查父 ID。结果元数据可从 e.Variable.Metadata 取得。r 包含 SequenceNumber、StartedUTC、Request、Output、OutputID、Status、Diagnostics、ErrorID、Message。Diagnostics.Handler 是算法提供的信息，Diagnostics.Result 为快照诊断。engine.History 对外只读，按引擎实例保留。失败记录可包含部分请求，随后重抛错误，失败时从 History(end) 读取诊断。删除派生变量不删除已有历史。

**边界**　handler 应为可信、不修改工作区、无外部写入的 MATLAB 函数。引擎不沙箱化任意代码，也不能回滚回调自行产生的副作用。未实现多输出、并发、持久化、自动重放、算法版本锁定或大型数据分片。保留原矩阵和具名表有内存开销，真实规模未测。

## 4　合成验证

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root)
results = runtests(fullfile(root,'tests'));
disp(table(results))
assertSuccess(results)
```

从 VizSeek 根目录运行。测试不要求 multi-lib，不启动 vis_tool，也不读写实验室数据。使用 MATLAB R2024b Update 10 隔离启动。

|测试|验证内容|
|---|---|
|testFourFormats|四类矩阵、多通道、额外列、single、缺失元数据与原矩阵一致性|
|testSubjectsTrialsAndIsolation|两人、多试次、非零高精度时间、修改调用者输入和预览副本后原始值保持不变|
|testEmpty|裸空矩阵与已知宽度的空矩阵|
|testMissingInvalidAndOrder|缺值、无穷、逆向与零长度事件、行序不变|
|testInvalidInputs|非法类型、列宽、ID 数量、嵌套引用和路径输入|
|testInjectedLabContract|模拟实验室调用、无效 trial 行、保留未裁剪端点、试次数不一致|
|testWorkspace|注册、查询、列出、父依赖与删除保护|
|testEngine|正常登记、输出重名、缺输入、模式异常、错误参数和诊断、历史及名称复用|
|testUnavailableOptionalMetadata|可选元数据不可用时保留记录，源读取错误仍抛出|
|testSummaryTable|无时间列的普通汇总表、拒绝 UserData 中的可变引用|

实际实验室路径、参与者数据、真实 multi-lib 版本兼容、跨设备时间同步、原应用运行中并发性能均未验证。隔离测试只证明本包与合成接口的行为。

**最终结果**　在桌面 VizSeek 的 extensions/data_workbench 路径运行，MATLAB 24.2.0.3361896（R2024b Update 10）返回 10 Passed、0 Failed、0 Incomplete，测试耗时 2.2287 秒。assertSuccess 通过，进程退出码 0。checkcode 对三个类和测试文件未报告问题。隔离路径中 which get_variable 未找到实际库，实验室路径测试明确使用注入的合成函数。中途一次模拟异常的匿名函数产生 MATLAB:maxlhs，已改为显式返回签名并复测通过。
