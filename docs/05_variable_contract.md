# 05　实验室变量与派生结果契约

**Verified** 为静态源码行为。**Inferred** 为建议采用的保守子集与示例预期。**Unknown** 为尚需核实的约定。源码缩写见 [04](04_extension_points.md)。本文只描述数据结构与未来的发布条件，不执行写入。

## 1　变量由什么标识

|层次|Verified · 位置与内容|对 EDA 的约束（Inferred）|
|---|---|---|
|身份|D/get_subject_dir:10–23、D/get_variable_path:11–24。数值 SID 定位 S，默认文件为 `S/derived/<name>.mat`|键至少包含数据根标识、SID、变量基名。不同 SID 的同名变量是不同记录。不要把显示用文件夹名当主键|
|名称与类型|D/get_data_type:12–20 按第一个下划线取前缀，缺少下划线报错。A515–516、674、722 取文件基名判断，未从 info 推断|使用字符向量和严格小写前缀，保留原名称中的连字符。建议新名称用 `cevent_eda_demo_v001` 一类可区分版本的基名，具体命名须由实验室确认|
|数据容器|D/get_variable:35–47 读取 contents.sdata.data，缺字段则返回 contents。D/record_additional_variable:28–39 写一个名为 sdata 的结构体|保留原始矩阵及列序。不得把 table 或统计结构直接替代 data。名称与 sdata.variable 一致|
|时间|D/get_timing:29–39、M/frame_num2time:26–47、M/time2frame_num:20–33|实验秒保留完整精度。不要用视频相对时间或局部图 30 Hz 网格重建源变量|
|试次|D/get_trial_times:21–25、D/get_variable_by_trial_cat:7–15|默认剔除含 -1 的试次。有效序号、原始行号和 cevent_trials 第 3 列分开保存。不能假设三者等同|

### 持久化结构与来源

D/record_additional_variable.m:28–39、46–50 和 D/record_variable.m:32–41、48–52 可见以下字段。D/var_info.m:28–34 只返回 info，数据和来源是两次独立读取。

|字段|值和含义|
|---|---|
|sdata.variable|输入 variable_name。原显示链按文件名分派，不能靠此字段覆盖前缀|
|sdata.data|写入器直接赋 data。类型、宽度、采样规则没有在写入器内校验|
|sdata.info.stack|由辅助 get_stack 提取的 MATLAB 调用栈。不能替代参数和输入版本记录|
|sdata.info.timestamp|datestr(now) 生成的记录时间，不是样本实验秒|
|sdata.info.subject、path|数值主体标识与保存目标路径，迁移后历史路径可能过期|
|sdata.info.hostname、user|来自环境的主机和用户标识。独立分析结果不默认显示或导出这些信息|

**Unknown** 历史文件是否都有上述字段、单位、类别字典、传感器采样率或缺失标识。当前 writer 未强制存储物理单位、时区、变换参数或输入列表。不能从 `info.timestamp` 推算实验时间，也不能把缺 info 解释为缺 data。

## 2　数值矩阵契约

T、on、off 为实验秒。以下形状是消费代码需要的列，不代表已检验每个实际文件。建议发布子集采用实数 double，原始读取保留实际 numeric class。具体显示差异见 [03](03_variables_and_time_sync.md)。

|类型|原始矩阵|实际消费行为|派生候选建议|
|---|---|---|---|
|cont|N×(1+k)，[T,x1,…,xk]|A746–751 当前值可显示多列，A675–678、1196–1208、1379–1384 分箱和折线只用第 2 列|先用 N×2。保留时间和单位；含负值或最大值非正的结果先在 EDA 预览，原分箱和 y 轴从零开始|
|cstream|N×2，[T,code]|A739–744 查样本，M/cstream/cstream2cevent:34–81 以相邻时间差众数作秒间隔，默认去掉 0 和 NaN|类别码用有限整数并记录字典。不要假设 0 是有效可见类别。单点、长缺口和不规则末间隔单测|
|cevent|N×3，[on,off,code]|A725–730 当前值及 A839 概览取第 3 列，A1283 局部图取末列|首选三列、有限正整数码，off>on，按时间排序。不得追加试次列充当元数据|
|event|N×2，[on,off]|M/extract_ranges:39–45 可裁，A725–752 无通用 event 当前值分支，A839 需要第 3 列|分析可用。仅在确属单类别时显式映射成新的三列 cevent，保留原 event|
|cevent1、cevent2|起止两列及附加字段，精确含义 Unknown|A732–737 读第 3 列以后，A682–684 调 M/event/event2cevent:7–8 将第 3 列写成 1，末列可能另有含义|本阶段不作为新变量目标格式|
|其他带后缀前缀|库的正则分派比 A 的严格分支更宽|M/extract_ranges:39–45，A674–686、703–710、722–755|只读保留。先确认字段和语义，再决定映射|

