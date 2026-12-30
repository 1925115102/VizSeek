# 85 · 共享窗口、成员和覆盖

## 输入契约

`private/alignEvents.m` 的第一父源为 EVENT 或 CEVENT，其余至少一个且彼此不重复。使用 DataAdapter 秒坐标。非空输入必须同时有 SubjectID、TrialID。允许数值键或字符串键，同一维度必须同类。不推断行号即 Trial。拒绝未消歧的 TrialTimesSec、缺失或空白键、同一受试者同一试次的矛盾基准边界。不存在的变量名引发执行失败。已知不可用的源用带类型的空快照声明，例如 `vizseekwb.DataAdapter('cont',[],struct('SourceMissing',true))`。普通空矩阵表示源可用但无记录。

|参数|含义|
|---|---|
|Window|`original` 用原区间，Offsets 必须为 [0 0]。`onset` 或 `offset` 将同一个端点与两个偏移相加。`interval` 将左偏移加到 onset，右偏移加到 offset。|
|Origin|`onset` 或 `offset`，独立选择原始基准零点。|
|Offsets|两个有限实数秒，允许负数。反向或零时长请求保留为无效窗口。|
|Policy|`clip / overlap / contained / onsetWithin / offsetWithin`，见 [87](87_alignment_scientific_integrity.md)。|
|Categories|CEVENT 数值列表或空。基准 EVENT 要求空。|

**可选元数据**。基准源 `AlignmentTrialBounds` 和依赖源 `AlignmentCoverage` 都接受 1×2 或原始基准行数 N×2 的秒区间。单行声明对所有作用域生效，多行按原始 BaseRow 取值，筛选后再映射。缺少 Trial 限制时仍强制两个键相同，不能声称已在真实 Trial 端点裁剪。Coverage 用 [NaN NaN] 表示未知。不可用源不得声明已知覆盖。当前 N×2 覆盖由调用者保证针对该基准及顺序，尚未绑定基准 ID。切换基准时不得直接沿用未经核验的逐行覆盖。一个连续区间不能编码内部掉帧或多段设备停机。

## 结果主体

`W = e.Variable.Data` 为共享注册表。唯一键是结果 ID 加 WindowID。WindowID 在一次结果内从 1 连续编号，同一时刻的不同 BaseRow 永不合并。分支间用 BaseID 和 BaseRow 对照，不能直接连接局部编号。

|列|解释|
|---|---|
|WindowID, SubjectID, TrialID|局部窗口和身份域|
|BaseName, BaseID, BaseRow, BaseCategoryID|名称、工作区快照 ID、原始表 1-based 行、CEVENT 原始类别。EVENT 无类别列。|
|OnsetSec, OffsetSec, Origin, ReferenceSec|原始端点和相对时间零点|
|RequestedStart, RequestedEnd, EffectiveStart, EffectiveEnd|请求与实际边界，秒。无效窗实际边界为 NaN。|
|Valid, TrialStart, TrialEnd, TrialClipped, Overlapping|有效性、声明的 Trial 边界、裁剪标记、同域正长度重叠。先看 Valid 再解释裁剪。|

## 成员、源记录与分页

`A = e.Variable.Metadata.Alignment`。每个 `A(j)` 对应第 j+1 个父源。Name、SourceID、Type 指向原快照。第 i 窗使用 `First(i) + (0:Count(i)-1)` 索引 WindowID、SourceRow、Uses、Clipped、Relative 和区间的 Effective。Uses 是该源行在本结果此变量中的总成员次数。原始时间和原始值保留在父源，不为每个窗口复制全部输入。

`[T,C,total] = vizseekwb.alignedPage(w,result,source,id,page)` 需要 1-based 页码。第 1 页允许零行。total 为命中数，T 每页最多 50 行，原源顺序保持不变。C 为一行变量覆盖。对同名替换进行 ID 检查。

- 所有实际记录含 WindowID、SourceID、SourceRow、Uses、SubjectID、TrialID。SourceRow 是数据行号，不是视频帧。
- EVENT 和 CEVENT 有 OriginalOnsetSec、OriginalOffsetSec、EffectiveOnsetSec、EffectiveOffsetSec、RelativeOnsetSec、RelativeOffsetSec、Clipped。CEVENT 的 Code 显示为 CategoryID。
- CONT 与 CSTREAM 有 TimestampSec、RelativeTimestampSec，保留 Value 或 Value1…ValueN、CategoryID 和原有附加列。不存在的类别列不会填零。

## 覆盖须分轴读取

C 含 WindowID、Variable、Type、Available、Rows、Status、Coverage、StartSec、EndSec、CoveredSec、Conflict。Status 继承 Slice。Coverage 对应内部 Extent，分为 full、partial、outside、unknown、unavailable、invalid。CoveredSec 为已知覆盖与有效窗口的交长，未知或无效为 NaN。Conflict 标识覆盖与有效记录不一致，非裁剪策略下也可能由保留窗外部分触发，应回看原始行。覆盖用于诊断，不额外过滤观测。

例如命中 3 条且 unknown 表示有记录但不能证明全窗可见。Available=true 且 Rows=0 只表示没有符合条件的记录。未声明逐域可用性时 Available 仅描述源快照，不代表每个受试者都被记录。无效窗和不可用源均不生成占位观测。
