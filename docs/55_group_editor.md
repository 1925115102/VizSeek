# 55 · Group 编辑与检查

在项目根目录执行 `addpath(fullfile(pwd,'extensions','data_workbench'))`，再运行 `launchDataWorkbench`。选中输入，切到 Group → by。左边是可选列，右边是有序键。Add key 追加，Drop key 移除。按需要逐个添加 SubjectID、TrialID、Code。单键和多键使用同一参数格式。只允许可见、每行单值的实数、logical、string 或 categorical 列。受保护的 Context 字段不能作为隐藏键选择。

|模式|请求|结果|
|---|---|---|
|by|Keys 为非空、互异的 string 行向量，Missing 为 include、exclude 或 error|建立或替换 Workbench.Group，保留记录|
|ungroup|空 struct()|移除 Group，原表不变|

默认键取注册表示例 Code，缺列时选首个兼容列。默认 Missing 取注册表示例 include。include 把缺失键当独立取值，exclude 将缺任意键的行标为 ID 0，后续按组汇总排除这些行，error 遇缺失即失败。零值和空文本不自动视为缺失。

```matlab
p = struct('Keys',["SubjectID","TrialID","Code"],'Missing','error');
session.execute('Group','by','Valid',p,'Grouped');
session.execute('Group','ungroup','Grouped',struct(),'Plain');
```

## 检查当前结果

在 Analysis 页查看总行数、缺失行、各键缺失计数、排除行、组数与最小最大组。每页最多 50 组，First / Prev / Next / Last 翻页。GroupID 按首次出现顺序，Records 来自 Sizes，键值只读取 First 指向的当页行。没有组时不显示极值。右栏是下次操作草稿，当前状态以标题和 Analysis 为准。要恢复创建当前结果的配置，点击 Revise。

![12 行分为 3 组](ui73b/group.png)

## 状态依据

[partitionRows](../extensions/data_workbench/+vizseekwb/private/partitionRows.m) 负责分组，[runOperator](../extensions/data_workbench/+vizseekwb/private/runOperator.m) 维护元数据。Select 若丢弃任一键会清除分组，即使该键是受保护的 SubjectID。保留全部键则分组延续。Filter 重新划分保留行，Mutate 保留分组，Aggregate 输出没有活动分组。ungroup 后原分组结果仍在工作区。界面每次选择都读取当前元数据，不用上一次的下拉值判断状态。

历史通过 AnalysisSession 的父 ID 恢复。支持当前编辑器写入的 string 行向量和旧演示单键 char。未适配的历史形状会标记 Unsupported history 或禁止执行。没有外部历史导入。
