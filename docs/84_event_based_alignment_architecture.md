# 84 · Event-based Alignment 的执行架构

## 决策与边界

Sprint 7.7A 在独立 Data Workbench 增加一条研究流程。`operatorRegistry()` 保持 8 个算子、34 个模式。`Workflow / eventAlignment` 是 OperationEngine 内的一条受限分派，入口为 `AnalysisSession.execute`。仅处理已经注册的原始 EVENT、CEVENT、CSTREAM、CONT 快照，基准限前两种。本轮不接实验室实时读取，不写 CSV，不接 VizSeek 播放或同步。

```mermaid
flowchart TD
    U[alignmentUI 草稿] -->|Align Variables| S[AnalysisSession.execute]
    S --> E[OperationEngine.execute]
    E --> Q[VariableWorkspace.resolve 名称和 ID]
    Q --> F[private/alignEvents 可选 Filter.where]
    F --> R[Slice 空探针生成共享窗口]
    R --> D[逐变量 Slice 使用相同 ID 和基准]
    D --> V{身份与窗口一致}
    V -->|否| H[失败历史]
    V -->|是| B[DataAdapter 表和成员索引]
    B --> A[一次 registerDerived]
    A --> P[Session 路径与历史]
    P --> I[alignedPage 和 alignmentPlot]
    I -->|按 ID 取原始行| Q2[原始快照]
```

## 可复现的最小调用

在项目根目录运行，所有输入由 `+vizseekwb/alignmentDemo.m` 构造。

```matlab
addpath('extensions/data_workbench')
w = vizseekwb.VariableWorkspace;
vizseekwb.alignmentDemo(w);
s = vizseekwb.AnalysisSession(w);
s.select('ParentNaming');
inputs = ["ParentNaming","ChildGaze","ParentGaze","ChildInhand", ...
          "GazeSamples","ObjectSize","Unavailable"];
p = struct('Window','onset','Origin','onset','Offsets',[-2 3], ...
           'Categories',[1 2 3],'Policy','clip');
[e,r] = s.execute('Workflow','eventAlignment',inputs,p,'Aligned');
W = e.Variable.Data;
[T,C,total] = vizseekwb.alignedPage(w,'Aligned','ChildGaze',1,1);
s.undo();
s.redo();
cfg = s.revise(r.SequenceNumber);
p = cfg.Parameters;
p.Window = 'interval';
p.Origin = 'offset';
branch = s.execute(cfg.Operator,cfg.Mode,cfg.Parents,p,cfg.Suggestion);
```

## 复用与新增部分

|文件或机制|实际职责|
|---|---|
|`DataAdapter.m`、`VariableWorkspace.m`|沿用值快照和稳定 ID。结果表存窗口，元数据只存允许的值类型，原始值按索引读取。|
|`AnalysisSession.m`、`OperationEngine.m`|输入解析、名称冲突检查、成功前再次验证父 ID、单次提交、失败报告。仅 Engine 增加工作流入口。|
|`private/alignEvents.m`|验证角色与显式参数，CEVENT 通过 `Filter.where / in` 选行。`Categories=[]` 表示不筛选。将原始行号映射到所选窗口。|
|`private/runOperator.m`、`private/sliceRows.m`|内部传入请求。对空事件探针执行 Slice 构造窗口，再把同一组 CanonicalIDs 传给各源，核对基准、原始行、键、边界和有效性。各次 Slice 会重新核算边界，便于复用全部既有检查。仅工作流零行源跳过针对缺失行键的跨 Trial 重叠歧义检查。常规 Slice 仍执行此检查。|
|`alignedPage.m`、`alignmentPlot.m`|按变量和窗口取最多 50 行，显示原始值、有效时间和相对时间。图层不触发计算。|
|`tracePage.m`、`inspectionUI.m`|支持从窗口回到原始事件和按 Workflow 筛选历史。观测端的 SourceID、SourceRow、Uses 见独立数据页。|

Match 的区间匹配适合关系配对，registry 模式面向单个 Slice。两者均不能直接表达多源不同采样率、同一空窗下不同可用性。Mutate 可为普通表添加时长等列，本流程只在成员层执行有效时间减零点这一项运算，避免多次提交和单一宽表。无需按时间戳连接、笛卡尔展开或创建虚拟公共采样轴。

## 事务与可逆性

内部 Filter 与各次 Slice 都是局部调用，不产生可见的中间变量。`e.Provenance` 中父源顺序和 ID、参数，`r.Diagnostics.Handler` 中的 Filtered、Invalid、分源 Sources 和阶段耗时，以及结果成员索引共同记录过程。失败尝试进入 Engine 历史，不追加 Session 步骤。Undo 回到先前选择并保留结果，Redo 恢复已有 ID，Revise 载入旧参数并建议新名字。再次执行会分支，旧输出仍可检视。历史本身不保存输入全量副本。删除派生结果后，历史不能替代已删除的成员索引。

## 下游范围

`Aligned` 在 Operations 代表一行一窗口。Select、Filter、Group、Aggregate 和适用于普通列的 Mutate 操作面向窗口层。下游 `runOperator` 移除直接父级的 Alignment 载荷，沿 Workbench 行映射追溯。已验证 Group 保留行和来源。禁止把窗口行数解释为观测数。带 WindowID 的结果不能直接再次 Slice，Match.registry 需要 Slice 元数据，Sequence 也不会自动展开成员。`alignedPage` 返回的普通表可供 MATLAB 检查，尚未提供带完整成员级谱系的下游注册。详细字段见 [85](85_shared_window_and_aligned_data_schema.md)。
