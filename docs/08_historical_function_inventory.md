# 08　历史 MATLAB 源码清单

研究问题是哪些步骤值得变成可组合的 Workbench 操作。先按源文件核实，再按研究任务归并。后续 [09](09_research_workflow_patterns.md) 至 [13](13_design_discussion.md) 共用本索引。H01 与 H1 同义，冒号后为 1 起算的物理行号。

**Verified**　递归枚举 `A:/DIlab/extracted_datasets`，13 个顶层目录，51 个 .m 文件，共 5,760 行，44 个函数文件和 7 个脚本，60 处函数声明（含 16 个局部或嵌套函数）。naming 下未见 MATLAB 源。未见 .mlx、.mlapp 或 .p。另有系统文件和一个示例文本，未读取其内容。只检查代码，不运行历史脚本，不读实验数据。示例路径中出现的 M 盘是源码字面量，没有访问这些目标。

**来源与去重**　树内 51 个 SHA-256 均不同。另对照 `C:/space/CORE/repository_new/multi-lib/extracted_datasets`，相同相对路径的 51 个 .m 逐字节哈希全部相同。两个入口可能是同一份存储映射，不构成两套独立证据。H24 与库 data-access/find_experiments.m 字节哈希不同，逐行文本比较无差异。研究代码、项目辅助和库同文的划分按实现角色，不能推定原创作者、复制方向或版本先后。H10:3 明称 obsolete；H37、49、50 有 old 或 back_up 标记；H40 的 new 字样不能证明优先级。

**Inferred**　A–K 为 11 个业务流程族，目录与流程并非一一对应。分类依据见 [09](09_research_workflow_patterns.md)。主样本列表示是否参与 [10](10_operator_frequency_and_reusability.md) 的静态计数，排除不等于判定代码无用。**Unknown** 实际执行次数、项目使用人数、有效运行环境与产物内容。

## 逐文件清单

所有路径相对于上述 A 盘根目录。函数声明移除 function 关键字和注释，续行合并。脚本无签名。每项的分组、缺失处理、可视化建议见同字母流程。

