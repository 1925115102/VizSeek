# 67 · 失败解释与恢复

一次执行失败后，Operations 保留错误说明和当前草稿。点击 Inspect step 或在 History 中将 Execution 过滤为 failed。查看 Overview 的操作、输入、请求目标、错误类别、原始消息和 [describeError](../extensions/data_workbench/+vizseekwb/describeError.m) 建议。展开 Show technical error details 可读原始 ErrorID 与 Message。Parameters 保留当时已捕获的请求。

![候选上限导致的失败和保留的 Redo](ui74/failure.png)

## 示例

在 temporal 合成会话中选择 X 和 Y，Match / key 按 Code 连接。将 Limit 设为 1 后请求超过候选上限，显示 VizSeek:Limit。应检查输入范围、键与预期扩张。验证中明确改为 50 后再次执行成功，两个记录同时保留。未发生自动重试、自动改键或自动调大资源上限。

## 边界

- 引擎只保存实际捕获的字段。错误消息没有精确定位字段时，界面不会猜测出错行或参数。未知错误保留技术消息。历史未保存完整堆栈。
- 编辑器未完整或输出名冲突等在进入引擎之前被拦截，通常没有新的执行记录。失败历史与未提交草稿不同。
- 失败不改变成功路径、编辑配置、已有结果和 Redo。失败步骤不能通过 Revise 伪装成成功步骤。可返回原草稿纠正后再显式执行。切换操作或输入会按原交互逻辑重置未提交编辑。
- 新建成功分支会结束原 Redo 路径，之前生成的结果仍可通过历史检查。
