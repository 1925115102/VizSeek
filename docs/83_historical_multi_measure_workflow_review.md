# 83 · 历史多变量提取工作流复核

## 证据范围

**Verified（源码静态核对）**。项目与历史路径搜索后，在 `C:/space/CORE/repository_new/multi-lib` 找到 `demos/demo_extract_multi_measures.m` 和 `data-analysis/extraction/extract_multi_measures.m`、`get_chunks.m`、`get_chunks_target.m`。`multi-lib/extracted_datasets` 可访问，目标实现位于上述 extraction 路径。`A:/DIlab/extracted_datasets` 的检索列出 51 个 MATLAB 源文件，未找到两个目标。以下引用相对 multi-lib，行号按此次本机版本。未运行历史函数、未读取实验记录、未向实验室路径写入。**Unknown** 为当年实际部署版本、真实缺失率、设备时钟及导出文件内容。

```mermaid
flowchart LR
    Demo[demo_extract_multi_measures] --> M[extract_multi_measures]
    M --> G[get_chunks]
    G --> V[get_variable_by_grouping]
    V --> R[extract_ranges]
    R --> E[event_extract_ranges]
    E --> S[get_event_in_scope]
    R --> C[cont_extract_ranges]
    G --> L[get_chunks_target]
    G --> A[各类型 cal_stats]
    A --> M
    M --> O[矩阵和可选 CSV]
```

## 外层和参数

`demo_extract_multi_measures(option)` 示例见 107、116–148、184–222、230 行附近。命名事件、物体大小占位符、目标映射、外部 ranges、非命名时段和起点前 5 秒是不同用法。示例约 141–149 行的两组映射仅提供一个 target 标签，不能据此推定另一组必然输出。

|调用位置|已核对的行为|
|---|---|
|`[datamatrix,hd] = extract_multi_measures(var_list,subexpID,filename,args)` 21–44、52–100|单个变量包成 cell。按受试者、变量调用 get_chunks。cevent_ranges 优先于 event_ranges，外层以 ranges(s) 取当前元素。使用按受试者排列的 cell 才能明确携带多行范围。label_names 控制表头和输出组循环。|
|`[fchunks,fextra,fstats,args] = get_chunks(var_name,subexpID,args)` 182–245|按 label_matrix 唯一值数设宽度。cevent_name 或 cevent_ranges 选择 trialcevent，其次 event_name 或 event_ranges 选择 trialevent，否则 trial。cIDs 展开 ID。obj# 按实验有效物体号展开，其他 # 分支还添加 head。|
|`[chunks,extra_outputs] = get_variable_by_grouping(expsub,expsub_ids,var_name,grouping,grouping_args)`，data-access 下 156–211、433–510、542–645|检查被提取变量和分段变量，缺失会警告并用 mask_has_variable 筛除受试者及相应范围。读取名称或给定范围，按 Trial 提取，cevent_category_equals 第 17 行对第 3 列做 ismember(cevent_values)。可按最小和最大时长进一步筛选。|
|extract_multi_measures 117–128、143–168、175–239、251–266|首个非空 extra 建前缀。逐窗时包含受试者、实验、范围、Trial 标签和序号。persubject 默认 0，启用后前缀为受试者、实验和循环序号。可按 filename 写 CSV。|

## 窗口与端点

- whence、interval 必须成对出现。`event_relative_intervals:13` 转调 `cevent_relative_intervals:65–121`，start 和 end 用锚点加偏移向量，startend 分别以两个端点加偏移。负长会警告。无偏移时使用事件区间。
- `get_variable_by_grouping:592–642` 先按 Trial 裁剪 CEVENT，再选类别与时长。偏移前写入 Trial 标签，偏移后再次按 Trial 裁剪并核查第 4 列，去掉错域片段。EVENT 路径 483–510 未见同等的偏移后标签检查。不能把两条路径视作完全相同。
- within_ranges 为假时调用 get_event_opposite 或 get_cevent_opposite。前者第 13 行委托后者。后者 11–17 行按 0.01 步长构造流，以 0.02 和 include_zero=1 转回事件，取类别小于 0.1 的片段并按试次裁剪。这种补集受网格影响，本轮不复制。未来可将经过键和单位验证的自定义范围作为原始 EVENT 或 CEVENT 注册，暂不直接导入 CSV。
- `data-analysis/manip/extract_ranges:40–42` 分派。`cont_extract_ranges:32–49` 使用 start ≤ t + 1e−12 < end，按范围保留整行。`event_extract_ranges:18–25` 对每范围调用 `get_event_in_scope:14–29`。仅排除 onset > end 或 offset < start，保留相切记录并做 max/min 裁剪，附加列保留。重叠范围分别取行，同一观测可多次参与。本轮 Slice 对样本不加容差，对 clip 要求正长度交集。
- `get_chunks:245–254` 对 CSTREAM 实际调用 cstream2cevent 并切换到 cevent。`cstream2cevent:45–76` 以间隔众数估计步长，跨两倍步长以上或类别变化分段，末段依赖最后 gap，默认排除 0。虽然下方有 cstream_cal_stats 分支，不能用该分支推断这里按样本计数。

## 类别和统计分母

`get_chunks:261–286` 配合 `[out,targets] = get_chunks_target(chunks,targets,label_matrix,datatype)` 16–79。目标类别作为矩阵行，物体或观察类别作为列。单列路径替换末列编码，超出矩阵上界的目标或记录可能移除。多物体路径将同组 CONT 末列横向拼接后逐行 mean omitnan，时间取首列块。CEVENT 纵向合并，CSTREAM 分支做求和。**Inferred** 多物体连续值依赖采样行已对齐，未见逐时间戳核对，不能推广到异频设备。label_names 是命名和输出选择，不证明跨变量类别具有共同含义。

- `extract_multi_measures:143–168` 优先 args.measures{v}，否则 cevent_measures 用于 cevent、event 和 cstream，默认 individual_prop_by_cat、individual_mean_dur_by_cat、individual_freq_by_cat。cont_measures 默认 individual_mean 和 individual_median。具体结构是否有相应字段须按类型核对，尤其非类别 EVENT。
- `get_chunks:294–323` 移除空块，传递 individual_range_dur、sub_list、trials 和 mask。`cevent_cal_stats:266–315,390–420` 与 `event_cal_stats:143–191` 的逐窗比例用平均时长乘次数除以范围秒数，频率用次数除以范围分钟数。CEVENT 有临时 NaN 置零。分母未按有效设备覆盖扣减，重叠事件相加可能超过窗长。
- `cont_cal_stats:93–116` 调 cont_mean、cont_median，两者第 5 行从第 2 列起忽略 NaN。std 也忽略 NaN，nonnan 比例用第 2 列非 NaN 数除以行数。另有极值、直方图、阈值和时序汇总。独立 `cstream_cal_stats:119–157` 有正值样本比例和类别计数归一化，须与上游转事件区分。
- `extract_multi_measures:175–239` 当 persubject 且没有自定义 ranges，移除 individual_ 并将 number 改写为 total_number，倾向拼接后统计。存在 label_matrix 时移除 _by_cat。预分配为零，缺 stats 沿用零，已有统计的 NaN 也在 222 行改写为零，再对 persubject 分支按列 mean omitnan。因此不能概括成一律逐窗等权，亦不能由零值反推真实无行为。

**Unknown** 零时长、乱序范围、相同时间戳的独立身份、标签不全、部分受试者缺源等组合的历史运行结果未经真实数据验证。新流程保存原始身份、原生样本和独立覆盖状态，未承诺与旧 CSV 数值等价。
