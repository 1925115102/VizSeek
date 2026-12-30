# 02　实验室 Interface 与数据访问

**Verified** 为本次核对的源码行为，未另标注的表格均属此类。**Inferred** 为兼容性判断或建议。**Unknown** 为源码无法确认的实际环境与数据。A 为根目录 `vis_tool.mlapp` 内 classdef 文本，P 为 `VideoPlayerController.m`，行号规则与校验值见 [01](01_feature_inventory.md)。只查看程序源码、工程清单及指定外部 .m 文件，没有打开下文所列的数据文件或访问数据库。

## 代码边界

A 负责 UI、路径后缀、变量列表、类型分派、显示和同步。P 是项目内 handle 类，只接受 UI 句柄与文件名，没有 Subject、Trial 或实验室数据库对象。实验室接口是普通 MATLAB 函数。主路径没有发现 SQL、ODBC、HTTP 数据请求或 CSV 读取。该结论不覆盖生成 derived 之前的采集与处理系统。

本次外部源码取自 `C:/space/CORE/repository_new/multi-lib` 对应的代码目录。历史工程清单中的盘符并非运行时数据根。下表中函数名同时指同名 .m 文件，方括号表示可省参数，行号为该文件自身行号。函数位置缩写如下。

- D = `data-access/`，F = `data-access/supporting_files/`。
- M = `data-analysis/manip/`，其下按 cont、cstream、cevent、event 标出子目录。
- V = `data-vis/supporting_functions/`。**Unknown** 用户 MATLAB path 中是否存在同名遮蔽、不同提交或其他版本。源码快照不代表生产配置。

```mermaid
flowchart TD
  E[ExpIDInput] --> C[cIDs]
  C --> T[read_subject_table]
  T --> R[get_multidir_root]
  E --> O[对象数 / 字典 / 刺激图]
  C --> S[Subject ID]
  S --> I[get_subject_dir]
  I --> T
  S --> H[get_trial_times]
  H --> G[get_trials / get_timing]
  G --> J[get_info_file_path / trialInfo]
  J --> I
  I --> A[derived 目录枚举]
  I --> B[extract_range 文本 / JPG / 媒体选择器]
  A --> N[变量名]
  N --> K[get_variable_by_trial_cat]
  K --> Y[has_variable / get_variable_path]
  K --> Q[get_variable_by_trial]
  Q --> U[get_variable_by_subject / get_variable]
  U --> Y
  Q --> H
  Q --> X[extract_ranges]
  X --> W[逐试次 cell]
  W --> Z[vertcat 后原始矩阵]
  Z --> L[当前值 / 折线 / 事件编码]
```

## 身份、目录与元数据