|编号 / 族|文件与行数|声明行与签名|职责与关键证据|主样本|
|---|---|---|---|---|
|H1 / A|`count_individual_word_frequency/demo_count_individual_freq.m` (115)|63 `demo_count_individual_freq(expIDs)`|入口 69–112 以儿童注视的全部对象抽取语音，经 group_speech_in_situ 和 count_cat2word_freq 得类别词频，再按有效词典过滤。|计入|
|H2 / B|`count_word_cooccurrence/demo_count_word_cooccurrence.m` (308)|149 `demo_count_word_cooccurrence(option,expIDs)`|入口 150–303 四个选项调用 count_word2word_freq，分别以 MCDI、物体名或不同动词表筛选；同一模板。|计入|
|H3 / C|`extract_event_clips/create_positive_examples_on_dir.m` (27)|9 `create_positive_examples_on_dir(input_dir)`|批处理 11–22 逐 CSV 建 positive_examples 目录，调 H04。没有自动调用 H06。|计入|
|H4 / C|`extract_event_clips/create_positive_examples.m` (35)|9 `create_positive_examples(input_filename, output_filename)`|转形 10–34 用第 1/5/8/10/11 列，按起止帧闭区间展开为主体、话语、帧路径表，不读取像素。|计入|
|H5 / C|`extract_event_clips/exp_dict_query_csv_speech.m` (27)|7 `exp_dict_query_csv_speech(exp_ID)`|旧链 12–23 字典第 4 列按逗号拆词，调 H10；实参顺序与 H10 第三、四形参不符。|排除|
|H6 / C|`extract_event_clips/extract_events_by_cevent.m` (170)|36 `rtr_table = extract_events_by_cevent(expIDs, cevent_varname, target_obj_list, output_filename,args)`|入口 85–169 find_subjects → 试次拼接 → 第三列对象筛选 → 锚点偏移和帧号 → 10 列 table。|计入|
|H7 / C|`extract_event_clips/extract_events_by_keyword.m` (207)|34 `obj_rtr_table = extract_events_by_keyword(expIDs,word_list,output_filename,args)`|入口 72–206 parse_speech_trans → wordCloudCounts → 关键词窗和时钟转换 → 13 列 table。|计入|
|H8 / C|`extract_event_clips/get_event_clips_data_dir.m` (5)|1 `data_dir = get_event_clips_data_dir()`|路径辅助 3–4 从 get_multidir_root 拼 event_data 路径，未见本树显式消费者。|计入|
|H9 / C|`extract_event_clips/make_pbj_verbs_vars.m` (99)|脚本|脚本 21–68 动词映射按人生成 cevent 草稿，68 写入已注释；80–95 查已有变量再提取眼和手指标。|计入|
|H10 / C|`extract_event_clips/query_csv_speech.m` (242)|36 `rtr_table = query_csv_speech(expIDs,word_list,output_filename,args)`|明确废弃 3、94–197 CSV 分词，speechTime 与试次筛选，128–142 和 171–189 都调整窗口；240 输出。|排除|
|H11 / C|`extract_event_clips/query_wh_words.m` (70)|脚本|脚本 3–10、69–70 设七个疑问词，实际调用 H17；中间注释段不计作执行。|计入|
|H12 / D|`extract_single_event_timing/build_gap_matrix.m` (72)|30 `subject_gap_data = build_gap_matrix(gap_instance_filename, num_cats, output_filename)`|辅助 33–70 gap 实例表按人及两类别放入 cell，每格四个起止值；可选 MAT。|计入|
|H13 / D|`extract_single_event_timing/get_gap_dist.m` (451)|28 `get_gap_dist(subexpid, num_cats, var_name, output_filename, args)`；238 `[data] = key_roi_data(sub_var_data, rois)`；254 `get_gap_by_trial(sub_expID, num_cats, var_name, output_filename, args)`|入口 33–233 相邻差、分箱和 varfun；238–252 选 ROI；254–412 独立试次版本。H12 的实例输入未见此处直接产出。|计入|
|H14 / E|`extract_single_variable_stats/cal_basic_subject_stats.m` (100)|21 `cal_basic_subject_stats(exp_ids,var_list)`|汇总 45–99 逐实验读 H17 格式的两张表，分对象和脸求和、横拼，缺文件补四列零。|计入|
|H15 / E|`extract_single_variable_stats/cal_duration_histogram.m` (58)|5 `cal_duration_histogram(file_dir, variable_name, exp_id, tag_col,save_dir)`|汇总 6–27 读取第三个 sheet，按 tag 或总体求和、归一，加总数输出。|计入|
|H16 / E|`extract_single_variable_stats/demo_extract_basic_stats.m` (85)|28 `demo_extract_basic_stats(option_variable,option_exp,option_special_case)`|调度 35–79 设变量组、实验与特殊选项，可用 list_variables，调用 H17。|计入|
|H17 / E|`extract_single_variable_stats/extract_basic_stats.m` (132)|28 `extract_basic_stats(varname, exp_id, num_obj)`|核心统计 31–129 按主体及对象计算时长、频数、比例、每分钟频率和持续时间直方图，写三个 sheet。|计入|
|H18 / E|`extract_single_variable_stats/main_single_stats.m` (57)|1 `main_single_stats(c)`|调度 3–47 四类选择均调 H17，含不同物种或任务变量名，不直接当成四个项目。|计入|
|H19 / F|`plot_histogram/demo_generate_hist_results_target.m` (134)|36 `demo_generate_hist_results_target(option)`|入口 49–132 配置已知、未知与一般命名事件，extract_multi_measures 后调 H20。|计入|
|H20 / F|`plot_histogram/generate_hist_results_target.m` (183)|1 `generate_hist_results_target(expIDs, input_filename, output_filename, args)`；155 `output = binRangeToString(bin)`；168 `[naming_events, naming_measure] = reshape_event_measure(num_obj,raw_data)`|统计与图 35–149 取目标列，按人和对象算概率直方图，输出表和 PNG；155 起生成标签，168 起分格。|计入|
|H21 / G|`project_book_reading_vector/create_cell_of_vectors.m` (379)|1 `[cellOfVectors,words_during_pages_table] = create_cell_of_vectors(expID)`；84 `vocablist_embeddings = get_word_embeddings(vocablist_word)`；150 `rtr_list = get_num_pages(subexpIDs,varargin)`；175 `[list_rois] = get_rois_on_page(expID,page_num)`；188 `obj_size_vector = cal_page_obj_size_vectors(folder_path)`；261 `page_obj_saliency_cell = cal_page_obj_saliency_vectors(heat_dir,mask_dir)`；361 `heatmap_path = find_heatmap(heat_dir, pageID)`|入口 14–147 按页汇合注视、显著性与言语。84 词向量；150 页数；175 ROI；188 掩膜面积；261 显著性；361 查热图。|计入|
|H22 / H|`project_contingency/cal_timing_histogram.m` (47)|1 `cal_timing_histogram(load_filename, tag_col, time1_col, time2_col, header_skip, bins, save_filename)`|辅助 15–41 按 tag 或总体计算单时间或两列差的 hist；无 tag 且无第二列时 33 使用未确认的 i。|计入|
|H23 / H|`project_contingency/demo_speech_contingency_functions.m` (84)|13 `demo_speech_contingency_functions(option)`|调度 19–81 多次调 H29、H30，传命名、注视或手眼变量，选项共享逻辑。|计入|
|H24 / H|`project_contingency/find_experiments.m` (45)|19 `rtr = find_experiments(var_list)`|库同文 21–44 扫实验，排除 50、51，find_subjects 后 sub2exp 计数。独立工具，不证明项目主链调用。|排除|
|H25 / H|`project_contingency/get_backward_cevents_pairs.m` (31)|18 `backward_pairs = get_backward_cevents_pairs(expID,cev1,cev2,num_obj,output_dir)`|配对 20–30 同对象条件、first_n_cev1=1，按覆盖关系调 extract_pairs_multiwork。|计入|
|H26 / H|`project_contingency/get_first_forward_cevent_pairs.m` (123)|20 `get_first_forward_cevent_pairs(expID, cev1, cev2, num_obj, output_dir, backward_pairs)`|配对 29–99 匹配与未匹配行重排，缺配填 NaN，按人排除先前已经配对的 onset，排序输出。|计入|
|H27 / H|`project_contingency/main_naming_contingency.m` (101)|脚本|脚本 16–101 两个命名 CSV 按人算 lag、响应数、中位数和标准误表达式；文件名未与 H26 自动连接。|计入|
|H28 / H|`project_contingency/make_cevent_expanded.m` (62)|13 `make_cevent_expanded(subexpIDs, base_cev, expanded_var)`|变换 16–59 按 trial 重设结束点，拼接后调用 record_additional_variable，有共享写入。|计入|
|H29 / H|`project_contingency/master_make_cevent_expanded.m` (16)|12 `master_make_cevent_expanded(expIDs,base_varname,output_varname)`|调度 14–15 查齐 trial 和基础变量后调 H28。|计入|
|H30 / H|`project_contingency/master_make_naming_pairs_files.m` (38)|16 `master_make_naming_pairs_files(expIDs,num_obj_list, base_var, paired_var, output_dir)`|调度 19–36 按实验对应对象数，先 H25，再用 expanded 名和先前结果调 H26。|计入|
|H31 / I|`project_csl/extract_accumulate_naming_measure.m` (82)|1 `extract_accumulate_naming_measure(exp_id, num_objs)`|汇总 34–81 读累计表，比较目标与最强竞争项，算比例和归一差，输出 8 列表。|计入|
|H32 / I|`project_csl/extract_individual_naming_measure.m` (59)|1 `extract_individual_naming_measure(exp_id, num_objs)`|事件指标 6–57 按列偏移从命名宽表取可见物、目标、竞争量，导出 20 列。|计入|
|H33 / I|`project_csl/main_cs_agg_stats.m` (27)|脚本|绘图脚本 4–23 读取累计统计的第 8、4、3 列，画并保存概率直方图。|计入|
|H34 / I|`project_csl/main_csl_accumulate_stats.m` (28)|脚本|累积脚本 2–28 按人和目标对每项按窗长加权求和。|计入|
|H35 / I|`project_csl/main_extract_by_event.m` (22)|脚本|提取脚本 3–22 选儿童注视和 24 个大小变量，按命名起点窗口提取。|计入|
|H36 / I|`project_csl/main_individual_stats_analysis.m` (70)|脚本|脚本 7–11 画事件级三图；26–68 重复 H31 型汇总，后半不重复计数。|仅 1–11|
|H37 / I|`project_csl/main_individual_stats_old.m` (41)|1 `extract_individual_naming_measure(exp_id, num_objs)`|旧版 1–40 与 H32 声明同名，文件名不匹配，较少竞争指标，csvwrite。|排除|
|H38 / J|`project_multipathways/create_multipathways_dataset.m` (77)|10 `create_multipathways_dataset(expIDs,num_obj_list)`|入口 23–74 四种 JA 锚点、实验特例和标签矩阵，提取后调 H45。|计入|
|H39 / J|`project_multipathways/generate_enter_type_results.m` (74)|1 `rtr = generate_enter_type_results(expIDs,JA_enter_type)`|汇总 10–71 逐人读两种 lead 类型，计算观察时长、实例数和六类比例，CSV。|计入|
|H40 / J|`project_multipathways/main_multipathways_new.m` (113)|18 `main_multipathways(exp_ids, JA_types)`|规则变体 18、61–107 用目标与其他手持比例比较，写 cevent 与 cstream。文件名与声明不一致。|排除|
|H41 / J|`project_multipathways/main_vis_child_lead.m` (21)|16 `main_vis_child_lead(subexpIDs,output_dir)`|可视化 17–19 儿童主导，父母眼、双方手及 JA 流传 vis_streams_multiwork。|计入|
|H42 / J|`project_multipathways/main_vis_parent_lead.m` (21)|16 `main_vis_parent_lead(subexpIDs,output_dir)`|可视化 17–19 家长主导，对调观察角色。按 H41 同一模板处理。|排除|
|H43 / J|`project_multipathways/main_vis.m` (21)|16 `main_vis(subexpIDs,output_dir)`|可视化 17–19 双向 JA、两方眼手并排。按 H41 同一模板处理。|排除|
|H44 / J|`project_multipathways/make_JA_enter_type.m` (174)|19 `make_JA_enter_type(exp_ids, JA_types, inhand_prop)`|规则变换 29–87 明确阈值与角色优先级；148–168 写空或非空的事件与采样流。|计入|
|H45 / J|`project_multipathways/reformat_multipathways.m` (42)|10 `reformat_multipathways(expID, var_list, input_filename)`|转形 12–41 按 SID 拆成 event 与 behavior 两个 cell 并存 MAT；手势字段名分支不改变硬编码列。|计入|
|H46 / F|`project_naming/demo_generate_naming_results.m` (145)|49 `demo_generate_naming_results(option)`|命名变体 62–142 与 H19 类似，调 H47，通常只传六参。|排除|
|H47 / F|`project_naming/generate_naming_results.m` (138)|1 `generate_naming_results(expIDs, num_objs, input_file_name, dep_cevent, output_dir,output_file_name, args)`；127 `output = binRangeToString(bin)`|统计变体 4–6 在默认值处理前访问 args 字段；62 调 H48；83–122 两层分布。与 H20 合并计。|排除|
|H48 / F|`project_naming/reshape_naming_event_measure.m` (40)|19 `[naming_events, naming_measure] = reshape_naming_event_measure(num_obj,input_filename)`|转形变体 22–37 跳四行，按 SID、目标拆元信息与测量，另存 MAT。|排除|
|H49 / F|`project_naming/back_up/create_naming_dataset.m` (86)|38 `create_naming_dataset(exp_list, cevent_name, num_obj_list, flag, output_dir, output_filename)`|备份 40–81 旧标签矩阵、手势变量，调用提取及 H48。|排除|
|H50 / F|`project_naming/back_up/demo_generate_naming_results_old.m` (103)|13 `demo_generate_naming_results(option)`|备份 13–101 与 H46 同名声明，分支调用 H49 与旧参数形式的 H47。|排除|
|H51 / K|`project_vis_pheno_corr/extract_phenotype_profiles.m` (873)|1 `extract_phenotype_profiles(core_dir)`；214 `create_pheno_table( subIDs_to_add, subIDs_to_process, affected_vars, existing_table)`；675 `exp_summary = summarize_by_exp(output_table)`；739 `create_selected_tables()`；817 `T = fix_bad_headers(filename, sheet_num, T)`；852 `col_name = make_pheno_col_name(var_name, suffix)`|入口 23–211 检测新主体和指标。214–670 更新宽表；675–736 实验汇总；739–810 子表；817–850 表头；852–873 限长列名。|计入|

