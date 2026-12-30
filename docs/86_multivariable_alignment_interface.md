# 86 · 研究人员操作指南

在项目根目录运行以下命令。默认 `launchDataWorkbench()` 也有 Event-based Alignment 页签。专用演示额外包含相同时间的不同事件、多个 Trial、不可用源和无效基准。只有合成数据。未注册原始事件的会话显示提示。

```matlab
addpath('extensions/data_workbench')
f = launchDataWorkbench('alignment');
```

## 先看草稿

选 ParentNaming，输入 `[1,2,3]` 或留空。EVENT 无类别筛选。用 Ctrl 或 Shift 在带类型的列表中多选。选择 Relative to onset，Start 为 −2，End 为 3，Zero at base onset，区间策略 clip。Draft 解释选择。Window schematic 使用固定 2 秒假想事件，不读取源记录，不运行算子。选择 Full event + offsets 时请单独确认零点。Original event interval 会禁用并忽略偏移框。

![合成示意和配置](ui77a/align/draft.png)

## 执行和逐窗核查

点击 **Align Variables** 生成一个带名字的结果。左下显示已保存结果名、当前窗口、页码、零点和策略。切换 Saved result 只查看已有分支，Draft 可以与该分支不同。要载入分支配置请按 Revise。

1. Window registry 每页 50 窗。单击行或直接输入 WindowID，页随编号切换，横滚核对全部边界和 BaseRow。底部表始终按当前窗口列出各变量。Rows、Coverage、Available 和 Conflict 需要一起读。第 7 窗无效，不生成记录。
2. Aligned data 在 Observations 切换变量，Data page 每页 50 条。第 1 窗的 ChildGaze 第 3 条原本到 5 秒，裁到 4 秒。ObjectSize 有 40 个时间点，其中 5 个值缺失。Uses 大于 1 表示本结果中被多个窗口引用。
3. Timeline 在相同相对秒轴显示各变量的前 50 行，零点为虚线，有效边界为点线。CONT 只显示第一值列，按该页幅度缩放且不连线。区间条、类别点都不代表连续覆盖。颜色由源 ID 与类别生成，跨源无共同色义。缺失的采样值不绘点，缺码 CEVENT 显灰。相邻同色区间可能连成一条，重叠条可能遮挡，以观测表为准。

![共享窗口和覆盖](ui77a/align/registry.png)
![区间记录](ui77a/align/interval.png)
![原生采样点和缺值](ui77a/align/samples.png)
![对齐时间轴](ui77a/align/timeline.png)

## 返回、分支与证据

顶栏 Undo 恢复工作区先前选择，已有输出仍可在 Saved result 查看。Redo 恢复同一结果。Revise 后修改窗口和输出名，明确再次执行以创建分支。重复输出名会失败，保留旧结果及可用的 Redo。History 可按 Workflow 筛选，查看输入 ID、参数、耗时、诊断和失败信息。History 的输入 available 表示工作区快照存在，即使该快照声明 SourceMissing。实际观测可用性以底部覆盖表为准。Operations 的 Provenance 可按窗口查基准行，依赖观测按 SourceID 和 SourceRow 核对。

![一次成功、一次重名失败及新分支](ui77a/align/history.png)

以上为 MATLAB R2024b `verifyAlignment.m` 真实窗口导出。自动回调未覆盖研究者实际用鼠标进行多选、不同缩放比例、长变量名和视力辅助环境。下一轮人工验收建议隐藏一条流，尝试错选 Trial、重复时间戳及改零点，再请第二位研究者独立核查两条来源链。