|函数签名及定义行|调用位置|输入、返回和关键约束|
|---|---|---|
|D `get_multidir_root()` 1–20|read_subject_table:16、get_subject_dir:10、get_experiment_dir:9|优先环境变量 MULTIDIR_ROOT，空时取 userpath 首个路径分隔符前的部分再接 bell/multiwork。返回根路径 R|
|D `read_subject_table()` 1–45|cIDs:30、get_subject_info:9、get_subject_dir:13、sub2exp:5、list_subjects:20|load 数值表。注释给出四列 subject_id、experiment_num、YYYYMMDD、kid_id。全局缓存，22 行 duration(0,1,0) 实为一分钟，超过后本次仍返回旧表，下次重载。28 行 return 使后方五次重试代码不可达|
|F `func_filter(F,input)` 1、25–41|get_subject_info:13、get_subject_dir:14、get_experiment_dir:13、list_subjects:20|逐行执行谓词，返回匹配行，空时 []|
|D `cIDs(IDs[,flagDerived])` 1–71|A469 updateSubjectList、get_age_at_exp:2|返回 subs、parttable、paths。输入可为 ID 数组、包含/排除 cell 或 all 固定表。先限定实验号 >9，再按第 1 或第 2 列匹配，各输入顺序拼接，未去重。默认生成 derived 路径，即使 A 只接收 subs|
|D `get_subject_info(sid)` 1–13|A473、490，get_info_file_path:11|按第 1 列返回匹配行。A 取第 3、4 列构建显示名和信息|
|D `get_subject_dir(subject_id)` 1–23|A319–320、505、600；get_variable_path:15、get_extract_range:2|按表第 1 列找首行，未知 ID 抛错，返回 S。目录名包含两个前导下划线，Kid ID 至少四位|
|D `get_experiment_dir(sub_expID)` 3–21|A242、246 loadDictionaryWindow|可匹配表第 1 或 2 列，使用首行实验号得到 E。空结果在 15 行先索引，可能先报越界|
|D `sub2exp(subs)` 1–14|get_num_obj:27、get_age_at_exp:4|逐 SID 取第 2 列，返回与输入同形实验号，找不到时报错|
|D `list_subjects([experiments])` 1–22|get_num_obj:24|按第 2 列匹配返回 SID 列。无参分支调用 list_experiments，当前路径传了参数|
|D `get_num_obj(subexpIDs,varargin)` 1、19–52|A213|先尝试 list_subjects，异常时 sub2exp。按 experiment_id 查表，默认 number_of_objs_local，附加参数改取 global 列，缺行警告且返回 NaN|
|D `get_object_label(exp_id,obj_ids)` 1–99|A220、255|名字取第 1 列，ID 通常第 3 列，16–18 行列举特殊实验改用第 5 列。去空白、重复标签用 / 拼接，未知或错误给占位。多 ID 返回同形 cell，单个返回字符，A255 始终按 cell 取值，单对象实验有风险|
|V `get_age_at_exp.m` 1–37，声明 `get_age_at_exp_v2(IDs)`|A493 updateSubjectInfo|文件名和首函数名不一致。由 cIDs、sub2exp、load_survey 汇总 subject、gender、age_at_experiment，返回 ageout、gendout、log、subjout。仅 A 使用第一个结果并按月显示，找不到调查表可为空|
|D `get_survey_dir(exp)` 1–4，`load_survey(exps,survey_name)` 1、24–32|load_survey:29，get_age_at_exp:11|实验 survey_data 路径；用 dataset 读 TSV 并纵向合并，调用者再 dataset2table|

**Verified** A468–484、1506–1539 使用平行数组映射列表。显示文本为 `日期_KidID`，没有目录前缀或补零。直接输入 SID 不会更新 exp_id。**Inferred** 以显示文本作主键会丢失实验上下文；相同数字同时匹配 SID 和实验号时 cIDs 可能混入意外行。A604 的相机选择仍依据 UI 的 exp_id。

## 试次和变量接口

