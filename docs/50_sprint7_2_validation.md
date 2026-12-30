# 50 · Sprint 7.2 验收

Windows，MATLAB 24.2.0.3361896 (R2024b) Update 10，隔离启动。原 86 项全部通过，新增 7 项全部通过，共 93 项。扩展内 35 个 MATLAB 文件逐一断言 checkcode 结果为空。另运行两个独立窗口验证脚本，不重复计入单元测试。见 [测试明细](ui72/tests.csv) 和 [运行日志](ui72/validation.log)。

|测试|实测范围|
|---|---|
|testBranch|撤销后更改阈值，三分支保留、父 ID、参数、原始行引用与原始矩阵完整性|
|testNavigation|连续两次撤销和重做，结果 ID 与历史长度不变|
|testFailedExecution|输出重名，失败历史存在，活动变量和重做路径不变|
|testRemoval|原始保护、子依赖阻止、引用确认、删除后重做禁用、父输入失效|
|testExternalReuse|删除后同名重新注册，旧 ID 不可复用|
|testEmptyAndTypes|空工作区、零行事件、派生、空汇总、窗口登记分类|
|testLargePreview|百万行四种页大小，完整输入按 Value > 500000 筛出 500000 行，撤销回到第 1000 页，重做恢复结果第 42 页及每页 100 行|

[新增单元测试](../extensions/data_workbench/tests/testAnalysisSession.m) 使用小型独立夹具和百万行矩阵。[窗口验证](../extensions/data_workbench/verification/verifyReversibleWorkspace.m) 在实际窗口操作 18 行 ChildEye，验证 0.5 秒得 12 行、0.3 秒得 15 行。中途故意尝试重名输出，确认失败不清除 Redo。两个结果的条件均在 Provenance 检查。连续 Undo/Redo 后记录数保持 9 条，含 5 条初始化、3 条用户成功和 1 条失败。另验证历史修订、阻止删除仍有子结果的变量、空状态和百万行末页。原 [窗口检查](../extensions/data_workbench/verification/verifyWorkbenchShell.m) 覆盖五个主标签、四个预览页、11 个演示条目、8 个算子和 34 个模式，以及关闭隔离。

## 复核命令

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root,fullfile(root,'verification'))
dest = fullfile(tempdir,'VizSeek72');
verifyReversibleWorkspace(dest)
verifyWorkbenchShell(fullfile(dest,'legacy'))
r = runtests(fullfile(root,'tests'));
assertSuccess(r)
assert(numel(r)==93)
```

实际截图由 MATLAB exportapp 直接导出，见 [47](47_workspace_and_preview.md) 和 [49](49_undo_redo_and_branching.md)。脚本设置原生控件并触发对应回调，不是物理键鼠测试。成功删除和取消保护由会话测试覆盖；窗口测试验证了依赖阻断，没有自动点击删除确认对话框。百万行验证检查实际分页和计算行数，不是峰值内存测量。

## 修改范围

修改前已完整备份扩展并逐文件验证。新增 +vizseekwb/AnalysisSession.m 提供会话控制，tests/testAnalysisSession.m 和 verification/verifyReversibleWorkspace.m 提供回归及可见窗口验证。修改 launchDataWorkbench.m 接入会话、双向选择、预览和有限执行，修改 verification/verifyWorkbenchShell.m 适配新增 ChildEye 及刷新后重建的树节点。原 86 项测试、全部既有引擎、算子和 Registry 文件未修改。未增加工具箱或分析算子。

|文件|前后 SHA-256 一致|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

未启动原程序，未接入参与者数据、修改 multi-lib、播放或同步。未实现跨会话重放、完整编辑器、EDA 图表、推断统计或研究模板。停止在 Sprint 7.3 之前。