## 重复与相似实现

用大小写折叠、去空白、去整行注释和函数声明、去空白后起始的行尾注释，保留至少 10 个字符的规范化行集合。共享行至少 6 且占较小集合至少 33% 的候选如下。分子为共同唯一行，分母为较小集合大小。该启发式可能混合字符串和标识符，只供复核。

- H6 / H7　41 / 68
- H6 / H10　42 / 68
- H7 / H10　68 / 90
- H31 / H36　26 / 31
- H32 / H37　24 / 26
- H40 / H44　26 / 44
- H19 / H46　21 / 27
- H20 / H47　48 / 62
- H20 / H48　9 / 12
- H19 / H49　9 / 21
- H46 / H49　9 / 21

- H06、07 共用路径与输出框架，但一个选 cevent，一个从语音匹配，保留两入口，流程覆盖只算 C 一次。H05 调旧接口，H10 明确废弃，均排除。
- H19–20 与 H46–48 共同形成 F；前者作为计数代表，后者虽有独立保存行为也不另计。H49–50 仅存档。H47:3–7 使用带空格的注释标记，4–6 的字段访问可能在省略 args 时报错。
- H31 与 H36 只计一次累计逻辑。H32 代表 H37。H44 代表 J 的分类步骤，H40 作为不同规则的反例保留讨论。H41–43 仅 H41 计作可视化模板。其余不同参数分支的静态调用照计，不能当成独立工作流。

