# 68 · Data Audit

选择 Data Audit 下拉框中的变量只加载 schema、元数据和已有分组摘要。Run full audit 才扫描选定变量。Findings、Columns、Data preview 分别显示发现、逐列指标和原表切片，各自最多 50 行。切换变量重新进入轻量状态。原始变量没有生成操作，派生变量可用 Generating step 回查。界面不创建分析变量或撤销点。

![紧凑窗口审计](ui74/audit.png)

```matlab
entry = workspace.get('ChildEye');
meta = vizseekwb.auditVariable(entry,false);
report = vizseekwb.auditVariable(entry,true);
disp(report.Findings)
disp(report.Columns)
```

[实现](../extensions/data_workbench/+vizseekwb/auditVariable.m) 返回 Findings、Columns、Full 和 Seconds。Not checked 表示尚未执行或不支持，Not applicable 表示无适用对象，Unknown 表示未记录或无法确定，No issue detected 和 Potential issue detected 分别表示该项未发现异常或值得复核。Information 是中性描述。轻量模式中的 NaN 不是实测零。

## 口径

- Columns 显示类型、宽度、声明单位、缺失数、缺失比例、非缺失唯一数与全缺失标记。空列比例无定义。逐行单值 numeric、logical、string 和 categorical 支持精确检查，矩阵值列等不做逐列唯一性假设。
- 全行重复按可见列编码后统计超出首行的行数，同列缺失归为同一编码。隐藏身份没有加入可见行重复键，因此不同主体也可能有相同可见记录。采样点检查可用身份与时间的组合，registry 检查 WindowID。普通事件的 SubjectID 和 TrialID 可重复，不能假定它们联合唯一。
- 行为源按 TimeSec 或 OnsetSec、OffsetSec 检查。缺失和非有限时间的行数可能重叠。负和零时长仅比较有限端点。按可用主体、试次、窗口隔离，缺失身份行不参与时序比较。无任何身份时整表比较并标记范围未知。重复起点按额外出现次数，逆序按存储顺序中相邻有效起点下降计数。正时长区间按起点排序，与同范围先前最大终点严格重叠的后续记录各计一次，接触不计。不是所有重叠配对数。
- 普通 table、关系表与汇总表没有统一行为时间轴时不推断时间字段。Metadata 显示可用字段、类别说明和来源摘要，列单位空白表示未声明。覆盖统计引用原 Slice 登记表，后续过滤不改写该范围。Empty 与 Unknown coverage 可同时成立。查看 MatchStatus 要区分 missingSource、observedEmpty 和 unknownCoverage。
- 精确模式不抽样。按列构建 uint32 编码，用 unique 和排序检查，额外内存与表大小相关。极宽表可能消耗较大内存。审计同步执行，运行时窗口可能暂时等待。未测峰值内存。

审计没有清洗、归一化、插值、删除或替换。重叠、重复时间和零时长是否合理取决于协议。
