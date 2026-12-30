# 45 · Data Workbench 独立窗口架构

## 入口与生命周期

在 MATLAB R2024b 中切换到 VizSeek 项目根目录后运行以下命令。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
f = launchDataWorkbench();
% 审查完成后，可点击窗口关闭按钮或执行 close(f)
```

[launchDataWorkbench.m](../extensions/data_workbench/launchDataWorkbench.m) 是无参数的程序式 MATLAB 入口，返回 Figure 句柄。每次启动独立创建 VariableWorkspace 和 OperationEngine，读取 vizseekwb.operatorRegistry()，仅注册合成快照。窗口不依赖 vis_tool，不读取其句柄或工作区，不修改全局启动脚本。关闭时仅销毁本窗口，启动失败也仅清理新创建的 Figure。目录加入 MATLAB 搜索路径由调用者控制。

## 组件层次

```mermaid
flowchart TD
    F[uifigure] --> R[uigridlayout]
    R --> H[标题与合成数据标记]
    R --> N[uitabgroup]
    N --> O[Operations]
    N --> P[Data Audit / EDA / Statistics / History 占位]
    O --> G[可滚动 uigridlayout]
    G --> L[Workspace / uieditfield + uitree]
    G --> C[Preview / uitabgroup + uitable]
    G --> S[Operator / uidropdown + uitextarea + uibutton]
    G --> B[History / uitable + status]
```

四块区域使用 uipanel。首行左右栏按宽度选择固定列宽，中央列使用剩余空间；底栏跨三列。resizeBody 回调在宽度低于 1220 像素时收窄侧栏，低于 960 时使用可滚动最小布局。高度低于 735 时保证操作区高度，右栏另可滚动。窗口默认参考屏幕尺寸，最大初始尺寸为 1440×900。窄屏滚动回退不等同于移动端布局。

## 交互与引擎边界

- demoData 只生成合成输入并调用公开的 registerOriginal 和 execute。时长、分窗、分组、汇总及登记表全部由现有引擎生成。分类树依据这组固定演示条目的登记顺序，未实现任意工作区导入。
- populate 和 chooseNode 负责名称检索、选择和翻页复位。搜索只过滤树，未命中时保留当前预览。树选择同步第一输入；右侧切换输入只改变拟议命令。
- showView 只刷新可见子页。第一页用 w.preview(name,50)，后续页从 w.get(name) 的值快照按当前行范围取片。表格每次最多接收 50 行。Metadata 和 Diagnostics 按顶层字段显示标量或尺寸。派生变量按本次演示唯一名称查对应 Handler 诊断。Provenance 打开时才读取直接父引用与 Workbench 摘要，未递归展开全部成员。
- changeOp 和 changeMode 从注册表读取 Name、Modes、InputCount 和 Parameters，按需要显示第二输入。参数区只展示顶层类型和必填或条件提示。没有重复实现参数校验、统计计算或时间转换。Command preview 用 params 作为占位符，不解析或执行文本，Execute 禁用。
- 底栏只保留启动操作的序号、算子、模式、输出和状态。引擎本身持有完整历史；UI 不另建一套完整历史或来源副本。工作区 preview 的 Metadata 仍可能很大，未来接入真实工作区前须评估按需索引、分页和历史保留。

## 设计审查边界

当前入口不接受真实数据、外部工作区或实验室路径。后续若接入交互执行，建议沿用 [39 的注册表](39_operator_registry_and_public_api.md) 和 [43 的错误处理](43_ui_readiness_report.md)，先区分真正必填和数据依赖条件，再明确提交到 engine.execute。不要直接调用 private 函数。尚未实施这些后续功能。