## 直接外部调用索引

下表为主样本中与实验室接口相关的显式调用，位置格式为 文件号:行。D 表示 [02](02_data_interface.md)、[06](06_operator_inventory.md) 或本次核查到的库接口，X 为 data-analysis/extraction 内核对过入口的函数，? 为研究辅助调用，未确认唯一库归属。静态名称不能证明运行时 path 解析。

|调用|来源|调用点数|位置|
|---|---|---:|---|
|`cIDs`|D|5|13:65、13:280、28:19、44:23、45:28|
|`find_subjects`|D|8|6:85、9:86、14:48、17:31、25:20、26:29、29:14、39:10|
|`get_num_obj`|D|11|1:72、1:95、2:161、2:198、2:232、2:273、14:47、19:97、20:35、51:228、51:378|
|`get_object_label`|D|3|1:97、2:218、21:109|
|`get_object_words`|D|1|1:107|
|`get_experiment_dir`|D|2|21:164、21:177|
|`get_multidir_root`|D|1|8:3|
|`get_subject_info`|D|2|6:93、7:89|
|`get_subject_dir`|D|3|6:92、7:88、51:547|
|`get_age_at_exp`|D|1|51:297|
|`sub2exp`|D|1|21:158|
|`list_subjects`|D|2|7:72、21:155|
|`list_variables`|D|1|16:73|
|`has_variable`|D|1|44:152|
|`get_variable_by_trial`|D|2|28:24、28:25|
|`get_variable_by_trial_cat`|D|5|6:98、13:85、13:299、17:47、51:568|
|`get_variable`|D|3|39:27、44:155、44:166|
|`get_trial_times`|D|4|14:55、17:48、20:84、39:22|
|`time2frame_num`|D|4|6:126、6:127、7:165、7:166|
|`cevent2cstreamtb`|D|2|44:156、44:167|
|`record_additional_variable`|D|5|28:59、44:154、44:157、44:163、44:168|
|`extract_multi_measures`|X|7|9:95、19:71、19:88、19:126、21:19、35:22、38:71|
|`extract_pairs_multiwork`|X|2|25:30、26:41|
|`extract_speech_in_situ`|?|6|1:77、2:166、2:205、2:237、2:278、21:66|
|`group_speech_in_situ`|?|1|1:81|
|`count_cat2word_freq`|?|1|1:91|
|`count_word2word_freq`|?|4|2:175、2:214、2:246、2:287|
|`filter_cat2word_freq`|?|1|1:112|
|`filter_word2word_freq`|?|4|2:188、2:221、2:260、2:303|
|`parse_speech_trans`|?|1|7:93|
|`vis_streams_multiwork`|V|1|41:19|

