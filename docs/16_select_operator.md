# 16 · Select 列选择

从项目根目录运行以下 MATLAB 示例。三种内置算子均调用 [OperationEngine.execute](../extensions/data_workbench/+vizseekwb/OperationEngine.m)，输入一个已登记的名称，输出新的工作区条目 e 和报告 r。名称和模式区分大小写。无需传入 handler。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
w = vizseekwb.VariableWorkspace;
g = vizseekwb.OperationEngine(w);
raw = [0 .25 1;0 .5 2;0 1 2;1 1.25 3];
m = struct('SubjectID',[1;1;2;2],'TrialID',[1;2;1;2]);
w.registerOriginal('src',vizseekwb.DataAdapter('cevent',raw,m));
p = struct('Columns',["Code","OnsetSec","OffsetSec"]);
[e,r] = g.execute('Select','include','src',p,'events');
e.Variable.Data
% Code  OnsetSec  OffsetSec
% 1     0         0.25
% 2     0         0.50
% 2     0         1.00
% 3     1         1.25
g.execute('Select','exclude','events',struct('Columns','Code'),'times');
g.execute('Select','reorder','times',struct('Columns',["OffsetSec","OnsetSec"]),'rev');
```

[runOperator](../extensions/data_workbench/+vizseekwb/private/runOperator.m) 只接受 Columns 字段，支持 char 名称、string 向量或名称 cell 向量。include 按指定顺序投影，exclude 保持剩余列原序，reorder 要求完整排列。空列表、未知列、重复列、缺列重排均失败。用 cell 列表构造标量 struct 时须再包一层 cell。缺失值、原行序和时间数值保持原样。r.Diagnostics.Handler 包含 InputRows、OutputRows 和 Columns。

## 列与来源

输出为 table 类型 DataAdapter。原始矩阵仍在 w.get('src').Variable.Raw。源变量单位和路径等元数据沿用原值。e.Variable.Metadata.Workbench 保留 SourceID、SourceName、SourceType、RowIDs 和 Context。示例的 RowIDs 为 [1;2;3;4]，Context.SubjectID 为 [1;1;2;2]。Context 保存原表中已有的 SubjectID、TrialID、TimeSec、OnsetSec、OffsetSec。显式移除的列不会自动参与计算，例如 duration 需要两列边界仍在可见表中。

支持原始条目和保留该映射的派生条目。手工登记且无映射的派生表无法可靠还原行号，触发 VizSeek:Lineage。单工作区的映射规则及验证结果见 [19](19_sprint2_validation.md)。
