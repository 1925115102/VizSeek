# 06　可复用的 MATLAB 分析算子

**结论**　multi-lib 已有五类能力：筛选、聚合、区间运算、时间对齐、变量变换。最小方案可先复用分块读取、类别与时长筛选、简单统计。复杂分组和重采样要单独验证。下列为按 EDA 需求筛选的源码清单，并非全库函数目录。

**Verified** 表示读过对应实现，不等于通过测试。**Inferred** 为适用性、算例预期和风险判断。**Unknown** 为缺少依赖验证或业务约定。路径约定见 [04](04_extension_points.md)。D 是 data-access，M 是 data-analysis/manip，S 是 data-analysis/stats。表内路径加函数名和 .m 即源码位置。签名列列出声明参数，实际可省参数在说明中注明。除明确标出 A 的调用外，这些函数是独立 EDA 的候选，不能据此认为原应用已经调用。

## 1　发现、选择和窗口提取

|实际签名|源码|行为与限制|
|---|---|---|
|`[tnames,subsdata] = list_variables(IDs,substring,intersectFLAG,fullpathsFLAG,trimFLAG)`|D:19–71|按 cIDs 展开、列出与搜索名称，详见 04。A503–519 只做单人目录枚举|
|`subject_ids = find_subjects(variables,experiments)`|D:13–35|list_subjects → func_filter → 逐名 has_variable，全部存在才保留。省略实验时范围扩大，首版限定授权 SID|
|`l = has_all_variables(subID,varNames)`|D:2–14|逐个检查同一目录下的变量文件，缺任一立即返回 false。不验证可用数据|
|`chunks = get_variable_by_trial(subject_list,var_name,trial_values)`|D:32–71|默认按 get_trial_times 分块。与 A658 的 get_variable_by_trial_cat 同源，优先保留 cell|
|`chunks = get_variable_by_event(subject_list,var_name,event_name,whence,interval)`|D:31–59|读两组全记录，按事件裁块。可省最后两参，若指定锚点需同时给窗口。没有自动套用 trialInfo|
|`chunks = get_variable_by_cevent(subject_list,var_name,cevent_name,values,whence,interval)`|D:41–74|先按类别选事件，再按可选相对窗口裁变量。返回纵拼 cell，不自动携带每块 SID|
|`[chunks,extra_outputs] = get_variable_by_grouping(expsub,expsub_ids,var_name,grouping,grouping_args)`|D:127–258、267–405、416–655、658–1024|exp/sub 模式，可选参数结构体。支持 subject、trial、trial_cat、trialevent、trialcevent 和多种分人/试次拼接。extra_outputs 可含 mask_has_variable、sub_list、trials、individual_ranges 和 individual_range_dur，随分支变化|
|`all_chunks = extract_ranges(all_data,data_type,all_ranges)`|M:27–70|按类型分派，矩阵或 cell 输入，共用或逐块范围。D/get_variable_by_trial:63 实际调用|
|`sections = cont_extract_ranges(var_data,ranges)`|M/cont:32–49|按左闭右开取行，加 1e−12 容差。原始输入完全空时返回 {}，不能一概按窗口数配对|
|`chunks = event_extract_ranges(event_data,ranges)`、`event_in_scope = get_event_in_scope(event,scope)`|M/cevent:18–23、M/event:15–29|逐范围裁起止，保留附加列，接触点可能产生零长事件。A829 在 General 中调用前者|
|`relative_intervals = cevent_relative_intervals(cevent,whence,interval)`|M/cevent:65–121|start/end 将偏移加到对应锚点，startend 分别调整两端，保留附加列。负时长警告。M/event/event_relative_intervals:1、13 为委托入口|

**Verified · 不同的 trial 语义**　D/get_variable_by_grouping:227–230 将 event、cevent 映射到 trialevent、trialcevent。其 trial 分支 307–310、trial_cat 分支 371–374 读取 cevent_trials，trial_values 按第 3 列类别过滤。D/get_variable_by_trial:34–56 → D/get_trial_times:21–25 则按有效行索引选择。前者不能直接替代后者。D/get_variable_by_trial_stitch:1–23 的 `rez = get_variable_by_trial_stitch(subid,var)` 会减去间隔并改前两列、追加 trial 值，用在连续数据可能连测量值也改变。首版不用。