**边界规则**　M/cont/cont_extract_ranges:34–49 取 `on ≤ T + 1e−12 < off`。M/event/get_event_in_scope:20–29 允许仅端点相接并裁边，产生零时长行。A726–747 的事件两端闭且取首行，连续/类别样本容差 0.001 秒。A1280–1299 的局部图按 off−1/30 写入，后行覆盖先行。**Inferred** 同一数据在视图之间可能不一致。不要把显示缓存当分析真值，也不要为迎合画面静默改变原值。

## 3　如何在内存创建派生变量

示例全部为人工数值，只展示 MATLAB 数据形状。假设分析问题是“类别 2 的事件中，哪些持续至少 0.5 秒”。同名函数定义见 M/cevent/cevent_category_equals:1、17 和 cevent_remove_small_segments:1、17–18。

```matlab
src = [10 10.25 2; 11 11.50 2; 12 13 4];
hit = cevent_category_equals(src,2);
derived = cevent_remove_small_segments(hit,0.5);
candidate = struct('variable','cevent_eda_demo_v001','data',derived);
```

**Inferred** 结果为 `[11 11.5 2]`，边界恰好 0.5 秒保留。candidate 仅是内存草稿，尚无 info，未保存。未来传给实验室 writer 的第三个参数是 `candidate.data`，传整个 candidate 会形成嵌套结构，不满足 A 的矩阵索引。若输入是按试次截断后的块，该问题变为“试次内可见部分是否达到 0.5 秒”，需明确分析目的。

另一个连续量示例为 `Y = [X(:,1),abs(X(:,2))]`，假设 X 是两列有符号连续量。Y 仍在原时间轴上，其测量含义变成幅值。不要把均值、相关系数、p 值或每人一行的汇总表伪造成采样流；这些结果留在 EDA 的 table 中。

### 只存于分析会话的说明字段（Inferred）

建议记录来源 SID、变量基名、数据选择范围、原始 trial 行号、有效 trial 序号、列名与单位、类别表、运算名和参数、缺失及冲突规则、输入与库版本、创建时间。若切片改变边界，另保留源行号和原始起止时间。它们是分析记录，不追加到显示矩阵。现有 writer 没有自定义 info 参数，如何长期保留分析来源属于 **Unknown**。

## 4　现有写入接口及风险边界

|实际函数签名|Verified · 代码路径|结论|
|---|---|---|
|`is_core = is_core_variable(variable_name)`|D/is_core_variable:1–6 用 scantext 读取根目录核心名单，调用 ismember|无法核实分类时停止发布。名称示例不等于已获准使用|
|`filename = record_additional_variable(subject_id,variable_name,data)`|D:14–21 核心名警告返回；23–26 若缺 IU_username 会交互输入并设置环境；28–39 组装结构、先记日志、再 save|未来项目专用非核心变量的候选。未见同名非核心防覆盖、事务或独占创建|
|`record_variable_log(sdata)`|D:1–5 以追加模式打开根目录 record_variable_log.txt，记录 SID、名称、用户、时间|日志与 MAT 两处写入。日志存在不证明保存成功，日志失败也会影响流程|
|`filename = record_variable(subject_id,variable_name,data)`|D:13–29 限核心名并检查成员，32–41 保存|不用于独立 EDA|
|`filename = record_variable_into_specified_directory(subject_id,sub_directory,variable_name,data)`|D:17–38 检查说明、取用户且可创建目录；40–62 另建结构，可能记录到全局变量或保存|不用于绕过核心规则。MATLAB_NO_RECORD_VARIABLE 的分支仅见于该函数，不能据此把 additional writer 当作 dry run|

**Inferred · 最小发布条件**　未来仅在明确授权后，由独立发布动作核对目标、实验室命名、是否核心、同名冲突、时间范围与内容。目录缺失、分类不可用、文件已存在或并发策略不明时保持预览。单次 has_variable 检查不能消除检查到保存之间的竞争。不要以返回路径或日志作为成功证明，应以 get_variable、var_info 和 get_variable_by_trial_cat 分别回读原矩阵、来源与显示输入。新文件未经授权不删除或回滚。当前阶段没有写入、试写或生成 MAT。

**Unknown** 共享目录并发控制、命名审批、日志异常处理、保留期限和读写权限。上述问题不影响纯内存方案。
