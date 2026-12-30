# 75 · VizSeek 只读接入准备

**设计提议，尚未接入。** 本轮只检查源码、历史文档和合成测试。没有打开实验室数据、验证真实类别表或调用播放器。

## 两条读取路径

1. 参照文档 01–05 的 App Designer 行号。vis_tool.mlapp 的 initializeSubject（A190）建立主体与试次时间，updateSelectedVariables（A658）按变量名调用 get_variable_by_trial_cat(subid,var[,trialcol])。后者 1–17 行按试次竖拼，文件不存在可返回空，默认 trialcol=0。启用后使用 cevent_trials 第三列。当前显示矩阵不能自动证明试次身份。实验选择、主体列表及已选变量由主程序拥有。
2. extensions/data_workbench/+vizseekwb/DataAdapter.m 的 fromLab(sid,variable,api) 默认使用 get_data_type(variable)、get_variable_path(sid,variable)、get_variable(sid,variable)、var_info(sid,variable)、get_timing(sid,'include_missing') 与 get_trial_times(sid)。保留原始矩阵、路径和可用 Info。ValidTrialRows 排除含 −1 的 timing.trials 行，检查有效行数与试次秒区间数。有效行序、实验试次编码、逐行 TrialID 是不同概念。读取整变量不能假定与宿主拼接矩阵同序同长。

|边界|接入前的条件|
|---|---|
|身份与类别|显式传 Experiment、Subject、变量全名和数据版本。保留 cont、cstream、cevent、event 前缀及原始大小写。区分 UI 别名与实验室键。Info 缺失时不臆造 Code 的对象含义。|
|形状|cont 时间及数值列，cstream 时间和编码，event 起止，cevent 起止与编码。普通 table 显式声明单位。派生表、分组、注册表和匹配表只属 Workbench，不按前缀伪装成原始变量。|
|时间|使用实验秒与原精度，保留宿主试次筛选及原始行映射。不得重置零点、从行号推帧或按视频帧率推试次。相交试次、空变量、缺文件与未知覆盖分别记录。|
|生命周期|独立窗口拥有 VariableWorkspace、AnalysisSession、引擎和 History。关闭窗口仅释放本窗口对象。主体切换时保留旧窗口的固定上下文，另开会话，不从当前选中项动态改写旧来源。|

## 最小接口建议

建议 Sprint 8 首先在扩展侧提供 openWorkbench(context,readVariable) 返回独立窗口。context 仅含授权的实验、主体、试次范围、变量清单、版本和时间基准。readVariable(context,name) 按需返回 DataAdapter 值、原始行对照与状态。使用只读函数句柄，先用合成替身。调用者不传整个 app、播放器或实验室写句柄。当前 launchDataWorkbench 的 demo 构造逻辑需要新增一个明确的独立输入入口。若未来需从主窗口启动，另行审批单个显式入口。本阶段未添加。

先核对相同上下文下原矩阵与宿主各试次分块的身份、秒边界、行序、重复、缺失、类别版本。映射不唯一时禁止事件跳转，不跨主体试次执行需要已知范围的操作。缺失试次与未知字典清楚标注。按 [70 的引用契约](70_provenance_inspection_and_traceability.md) 预留只读事件引用，实际跳转、帧定位另行验收。

保持 vis_tool.mlapp 的布局、选择回调、原加载逻辑、Timeline、同步、VideoPlayerController、multi-lib 和实验室目录不变。授权真实样本对照、窗口切换关闭测试和真人验收完成前，不对外宣称实验兼容性。