**Inferred · 分组风险**　D/get_variable_by_grouping:1036–1056 用逐行逻辑向量 validity 与阈值比较，没有先计算有效比例；1059–1071 把名为 max_gap 的值传给 cstream2cevent 第二参数，而该参数实际是采样间隔。1086–1098 可剔空块，1109–1160 还可合并、过滤和重编码。使用前应逐项核对，不默认启用。

## 2　类别、区间与重叠

|实际签名|源码|行为与限制|
|---|---|---|
|`out = cevent_category_equals(cevent,categories)`|M/cevent:17|第 3 列 ismember，保留原行及所有列|
|`res = cevent_remove_small_segments(cevent,minDuration)`|M/cevent:17–18|保留 off−on ≥ 阈值，等于也保留|
|`new_cevents = cevent_reassign_categories(cevents,old_roi_list,new_roi_list)`|M/cevent:24–50|按成对 cell 映射原类别，空旧集合加标量可将正码统一。映射重叠时后写覆盖|
|`cevent_out = cevent_merge_segments(cevent,maxGap,cat_list,args)`|M/cevent:30–46、51–110、113–160|按类别合并，args 可省，可选择是否允许中间有其他类别。复杂分支依赖输入次序，空类别、零起点先测|
|`res = event_AND(event1,event2)`|M/event:10–20、32–73|双指针返回两列交集，删除零宽接触。建议每组先确认有序、组内不重叠，不保留类别或源行 ID|
|`res = event_OR(event1,event2)`|M/event:5–8、27–73|将第 2 组逐段插入第 1 组，重叠或相接合并。使用两列有序区间；第 1 组只在被触及时合并|
|`has_overlap = event_has_overlap(evt_list,query)`|M/event:2–5|逐行调 event_AND，输出逻辑列，不返回重叠秒数|
|`AND = cevent_AND(cevent,event)`|M/cevent:2–11|先 event_OR(event,event)，再按范围剪 cevent 并纵拼，保留类别，可能保留零宽接触，与 event_AND 不同|

**合成示意**　两个事件总长度是 4 秒，并集只有 3 秒。以下输出按代码推算，没有执行。此例规定目标为覆盖时间。

```matlab
A = [0 2; 1 3];
B = [1.5 2.5];
U = event_OR([],A);
I = event_AND(U,B);
rawSeconds = event_total_length(A);     % 4
coveredSeconds = event_total_length(U); % 3
sharedSeconds = event_total_length(I);  % 1
```

若问题是“每个事件有无重叠”，应用 event_has_overlap(A,B) 保留两个命中。若问题是“类别相同且时间相交”，先隔离人、试次及类别，再做时间交集。直接给两列交集函数传类别列不构成类别连接。

## 3　时间对齐与转换

|实际签名|源码|行为与限制|
|---|---|---|
|`all_data = align_streams(time_base,streams,varargin)`|M/cont:46–81、89–153|目标时间列和流 cell，输出只含各数值列。基于 timeseries/resample。默认按整数性猜 zoh 或 linear，InterpMethod 可传单一方法或逐流 cell。ForceZero 会分别减去各自起点，丢失原始相对偏移。少于两行直接 continue，列游标未前进，后续列可能错位|
|`varargout = align_cstreams(varargin)`|M/cstream:1–13|第一流原样返回，后续两列先转事件，再按第一流时间采样；其他宽度直接按事件处理|
|`tmp = cevent2cstreamtb(cev,tb)`、`log = mark_ranges(timecol,ranges)`|M/cevent:1–9、M:1–11|未命中填 0，按 unique 类别顺序覆盖。mark_ranges 取前 10 个时间值的差分众数，末端减一个间隔，容差 0.0001。存在事件时短网格可能越界|
|`res = cevent2cstream(cevent,start_time,interval,default,end_time)`|M/cevent:24–32、ruj_cevent2cstream.m:1、29–56|默认结束为末事件末端，默认值 0。辅助文件首函数名与文件名不同，间隙分支显式填 0。非零 default 不应假定覆盖所有空档|
|`resampled_cont = cont_resample(cont,sampling_rate)`|M/cont:7–11|以 1/sampling_rate 为步长，调用 cont2ts、resample、ts2cont。cont2ts 的实际解析位置 Unknown|
|`newCont = cont_time_shift(cont,offset)`、`newCstream = cstream_time_shift(cstream,offset)`|M/cont:9、M/cstream:16–24|保留时间列，按首个间隔取整移动第 2 列，空位补 0。offset=0 未进入正负分支，值列保持初始化零。多列与无偏移输入不宜直接使用|
|`filtered_cont = cont_butterworth_lowpass(cont,cutoff_freq,sampling_rate,filter_order)`|M/cont:6–12|默认六阶，butter 与 filtfilt 处理第 2 列以后。依赖 Signal Processing Toolbox 的可用性，短块、缺值和不等间隔需验证|
|`cont_added = cont_add(varargin)`|M/cont:19–22|横拼后按偶数列相加，仅取第一个时间列。只适用于已对齐的双列数据，不检查时间相等|
|`cevent_data = cont2cevent(var_data,bins,max_gap)`|M/cont:13–27|第 2 列计算通过的阈值数，再转事件。max_gap 未传给下游。A1203 用于色阶|
|`[res,sample_rate] = cstream2cevent(cstream,sample_rate,include_zero)`|M/cstream:34–81|默认间隔取差分众数，间隔大于两倍或类别改变时断段，默认去 0 和 NaN。末段采用最后 gap。A680 实际使用|
|`cevent = event2cevent(event)`|M/event:7–8|第 3 列强制设 1。已有类别会被覆盖，A683 调用|

