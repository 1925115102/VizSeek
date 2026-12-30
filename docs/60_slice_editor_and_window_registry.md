# 60 · Slice 和 Window Registry

时间统一使用引擎要求的秒。选取源和模式后编辑右侧表格。固定行为变量采用 TimeSec 或 OnsetSec、OffsetSec。普通表勾选 TimeFields，提供一个点字段或按起止顺序提供两个字段，附带 Units='s'。没有单位转换、插值、补点或隐含容差。

|模式|配置|
|---|---|
|absolute|Bounds 每行一对开始、结束，可指定 SubjectID 和 TrialID|
|trial|同上，关闭 Bounds 时要求输入已有 TrialTimesSec|
|event|第二输入为事件锚点，使用锚点区间，可传逐窗 TrialBounds|
|relative|第二输入为事件锚点。Reference 可选 onset、offset 或 interval。Offsets 分别加在两端，interval 使用两个端点。RelativeTime 对 interval 另需 Origin|

SubjectID、TrialID 使用单值或每窗一个值。SharedScope 仅在确知共用身份范围时确认。该选项不覆盖已有身份冲突。Coverage 每个请求一对，NaN 对代表未知，只作审计。TrialBounds 可限制有效范围。原始时间不因 RelativeTime 改写，裁剪后的已有派生时长不会自动更新。

## 端点约定

窗口 [L,H)，采样点 L ≤ t < H。事件 [a,b) 使用下表。精确来源为 [sliceRows.m](../extensions/data_workbench/+vizseekwb/private/sliceRows.m)。

|Policy|入选条件|输出|
|---|---|---|
|clip|a < H 且 b > L|交集|
|overlap|同上|原区间|
|contained|a ≥ L 且 b ≤ H|原区间|
|onsetWithin|L ≤ a < H|原区间|
|offsetWithin|L < b ≤ H|原区间|

## 检查结果

在直接 Slice 结果的 Analysis 选择 Windows。每页最多 50 个请求，横向滚动查看身份、AnchorRows、Requested 与 Effective 两端、持续时间、CoverageKnown、CoveredSeconds、状态及冲突。Window links 逐条展示输出行、窗口、原始行、裁剪标记和原时间。概要含裁剪次数与重复使用源行数。Match → registry 可将完整登记表物化为独立变量，供后续左连接。

![已知覆盖的窗口](ui73c/coverage.png)

invalid、missingSource、unknownCoverage、outsideCoverage、empty、selected 分别表示无效、源缺失、覆盖未知、窗外、无入选行和有入选行。Empty 仅表示有效且 Selected=0。不能仅凭 Empty 判定完整观察。补零需检查有效性、源可用、完整覆盖及未命中。参见 [窗口补全验证](64_sprint7_3c_validation.md)。
