# 27 · Sprint 4 验证与历史工作流重建

在 Windows、MATLAB R2024b Update 10 隔离启动目录执行。44 项通过，0 失败，0 未完成。16 个扩展及测试 .m 文件的 checkcode 无报告。无新增工具箱。只用合成数据及已有模拟接口。

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root)
r = runtests(fullfile(root,'tests'));
disp(table(r))
assertSuccess(r)
```

|套件|通过|范围|
|---|---:|---|
|testInfrastructure|10|快照、工作区、旧回调、模拟接口|
|testOperators|10|Select、Filter、Mutate、失败处理|
|testGroups|11|Group、Aggregate、二次汇总|
|[testSlice](../extensions/data_workbench/tests/testSlice.m)|13|四模式、五策略、四类行为变量、普通表、试次与身份、覆盖、空值、失败原子性及下游追溯|

## 命名后目标注意

[文档 12 第 2 节](12_workflow_reconstruction_examples.md) 使用命名起点后 3 秒观察目标。testNaming 采用新造的时间和身份，使两个窗口重叠、一个窗口无命中。所有注视已限定为目标 7，所有命名也是目标 7，因此没有执行类别匹配。明确假定各窗 3 秒完整可观察，注视在同一主体内互斥。数据不代表历史实验结果。

```matlab
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
m = struct('SubjectID',[1;1;2],'TrialID',[11;11;22]);
raw = [0 1.5 7;2.5 4.5 7;6 7 7];
w.registerOriginal('src',vizseekwb.DataAdapter('cevent',raw,m));
w.registerOriginal('names',vizseekwb.DataAdapter('cevent',[1 1.1 7;3 3.1 7;1 1.1 7],m));
g.execute('Select','include','src',struct('Columns',["OnsetSec","OffsetSec","Code"]),'eyes');
p = struct('Policy','clip','Reference','onset','Offsets',[0 3], ...
    'RelativeTime',true,'Coverage',repmat([0 8],3,1));
[e,r] = g.execute('Slice','relative',["eyes","names"],p,'s');
g.execute('Mutate','duration','s',struct('Name','D'),'dur');
g.execute('Group','by','dur',struct('Keys','WindowID','Missing','error'),'windows');
a = struct('Method','sum','Name','Total','Column','D');
b = struct('Method','countRows','Name','N');
z = g.execute('Aggregate','summary','windows',struct('Expressions',{{a,b}}),'summary');
T = z.Variable.Data;
denominator = [3;3;3];
T.Proportion = T.Total ./ denominator(T.WindowID);
R = z.Variable.Metadata.Workbench.Slice.Registry;
```

|WindowID|Subject / Trial|窗口|原始注视行|登记命中数|合计秒|比例|
|---|---|---|---|---:|---:|---:|
|1|1 / 11|[1,4)|1、2|2|0.5 + 1.5 = 2|2/3|
|2|1 / 11|[3,6)|2|1|1.5|1/2|
|3|2 / 22|[1,4)|无|0|无汇总行|无汇总行|

断言核对三条锚点、三个窗口、三次裁剪、一次源行复用、两条汇总结果、分母与原始快照。相同时间的另一主体不会串入。T 的比例为本地派生列，未回写已登记条目。空窗在 R 中显示 empty，当前 Group 只汇总有成员的分组。未为第三窗伪造事件或零值统计行，也未实现 Match。

## 变更与验证范围

修改前完整备份扩展。与备份逐文件比较，只有以下三个原文件有变化。

- OperationEngine.m 增加 Slice 单源和双输入分派，继续通过原工作区解析、校验并登记两个父引用。
- private/runOperator.m 增加可选锚点传递、筛选时的命中引用更新及分组重建。
- private/summarizeRows.m 在多对一汇总中保留窗口快照和对应的命中索引。

新增 private/sliceRows.m 与 tests/testSlice.m。DataAdapter、VariableWorkspace 和旧测试未改。未修改 multi-lib、UI、实验室读取或同步逻辑。未使用真实数据，未启动原应用或验证播放表现。

|文件|修改前后相同的 SHA-256|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

其他限制见 [24](24_slice_operator.md)、[25](25_temporal_boundary_policies.md)、[26](26_slice_provenance_and_windows.md)。