**Inferred** 分析用对齐只能发生在独立副本上。若预计输入为单列连续量和类别流，且每块时间有序、每流至少两行，可用 `Z = align_streams(t,{X,C},'InterpMethod',{'linear','zoh'})`，另保留时间列 t。先界定共同范围与允许缺口，避免跨试次插值。禁止以对齐输出回写原始时间轴。

## 4　聚合与描述统计

|实际签名|源码|统计含义和限制|
|---|---|---|
|`e_num = event_number(event)`、`t_len = event_total_length(events)`|M/event:5、6–8|行数与逐行时长和。后者空返回 0，不去重|
|`dur = event_average_dur(cevent)`、`p = event_proportion(event,scope)`|S/event:5–8、14–15|前者空返回 NaN；后者裁剪后直接时长和除窗口长度，重叠会重复计数，未防零分母|
|`result = cont_mean(data)`|S/cont:5–6|mean(data(:,2:end),'omitnan')，按样本非按秒加权。未指定维度，单行多通道需核对结果形状|
|`results = cont_cal_stats(chunks,input)`|S/cont:66–117、120–132|空块替换为两列 NaN；mean 为合并样本均值，individual_mean 为各块均值，mean_mean 为块均值的均值。另有 std、median、极值、nonnan 和 histogram。混合列宽可能拼接失败|
|`results = cevent_cal_stats(chunks,input)`|S/cevent:94–132、167–260、355–375|可按最短时长过滤，分总体、块与类别输出计数与时长。可提供 individual_range_dur，部分分支会再读取试次。227–240 的 trial_var_name 分支仍引用 trial_indices，需验证|
|`matrix = cevent_transition_matrix(cevent,max_gap,category_num,diagonal_case)`|S/cevent:55–76|按相邻行并检查间隔，默认 Inf、最大类别、排除同类。输出计数矩阵，类别用作正整数索引。分人和试次计算，避免虚假跨界转移|
|`results = cstream_cal_stats(chunks,input,is_temporal_only,is_cal_cevent_stats)`|S/cstream:70–83、102–157、202–230|prop 按大于 0 的样本计数，prop_by_cat 在所选类别内归一。可选时序概率和事件统计。采样不均时不能直接解释为时间占比|

**Inferred · 最小统计集**　先提供有效样本数、缺失率、均值、事件数、平均时长、并集覆盖秒数。明确分组、有效窗口及权重。例如 1 个值为 0 的块与 9 个值均为 10 的块，合并均值为 9，等块均值为 5。二者都不能自动解释为等受试者均值。以上源码能支撑描述统计，未据此确认统一的推断统计接口、独立性假设或多重比较方案。

**Unknown** 本机实际版本优先级、可选工具箱、边界输入的运行表现及所有间接依赖。首版推荐集合和待测条件见 [07](07_matlab_extension_design.md)。
