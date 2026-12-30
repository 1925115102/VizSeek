# 37 · Data Workbench 核心引擎审查

**结论为 Ready with documented limitations（可在明确限制下开发独立 UI）。** 截至本次审查，没有阻止开发独立 MATLAB 窗口的已知阻断项。这个判断限于经过验证的分析路径，不代表科研协议、真实数据加载、生产规模性能或视频联动已获验证。

|审查问题|证据|决策|
|---|---|---|
|旧接口是否保留|先运行原 77 项，再运行含新增 9 项的 86 项，全部通过|保留 execute、工作区、DataAdapter、可信回调|
|算子能否组合|[38](38_operator_compatibility_matrix.md) 逐格执行 64 条路径，57 条得到预期值，7 条按预期拒绝|按模式、字段和来源限制入口|
|能否读取算子说明|[39](39_operator_registry_and_public_api.md) 8 个算子、34 个模式，全部示例实际执行|使用版本化注册表，最终校验仍在引擎|
|能否追溯关系|[40](40_provenance_integrity_review.md) 重复时间、重复角色、多窗口、两侧来源和统计贡献掩码|必须保留工作区依赖，不能仅导出结果表后宣称可回放|
|能否处理较大输入|[41](41_performance_benchmark.md) 48 个有界合成用例全部完成|先限制预览和历史展开，不能据此保证任意规模|
|历史任务覆盖|[42](42_historical_workflow_coverage.md) 逐项审查 A–K|保留实验协议、辅助函数与核心运算的边界|
|是否可以接入独立窗口|[43](43_ui_readiness_report.md) 核对公开接口、失败路径与重现条件|只建议独立接入，尚未创建窗口|

## 两项已复现并修复的缺陷

1. **跨主体误配。** 两侧各两个主体、同码同时间。Select 只保留 Code 后，非时间 Match 只检查可见 SubjectID，产生 4 对而非 2 对。现在 [matchRows.m](../extensions/data_workbench/+vizseekwb/private/matchRows.m) 从元数据和 Context 核对可恢复的标准身份，在候选生成时隔离主体。结果表不重新显示隐藏列。仍不强制普通连接的试次相等。原先依赖跨主体同码连接的结果会变化，应核实旧结果。
2. **时间单位矛盾。** 普通表端点名为 OnsetSec、OffsetSec，但 VariableUnits 明示 ms，原先 duration 将 100 到 400 的差直接返回 300。[transform.m](../extensions/data_workbench/+vizseekwb/private/transform.m) 现在对明确的非秒端点抛出 VizSeek:Time，不换算，不登记输出。未标单位仍按已有秒列契约，不能检出上游错误标注。

组合测试还触发过 Match → Match 的 MatchStatus 重名。既有保护正确，测试改为显式新前缀。没有放宽冲突检查。

## 范围与边界

审阅 [01–03](03_variables_and_time_sync.md) 的入口、读取和同步边界，[04–07](07_matlab_extension_design.md) 的独立适配与变量契约，[08–13](09_research_workflow_patterns.md) 的历史证据，[14–15](15_data_workbench_infrastructure.md) 及 16–36 的实现和验证说明，并对照扩展源码与旧测试。早期设计中尚未实施的建议没有视为公开接口。旧文档按各 Sprint 的历史状态阅读，例如 34 中仅可见 SubjectID 的限制已由本次修复更新。核验清单和剩余风险见 [44](44_sprint6_5_validation.md)。