补充核对：X/extract_multi_measures.m:1、100、117–129、180–181、213–234 通过 get_chunks 形成各类指标及前缀，部分路径把 NaN 改成 0。X/extract_pairs_multiwork.m:1–23 → extract_pairs_files.m:28–41 → extract_pairs_data.m:38–106、146–160 负责排序、按试次和类别筛配对及首项选择。上述外部实现不再计入历史调用数。

### 库入口的签名与传递关系

以下为 multi-lib 相对路径，X = data-analysis/extraction，V = data-vis。签名按源码参数顺序，非所有参数都必填。

- `data-access/get_object_words.m:1、24`　`words_out = get_object_words(exp_id,obj_ids)` 读取实验词典。A 族先排除错误标签再调该函数。
- `X/extract_multi_measures.m:1、100`　`[datamatrix,hd] = extract_multi_measures(var_list,subexpID,filename,args)` → `X/get_chunks.m:1、196–202、245、316–323` 的 `[fchunks,fextra,fstats,args] = get_chunks(var_name,subexpID,args)`。按 cevent_name / event_name 等字段选择 trialcevent、trialevent 或 trial，调 get_variable_by_grouping，再按数据类型分派 event、cevent、cont 或 cstream 的 cal_stats。其试次语义与 [06 第 1 节](06_operator_inventory.md) 一致。
- `X/extract_pairs_multiwork.m:1`　`[allpairs,cev1wo,cev2wo] = extract_pairs_multiwork(subexpIDs,cev1,cev2,timing_relation,mapping,savefilename,args)`。下层同样三输出，`extract_pairs_files(filename1,filename2,timing_relation,mapping,savefilename,args)` 和 `extract_pairs_data(cev1data,cev2data,timing_relation,mapping,args)` 分别在各文件第 1 行定义。上层第 22–24 行给出主体、双事件起止/类别/索引、trialid、pairid 列。
- `V/vis_streams_multiwork.m:1、40–85`　`vis_streams_multiwork(subexpIDs,vars,streamlabels,directory,args)` 将流路径交 vis_streams_files。默认分支可把原时间跨度四等分后保存临时 MAT，80 行绘图后 83 行调用 delete(window_times_file)。其他分支可指定窗口文件。此处仅记录副作用，不建议在只读分析中直接调用，未执行。