|定义|调用位置|输入 → 输出及实际行为|
|---|---|---|
|D `get_info_file_path(subject_id)` 1–14|get_timing:29|由 S、日期和 Kid ID 格式化 info 文件名|
|D `get_timing(subject_id[,param])` 1、29–39|get_trials:21–23、frame_num2time:34、time2frame_num:23|load 后返回 contents.trialInfo 结构体。默认删除 trials 任一列为 -1 的行，include_missing 保留|
|D `get_trials(subject_id[,param])` 1、20–26|get_trial_times:22|返回 timing.trials，N×2 起止帧，透传 include_missing|
|D `get_trial_times(subject_id[,trial_values])` 1–25|A190 initializeSubject、get_variable_by_trial:35、49、54|逐元素 frame_num2time 得 N×2 秒；可按过滤后行号索引|
|M `frame_num2time(frame_num,timing_info_or_sid)` 1、26–47|get_trial_times:21、A435–436、587、1454|输入帧号和 timing 结构或 SID，返回秒；-1 特判。逆变换见下一行|
|M `time2frame_num(time,timing_info_or_sid)` 1、20–33|A194–195、1450|输入秒和结构或 SID，返回 round 后实验帧号，支持 camCountsFromZero|
|D `get_extract_range(subID)` 1–23|A201|用 textscan 的 `[%f]` 读取前两个数，返回 onset、offset。打不开或不足两个时警告并返回两个 NaN。文件本身的单位与原点 Unknown|
|D `get_variable_path(subject_id[,variable_name,source_dir])` 1–24|has_variable:9、get_variable:21–23|默认 derived，目录不存在即报错。省略名字返回目录，否则拼接 .mat|
|D `has_variable(subj_id,var_name)` 1–11|get_variable_by_trial_cat:7|检查 exist(file,'file') == 2，返回逻辑值|
|D `get_variable(subj_id,varname[,force,source_dir])` 1–47|get_variable_by_subject:26、get_variable_by_trial_cat:11|数值 ID 走路径函数，字符输入直接作为前缀。缺文件默认报错，force 为真时可返回 []。load 后优先 contents.sdata.data，否则返回整个 contents 结构。读取异常包装为 get_variable:bad_format|
|D `get_variable_by_subject(subject_list,var_name)` 1、26–31|get_variable_by_trial:32|arrayfun 读取每位受试者并转置 cell，常规行向量输入得到列 cell|
|D `get_variable_by_trial(subject_list,var_name[,trial_values])` 1、32–71|get_variable_by_trial_cat:8|读全变量，按试次范围裁剪。可指定共享索引或逐人 cell，数量须匹配。按受试者纵拼分块 cell，空时 {}|
|D `get_variable_by_trial_cat(subid,var[,trialcol])` 1–17|A658 updateSelectedVariables|文件不存在返回 []，存在则按试次 vertcat。trialcol 默认 0；启用时逐块追加 cevent_trials 第 r 行第 3 列。当前 A 未启用|
|D `get_data_type(variable_name)` 1–20|A674、722、827，get_variable_by_trial:60|取第一个下划线之前的字符，缺下划线抛 bad_name_format。A827 的结果未用于矩形分支|
|M `extract_ranges(all_data,data_type,all_ranges)` 1、27–70|get_variable_by_trial:63|数据可为矩阵或 cell。共用范围复制至各块或要求 cell 同形。按前缀分派，返回纵拼 cell，未知类型抛错|
|M/cont `cont_extract_ranges(var_data,ranges)` 1、32–49|extract_ranges:40|逐区间取时间行，保留全部列，空输入返回 {}|
|M/cevent `event_extract_ranges(event_data,ranges)` 1、18–23|extract_ranges:42、A829|按范围返回 cell，每块通过 get_event_in_scope 裁剪|
|M/event `get_event_in_scope(event,scope)` 1、15–29|event_extract_ranges:23|保留相交区间，剪切前两列，附回其余列|
|M/cont `cont2cevent(var_data,bins[,max_gap])` 1–27|A1203|第二列通过的阈值数转类别流，再交 cstream2cevent，max_gap 未传递|
|M/cstream `cstream2cevent(cstream[,sample_rate,include_zero])` 1、34–81|A680、cont2cevent:27|返回三列区间和采样间隔，默认过滤 0、NaN，具体断点见 [03](03_variables_and_time_sync.md)|
|M/event `event2cevent(event)` 1–8|A683|保留输入矩阵并把第 3 列设为 1，包括覆盖原第 3 列|
|V `set_colors(n[,is_plot_colormap])` 1–31、96–100|A231、801、870、1064|[] 默认 150，概览和局部请求 1000。返回 RGB 矩阵，前四色固定。当前未请求绘制和保存色卡|
|V `distinguishable_colors(n_colors[,bg,func])` 1、60–118|set_colors:26|默认白底，RGB 候选转 Lab 后按距离迭代选色，返回 n×3|

**Verified · Trial ID** A190–197 只取第一行开始和末行结束，不排序、不选单个试次。A494 标为 Trial Length 的值包含中间空档。`trial_values` 是筛掉无效行之后的 MATLAB 行索引，不保证等于原始试次 ID。`trialcol` 另取 cevent_trials 的类别，未证明与被过滤行对应。A658 得到的是裁剪后顺序拼接的绝对时间数据，未把第二试次平移到第一试次末尾。没有显式去重或重叠检测。

