# 59 · 时间与关系编辑器架构

在项目根目录运行以下命令。temporal 入口仅登记测试用合成行，不会自动执行分析。默认 demo、units、large 和 empty 入口保留。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
f = launchDataWorkbench('temporal');
```

## 从控件到工作区

```mermaid
flowchart LR
 R[operatorRegistry] --> E[temporalEditor]
 W[VariableWorkspace] --> S[temporalSchema]
 S --> E
 E --> P[serialize]
 P --> V[Command Preview]
 P --> A[Schematic]
 P -->|Execute| H[AnalysisSession]
 H --> O[OperationEngine]
 O --> W
 W --> I[Analysis / temporalPage]
 H -->|Undo / Revise| E
```

[launchDataWorkbench](../extensions/data_workbench/launchDataWorkbench.m) 的 changeMode 按注册表的 InputCount 显示第二输入。Slice 第一输入为被截取变量，第二输入为锚点。Match 顺序是左、右。更换输入或模式、Reset 会初始化草稿。restore 根据历史 Parents 同时恢复两个输入，AnalysisSession.config 校验原 ID，避免同名对象被误用。

[temporalSchema](../extensions/data_workbench/+vizseekwb/temporalSchema.m) 只提供名称、类型、时间和身份提示，不枚举类别或保存整表。衍生 table 的时间字段约束根据 Workbench.SourceType 判断。界面上的 interval 或 point 是按标准列名给出的提示，单位有效性由引擎判断。用户需确认普通表时间列和秒声明。

[temporalEditor](../extensions/data_workbench/+vizseekwb/temporalEditor.m) 复用 read = editor(...) 接口。共享 choice、field、optional 和 matrix 控件修改参数草稿。枚举和初始示例来自注册表，未显式改变的可选字段可由引擎按现有默认值处理。表格按 + Row 复制末行，随后修改，− Last 删末行。勾选可选区后再填。取消勾选会清除该区。动态显示与 Order、Selection、Reuse、Reference 相关的参数。

serialize 检查字段、部分依赖和格式。Command Preview 显示序列化实参，不执行表达式。只在 Execute 时调用 session.execute。若引擎拒绝请求，保留草稿和原导航路径。成功后选择新结果。Redo 恢复既有结果，Revise 重新装载历史配置并建议新名。测试覆盖当前界面生成的参数，未提供外部历史导入。不能装入控件的历史配置显示 Unsupported history。未承诺任意外部 cell、非标准数值类型和空矩阵均可往返。

## 示意图

切换到 Schematic 查看 [schematic.m](../extensions/data_workbench/+vizseekwb/schematic.m) 的原生 uiaxes。仅使用示例坐标和当前参数，不读取输入数据或候选集。线段说明端点关系，公式优先。线段位置不按实际输入缩放，候选示例不表示实际排名。非时间类配置没有关系示意。改变参数不会建立历史步骤。

![起点覆盖示意](ui73c/covers.png)

## 文件变更理由

|路径，相对 extensions/data_workbench|变化与原因|
|---|---|
|launchDataWorkbench.m|修改。接入双输入、恢复、示意图、检查分页、合成入口和 Match 专属计数|
|verification/verifyWorkbenchShell.m|修改。末个 Sequence 模式现可执行，新增 Schematic 为坐标轴而非数据表|
|+vizseekwb/temporalEditor.m|新增。组织三个算子的原生控件与参数往返|
|+vizseekwb/temporalSchema.m|新增。提取轻量列描述和时间来源|
|+vizseekwb/schematic.m|新增。独立的关系示意图|
|+vizseekwb/temporalPage.m|新增。按页读取引擎已有诊断与角色索引|
|+vizseekwb/temporalDemo.m|新增。隔离历史合成夹具|
|tests/testTemporalInspection.m|新增。检查分页和来源角色|
|verification/verifyTemporal.m|新增。验证 14 模式与历史工作流|

未改动原分析算子、执行和会话实现。
