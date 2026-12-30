# 51 · Workbench 编辑器架构

入口为 [launchDataWorkbench.m](../extensions/data_workbench/launchDataWorkbench.m)，使用 R2024b 原生控件。仅支持合成 demo、empty、large 会话。沿用文档 45–50 的独立窗口、分页、单一工作区及历史模型。

```mermaid
flowchart LR
  R[operatorRegistry] --> M[changeMode]
  W[VariableWorkspace] -->|零行 schema| M
  M --> E[parameterEditor]
  E -->|控件回调| D[局部参数草稿]
  D --> S[serialize]
  S --> P[command / editorPreview]
  S -->|Execute| A[AnalysisSession.execute]
  A --> O[OperationEngine.execute]
  O --> W
  A --> V[refresh / showView]
  A -->|Undo 或 Revise| M
```

## 控件与请求

- changeOp / changeMode 从 registry 获取 Modes、InputCount、Parameters、Example。Input1 绑定当前变量。其余五种算子只显示注册表定义。
- [parameterEditor](../extensions/data_workbench/+vizseekwb/parameterEditor.m) 的 read = parameterEditor(host,spec,schema,changed,prior) 接收零行表和可选历史参数。row、choice、field、matrix 生成原生控件，逻辑开关使用 uicheckbox。草稿仅保留配置、条件路径和编辑中的单元格。没有按整列枚举类别。
- read() 调用 serialize，检查字段集合、列、名称、类型和参数依赖。表格使用 str2double 转换数字。未通过时禁用 Execute。command 使用 [editorPreview](../extensions/data_workbench/+vizseekwb/editorPreview.m) 输出带输入、模式、目标和实参的描述性文本。预览不作为代码执行。
- executeNow 重新读取参数，调用 session.execute(operator,mode,input,p,output)。仅成功后刷新树、分页表和诊断。duration 成功后切换至 Filter。错误通过 describeError 提示，保留草稿和导航。UI 拒绝的配置不进历史，引擎拒绝的请求记为 Failed。
- Undo 回到执行前并加载参数，Redo 选择原结果，不重算。Revise 按历史 ID 验证父变量 ID，恢复输入和完整请求，建议新输出名。无法加载或序列化不一致时显示 Unsupported history 并停用执行。Reset、切换模式或输入会重新初始化草稿，未提交编辑没有单独撤销栈。

## 边界

控件适配本次 UI 产生的表示。外部构造的列向量、cell 列名、非 double 数字、缺省 Inclusive、非有限映射值等不保证能按原形往返。未提供外部历史导入。深层递归受 MATLAB 限制。只读取当前页数据用于表格，编辑器只使用列名和类型。分析计算、行身份、单位和注册仍由原引擎负责。