**Verified · Variable Name** A503–519 只枚举 S/derived 直接子文件 `*.mat`，fileparts 去扩展名，保留大小写、连字符、其余下划线。不存在全文检索、按内容搜索或递归扫描。A1554–1561 八个常用名由字面量给出。A657–665 对空矩阵给统一提示，不能仅凭该提示区分缺文件、无有效试次或数据为空。读取器的结构体回退不保证能通过下游矩阵索引。

## 存储映射

R 为 MULTIDIR_ROOT 解析值，E 为 `R/experiment_{exp}`，S 为 `E/included/__{date}_{kid:04d}`。以下为格式模板，不是实际参与者路径。

|路径模板|用途与证据|
|---|---|
|R/subject_table.txt|数值身份表，read_subject_table:16|
|R/stimulus_table_total_n.xlsx；E/exp_{exp}_dictionary.xlsx|对象数与名称，get_num_obj:32–46、get_object_label:22–27|
|E/stimuli_images/obj_{i}.png；E/survey_data/basic.tsv|字典缩略图与年龄来源，A242–249、get_age_at_exp:5–26|
|S/__{date:08d}_{kid:04d}_info.mat|trialInfo，get_info_file_path:12、get_timing:29–32|
|S/supporting_files/extract_range.txt|片段参数，get_extract_range:3–13|
|S/derived/{name}.mat|sdata.data 或回退结构，get_variable:36–40|
|S/cam01_frames_p/img_{frame}.jpg、cam02 同式，实验 351 还用 cam04|A600–605 直接拼帧号，不补零|
|用户选择的视频和音频|A319–320 仅把 S 设为默认目录。P174–190 choose 无效目录回退 pwd，可取消、可选所有文件。视频筛选 mp4/avi/mov/m4v/wmv/mj2，音频 wav/m4a/flac/mp3/ogg/mp4。无自动相机匹配、试次验证或固定媒体文件名|

## Python Backend 兼容建议（Inferred，未实现）

1. **先定义只读数据契约。** 分离 list_subjects(exp_id)、subject_metadata(sid)、trial_ranges(sid)、list_variables(sid)、read_variable(sid,name)、resolve_media(sid,choice)。区分实验号与 SID，不直接把用户输入当文件路径。按授权根目录和枚举结果解析，前端只拿不透明资源标识。
2. **保留原始形状和时间。** 对 MAT 经典格式与 v7.3 分设读取器候选，先检测格式。验证 trialInfo、sdata.data、空矩阵、单行和附加列，避免自动挤压维度。保留原 trial 行号、有效序号、可选类别和未平移时间戳。NaN、空、缺文件、错误结构应分开表达。
3. **把兼容与校正分开验证。** 建立合成夹具，对比 MATLAB 和 Python 的半整数舍入、0/1 基、跨试次切片、类别 0、末事件、缺失行。先复现旧行为，再单独评审变更，不能静默更改时间语义。
4. **控制开销。** A553–580、1449–1455 传 SID 触发重复加载 info。优先按文件版本缓存 timing 和字典，避免每帧访问网络盘。将色表作为可版本化的显示资源，避免每次重算 Lab 距离。
5. **Unknown / 待确认。** MAT 实际版本、额外字段、时间基准、文件权限、媒体对应关系、实验室路径优先级与库版本都未通过真实数据核验。V/get_age_at_exp.m 首函数名差异及 dataset、dataset2table（load_survey:32、get_age_at_exp:11）涉及 Statistics and Machine Learning Toolbox 的兼容性；V/distinguishable_colors:93–95 的 makecform、applycform 涉及 Image Processing Toolbox。源码确认了调用，未测试安装或许可证。未发现主调用链缺少对应外部 .m 源文件，但这些代码不随当前 VizSeek 仓库分发。

