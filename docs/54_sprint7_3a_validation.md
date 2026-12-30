# 54 · Sprint 7.3A 验证

MATLAB 24.2.0.3361896 R2024b Update 10，Windows，隔离启动。只使用合成数据。修改前已备份扩展并核对每个文件。原有测试文件、引擎、工作区、AnalysisSession、注册表和 private 实现未修改。主程序和播放器 SHA-256 前后一致，未操作 multi-lib。

## 结果

- [修改前](ui73a/baseline.csv) 与 [修改后](ui73a/tests.csv) 均为 93/93。最终 checkcode 无报告。
- [窗口验证](ui73a/shell.log) 通过 8 个操作和 34 个模式的导航、11 个示例、搜索、分页、独立关闭和尺寸切换。旧 UI 验证脚本已更新紧凑高度、重建后的控件引用及重复名称预检断言。重复名在 UI 拦截，历史不会新增 Failed 行。
- [运行日志](ui73a/validation.log) 包含旧版可逆流程、空工作区、百万行分页、17 模式比对和额外工作流。测试由 [verifyEditors.m](../extensions/data_workbench/verification/verifyEditors.m) 操作真实窗口控件与回调。每个模式使用独立引擎和同一 ChildEye 表构造期望数据，isequaln 对比完整示例表。逐模式验证撤销、重做、修订预览和再次执行。此处不将 UI 场景计入 93 项单测。

|算子|模式|代表控件或输入|引擎对照|Undo / Redo / Revise|
|---|---|---|---|---|
|Select|include|按顺序保留列|通过|通过|
|Select|exclude|排除列表|通过|通过|
|Select|reorder|交换前两列|通过|通过|
|Filter|where|NOT ismissing 与复合条件|通过|通过|
|Mutate|add|Code + 2|通过|通过|
|Mutate|subtract|Code − 2|通过|通过|
|Mutate|multiply|Code × 2|通过|通过|
|Mutate|divide|Code / 2|通过|通过|
|Mutate|ratio|Code / OffsetSec|通过|通过|
|Mutate|duration|秒端点|通过|通过|
|Mutate|abs|Code 绝对值|通过|通过|
|Mutate|log|Code 自然对数|通过|通过|
|Mutate|sqrt|Code 平方根|通过|通过|
|Mutate|constant|数值与文本|通过|通过|
|Mutate|ifelse|Code ≥ 1 分支|通过|通过|
|Mutate|map|数字键映射到文本|通过|通过|
|Mutate|bin|边界 0、1、3|通过|通过|

## 分支与失败

ChildEye 18 行经 Select 保留两个端点和 Code，执行 duration。Filter 设置 Duration ≥ 0.5 AND (Code in [1,2] OR NOT (Code eq 3))，新增文本列 accepted。撤销后从历史修订 Filter，将阈值降至 0.3。旧结果 6 行，新结果 9 行。验证嵌套预览恢复、父输入 Timed、旧结果与标签分支可访问、原表未变。重复输出名、重复 bin 边界会禁用执行。隐藏 TrialID 后尝试同名新增列，验证引擎失败记录、草稿和 Redo。毫秒单位拒绝在 AnalysisSession 层用合成表测试。

初次复核发现 0.3 的长精度显示导致原 Provenance 断言失败。现仅在数值往返相同时使用短表示，复测通过。紧凑窗口调整后预览和执行按钮均可见。

![修订后分支](ui73a/branches.png)

![1050 × 760 紧凑窗口](ui73a/compact.png)

## 复核方法

在项目目录运行以下 MATLAB 代码。截图使用 exportapp，标准尺寸 1440 × 900。未使用物理键鼠自动化，未覆盖跨屏 DPI、外部历史格式、所有嵌套组合或真实参与者数据。模式覆盖不等同于穷尽所有参数。另见 [架构边界](51_operator_editor_architecture.md)、[Select / Filter](52_select_and_filter_editors.md)、[Mutate](53_mutate_editor.md)。

```matlab
base = fullfile(pwd,'extensions','data_workbench');
addpath(base,fullfile(base,'verification'));
assertSuccess(runtests(fullfile(base,'tests')));
folder = tempname;
mkdir(folder);
verifyWorkbenchShell(fullfile(folder,'shell'));
verifyReversibleWorkspace(fullfile(folder,'session'));
verifyEditors(folder);
```
