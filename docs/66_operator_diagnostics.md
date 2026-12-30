# 66 · 八算子诊断覆盖

History → Metrics 展示 Handler 已有字段与解释提示。大向量仅显示类型和大小。Records 按 50 行分页；没有逐行依据时显示不可用。可通过 Inspect input / output 查看独立数据预览。Operations 下既有 Analysis、Diagnostics、Provenance 仍可用。

|算子|汇总和定义|可检查记录与限制|
|---|---|---|
|Select|输入输出行数、Columns 顺序、与可用父表对照得到的移除列、Context 保护字段|通过输入输出预览核对。没有逐行拒绝事件|
|Filter|Condition 的 TrueRows、FalseRows、UnknownRows、RejectedRows|Rejected.RowIDs 和可用的原始行。多来源集合仅显示前 12 项及总量。没有逐行条件失败原因，未知也会被排除|
|Slice|请求、有效、无效、空窗、裁剪和源行复用|Windows 查看覆盖与有效边界，Window links 查看裁剪前坐标和原行。空窗与完整观察须分别判断|
|Match|左右输入、候选与合格数量、选中数量、重复键、基数、扩张与 Limit|Anchors 查看未匹配及拒绝数，Match links 显示双侧来源，Reused right rows 给右输入位置。registry 通过输出预览检查。不会展开全部候选|
|Group|键、缺失策略、组数、大小、排除数|Groups 与 Assignments 显示实际键及结果位置，ID 0 为排除。ungroup 不保留当前组|
|Mutate|Transform 的新增列、缺失行数、零分母、无效域、区间和映射等适用指标|New column 显示输出值。无逐行无效原因索引。duration 的单位冲突由失败记录解释|
|Aggregate|Statistics 的方法与组维度|选择统计列，Group=0 查各组 Valid、Missing、Contributors、Undefined、适用分母和权重；正行号查看父行掩码与来源。二次汇总的掩码属于直接父行|
|Sequence|分区数、并列、缺失排序、边界位置、负间隔与零间隔|Sequence links 显示位置、当前和关联来源。没有独立的并列冲突记录清单|

![统计贡献与成员](ui74/contributors.png)

[diagnosticPage](../extensions/data_workbench/+vizseekwb/diagnosticPage.m) 的调用形式为 `[t,notes,n] = vizseekwb.diagnosticPage(s,id,key,page,group)`。key 取 operationDetail 返回的 Views。复用 analysisPage 和 temporalPage。结果已删除时依赖结果的记录页禁用。Filter 的拒绝引用保存在历史中，只有原始 ID 仍匹配时才附带源表行。原始记录不一定等于派生输入在筛选前的值。此功能不重跑条件、时间匹配或统计。

缺失不等于零。重叠时长求和可能重复计时。分组不代表独立。未匹配事件应结合覆盖和来源缺失情况解释。
