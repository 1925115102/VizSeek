# 01　VizSeek 功能与交互清单

**Verified** 表示已核对可执行源码或静态绑定，不表示运行通过。**Inferred** 表示从控制流推导的影响或设计意图。**Unknown** 表示需要环境或数据验证。未另标注的实现描述均为 Verified。三篇均只做静态分析，未启动 MATLAB、打开实验数据或修改程序。

A 指根目录 `vis_tool.mlapp` 包的 `matlab/document.xml` 内 MATLAB 文本，从 `classdef` 起按 1 编号，含注释与空行，非 App Designer 可编辑区行号。文件 SHA-256 为 `0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207`。P 指 `VideoPlayerController.m`。外部函数见 [接口索引](02_data_interface.md)，时间公式见 [同步分析](03_variables_and_time_sync.md)。

## 入口与主调用链

```mermaid
flowchart TD
  C[vis_tool] --> U[createComponents / registerApp]
  U --> S[startupFcn]
  S --> E[ExpIDInput]
  E --> L[updateSubjectList]
  E --> D[loadDictionaryWindow]
  L --> I[ID 或 Folder 列表]
  I --> B[SubjectIDInputValueChanged]
  S -->|直接输入| B
  B --> J[initializeSubject]
  J --> V[startupVideo]
  B --> F[信息 / JPG / 变量目录 / 重置选择]
  F --> W[三个变量列表]
  W --> T[updateSelectedVariables]
  T --> G[当前值 / General / Range / Line]
  V --> H[Loaded / TimeChanged / StateChanged]
  H -->|时间变化| Q[updateDataViaTime]
  X[General 或 Zoom 点击] --> Q
  Q -->|未锁定| K[PlayerCtl.seek]
  K --> H
  Q --> R[标签 / 帧图 / 指针 / 当前值 / 局部图]
  M[十个步进按钮] --> N[move]
  N --> R
```

箭头包含用户触发的下一步。A2551–2564 构造、注册并运行 startupFcn，A1878–1897、2543 创建 1920×980 固定布局后显示。A1463–1490 仅设初值，不自动选实验或加载视频。A2568–2572 删除主窗，P35–44、150–172 通过轴销毁事件清理播放器。字典窗单独创建，主窗删除逻辑未跟踪它。

## 操作与回调行为

下表与末尾逐控件索引配套。静态回调的精确名称、注册行和定义行见索引。

|入口|实际行为与限制|源码|
|---|---|---|
|ExpIDInput|写 exp_id，先生成 ID / Folder 两个平行列表，再弹出字典。异常写 Message，未自动选受试者或清旧视图|A1494–1504、468–486|
|字典窗|按对象数构建六列网格，panel 底色按编号，图片缺失显示 No Image，标签按亮度切黑白，额外加入 n+1 的 face。无标签时跳过网格。另有空 uilabel|A211–296 loadDictionaryWindow|
|SubjectIDsListBox、SubjectFoldersListBox|对显示文本 strcmp 查索引，写 SubjectIDInput，再显式调用其回调。多个同名条目可能产生非标量（Inferred）|A1506–1532|
|SubjectIDInput|可直接输入。取全部有效试次首尾、首末帧、TimeBar 限制和提取范围，启动播放器，再更新信息、帧图、时间、指针、变量目录，清选择，初始化常用项、概览、值、局部图与 timer。没有反查并设置 exp_id|A1534–1573、189–207|
|SubjectInfoTextArea / Frame|显示日期、Kid ID、月龄、首尾跨度。cam01 和 cam02 按同一帧号取 JPG，exp_id=351 才赋值 camxx 为 cam04。未看到图片存在性检查或其他实验清空 camxx|A488–501、595–607|
|SubjectVariablesListBox|选择 derived 中的 MAT 基名，清列表当前选择后切换该变量是否加入|A503–521、1591–1604|
|CommonVariablesListBox|同一切换逻辑。八个硬编码候选分别是儿童/家长注视、双方左右手持物、命名与话语，完整拼写见 A1554–1561。未预检是否存在|A1606–1619|
|SelectedVariablesListBox|同样按名称切换。已选时按相同索引移除名称、原始和编码数据。空列表用 No variables selected 占位，未见专门拦截|A1575–1589、642–700|
|三个列表共有后续|添加时按试次读取，空值或读取异常写消息并返回；类型编码、重建连续变量索引，之后依次刷新值、概览、局部、折线。编码前已写入名称和原始值，失败可能使并行数组失配（Inferred）|A657–714、1575–1619|
|variableValues、MessageTextArea|前者以选取顺序显示当前值字符串，后者显示最近错误或点击坐标，不累积历史。未发现输入回写|A716–760、1154–1160、1411–1422|
|General 页 Visualization_1…4|总时间等分四行，按变量堆叠矩形，第三列类别对颜色数取模，余零用末色，宽度非正跳过。点任一轴读取 CurrentPoint，显示坐标并以 x 秒定位|A762–862、1766–1792|
|Line graph 页 Visualization_5…8|四段共享纵轴，按顺序绘 cont 第一数值列，x 轴限窗。默认下界 0，上界为各第二列最大值的最大值。无点击定位绑定|A864–949、1369–1409|
|ValueEditField5_1 / _2|同一回调读取上下界，以 update 标志重绘四行，后三行标签跟随。普通选择刷新会重新算范围，未校验上下界大小|A1754–1763、900–938|
|30 seconds / 3 seconds|同一缓存分别显示 900 与 90 点，短窗每点宽 10 列。点图按横坐标转帧再转时间。图像 HitTest 关闭以让轴接收点击|A1015–1126、1306–1349、1411–1439、1810–1824|
|Header position 三个 RadioButton|组回调比较 Text。1/2、1/3、2/3 对应模式 1、2、3，调整前后窗口占比与双指针，触发 updateRange|A1735–1750、951–1013、1129–1151、2515–2535|
|TimeBar 拖动及松开|A1622–1642 仅注释。P45–52 覆盖两个回调，拖动取事件值，松开取控件值，有视频才 scrub。未加载视频时不驱动数据|P194–198|
|CameraViewTab|进入 Video Playback 禁止 JPG 刷新。进入 Frame 暂停正在播放的视频并补刷帧。其他分支禁用帧刷新|A1846–1872|
|Load Video / Load Audio|原四个媒体按钮回调为空，startupVideo 将控件传给 P。运行时分别弹文件选择器。视频读元数据与首帧，触发 Loaded；音频经 audioinfo 检查并自动选外部音轨|A299–331、1826–1844，P35–57、75–97、174–190|
|Play / Pause、Stop|toggle 在 play 和 pause 间切换；结束后再播放从头开始。Stop 暂停并 seek(0)。未加载视频时无动作|P109–149、191–193|
|Use External、Mute Video Audio、Scale 480p|分别选择外部音轨、静音内嵌音轨、对高度超过 480 的已解码帧等比抽样。外部优先，音轨切换会重启声音。默认外部关闭、静音关闭、缩放开启|A316–320，P35–74、220–274|
|VideoRender / Html|前者由 VideoAxes 显示视频，后者为 uihtml 容器。切换内层 Tab 没有改变 backend 的绑定|A299–303、2354–2374|
|Menu、StatusDisp、Label|顶层 Menu 没有子项或处理器，两个空标签未见业务写入。没有 Dropdown、Trial 选择器、搜索输入或保存按钮|A5–120、1889–1903、2537–2543|

### 十个步进按钮

全部调用 A523–551 move，按帧加减后裁到首末帧。更新标签、可选 JPG、指针、当前值与局部图，不调用 seek。秒数仅按 30 fps 换算。

|后退控件与回调起始行|前进控件与回调起始行|步长|
|---|---|---:|
|backward30second A1645|forward30second A1726|900 帧|
|backward10second A1654|forward10second A1717|300 帧|
|backward5second A1663|forward5second A1708|150 帧|
|backward1second A1672|forward1second A1699|30 帧|
|backward1frame A1681|forward1frame A1690|1 帧|

## 状态字典

A124–183 声明，A1463–1490 初始化。未显式赋值的属性在初始化相应功能前可能为空。

|状态|意义与更新位置|
|---|---|
|exp_id、subject_list、subject_id、subject_variable_list|实验和受试者 ID 初值 0，列表初始空。A468–519、1494–1548|
|begin_time、end_time、first_frame、last_frame|起止时间及反算帧号，初始 0。A189–197|
|current_timestamp、current_frame、current_data_list|当前实验秒、当前实验帧、每变量显示文本。A523–593、716–760、1449–1455|
|selected_variable_list、selected_variable_data_list、selected_variable_data_list_encoded|按选择顺序并行保存名字、原始矩阵、色块用事件矩阵。A642–700|
|selected_cont_variable_idxs|仅以首段严格等于 cont 的变量在列表中的位置。A703–715|
|range_length、range_pointer_f1、range_pointer_f2|名义长度 30，左右裁剪帧。实际算法重新写死 30，A951–979、1249–1250|
|range_data_list、zoom_in_x、zoom_in_mode|每项 900×2 的局部时间/值缓存，指针横坐标初值 540，模式初值 1。A1015–1031、1129–1150、1231–1326|
|line_plot_y1、line_plot_y2|手动纵轴上下界，初值均 0，仅 update 路径读取。A904–908、1754–1762|
|extract_range_onset、extract_range_offset|文本解析的两个标量，A201–203、335–347 用于文件片段|
|PlayerCtl、syncLock、lastTickDs|控制器句柄、反馈锁 false、上次处理的相对秒 NaN。A316–378、568–581|
|frameViewEnabled、inVideoTab|初值均 true，分别门控 JPG 和记录视频页状态。初始化未读取当前 Tab。A173–174、369–378、1846–1872|
|useHtmlBackend、segmentOnset、segmentEnd|默认 false、0、Inf，备用路径的绝对秒。A176–178、433–460|
|playTimer、message|独立数据步进计时器、最近消息。A1442–1447、1154–1159|
|P 的 H、Reader、First、Last、Count、Clock、Epoch、Anchor、Watch|控件、解码器、片段帧界、总帧数、调度与计时、销毁监听。P1–58、75–108、199–219|
|P 的 CurrentTime、Duration、SegmentStart、IsPlaying、CurrentFrame|相对秒、片段时长、文件起点秒、播放标志、绝对文件帧。P1–13、98–149、220–245|
|P 的 VideoDir、AudioDir、VideoFile、AudioFile、Sound、Scale、Muted、External|默认目录、选中文件、音频对象和三个开关。P14–33、59–97、246–274|

## 完成度与维护边界

- **Verified · 已接通**　实验和受试者入口、字典、变量切换、三种视图、JPG、原生播放器及双向时间回调均有调用链。双向联动仅覆盖部分操作。
- **Verified · 未接通**　Menu、空静态按钮和滑块回调如上。A385–465 HTML 分支包含 JS load/play/pause/seek/mute/segment、timeupdate、ended 和 DataChangedFcn，但 loadHtmlVideoWithSegment 无主流程调用，ended 无后续处理。**Unknown** 双向消息在目标 MATLAB 中能否工作。
- **Inferred · 可能遗留**　A1794–1807 playButtonValueChanged 引用未声明的 playButton，未注册。A1442–1447 setupTimer 实际周期 0.5 秒，每次前进一帧，A1566 每次选受试者重建，A2568 未显式释放。它与 P 的视频时钟相互独立。A1211–1229 outputDataTxt 写固定路径，A1353–1367 createNodes 建树，两者未见调用。没有证据说明已正式废弃。
- **Inferred · 状态残留**　A1549–1566 未重置 lastTickDs、range_data_list 或重绘 Line；A1047–1049 无变量时只清 30 秒图。换人后可能仍看到旧折线或短窗。A198 重设模式但未同步单选按钮。A1154 消息仅保留最后一条。
- **Unknown**　不同分辨率下固定指针坐标、异常后的状态恢复、外部依赖版本与完整用户流程未经本阶段运行验证。

## 附录 · 全部 116 个声明式 UI 组件

按 A5–120 声明顺序逐项对照 A1878–2544 的 createComponents。末列括号为注册行 → 定义行。空白表示无静态 createCallbackFcn，仍可能由父组或 P 接管。时间标签后缀 1/2 表示窗口首尾，Value 标签显示纵轴界。指针资源见 A1954、1959、1964、2150、2177。动态字典控件见 A212–294，视频 image 见 P220–241。

|声明行|组件|类型|父组件|创建行|静态回调|
|---:|---|---|---|---:|---|
|5|UIFigure|Figure|—|1884||
|6|Menu|Menu|UIFigure|1890||
|7|StatusDisp|Label|UIFigure|2538||
|8|HeaderpositionButtonGroup|ButtonGroup|UIFigure|2515|SelectionChangedFcn → HeaderpositionButtonGroupSelectionChanged (2517 → 1735)|
|9|HeaderPositionButton_2_3|RadioButton|HeaderpositionButtonGroup|2533||
|10|HeaderPositionButton_1_3|RadioButton|HeaderpositionButtonGroup|2528||
|11|HeaderPositionButton_1_2|RadioButton|HeaderpositionButtonGroup|2522||
|12|ExperimentPanel|Panel|UIFigure|2472||
|13|SubjectFoldersListBox|ListBox|ExperimentPanel|2508|ValueChangedFcn → SubjectFoldersListBoxValueChanged (2510 → 1520)|
|14|SubjectFoldersListBoxLabel|Label|ExperimentPanel|2502||
|15|SubjectIDsListBox|ListBox|ExperimentPanel|2495|ValueChangedFcn → SubjectIDsListBoxValueChanged (2497 → 1506)|
|16|SubjectIDsListBoxLabel|Label|ExperimentPanel|2489||
|17|ExpIDInput|NumericEditField|ExperimentPanel|2484|ValueChangedFcn → ExpIDInputValueChanged (2485 → 1494)|
|18|ExpIDEditFieldLabel|Label|ExperimentPanel|2478||
|19|VariablesPanel|Panel|UIFigure|2428||
|20|variableValues|ListBox|VariablesPanel|2466||
|21|ValuesLabel|Label|VariablesPanel|2460||
|22|SelectedVariablesListBox|ListBox|VariablesPanel|2453|ValueChangedFcn → SelectedVariablesListBoxValueChanged (2455 → 1575)|
|23|SelectedVariablesListBoxLabel|Label|VariablesPanel|2447||
|24|CommonVariablesListBox|ListBox|VariablesPanel|2440|ValueChangedFcn → CommonVariablesListBoxValueChanged (2442 → 1606)|
|25|CommonVariablesLabel|Label|VariablesPanel|2434||
|26|SubjectPanel|Panel|UIFigure|2387||
|27|SubjectVariablesListBox|ListBox|SubjectPanel|2421|ValueChangedFcn → SubjectVariablesListBoxValueChanged (2423 → 1591)|
|28|SubjectVariablesListBoxLabel|Label|SubjectPanel|2415||
|29|SubjectInfoTextArea|TextArea|SubjectPanel|2411||
|30|SubjectInfoTextAreaLabel|Label|SubjectPanel|2405||
|31|SubjectIDInput|NumericEditField|SubjectPanel|2399|ValueChangedFcn → SubjectIDInputValueChanged (2401 → 1534)|
|32|inputsubjectidLabel|Label|SubjectPanel|2393||
|33|MessageTextArea|TextArea|UIFigure|2383||
|34|MessageTextAreaLabel|Label|UIFigure|2377||
|35|CameraViewPanel|Panel|UIFigure|2280||
|36|CameraViewTab|TabGroup|CameraViewPanel|2286|SelectionChangedFcn → CameraViewTabSelectionChanged (2287 → 1846)|
|37|FrameTab|Tab|CameraViewTab|2291||
|38|camxx|Image|FrameTab|2303||
|39|cam02|Image|FrameTab|2299||
|40|cam01|Image|FrameTab|2295||
|41|VideoPlaybackTab|Tab|CameraViewTab|2307||
|42|VideoSourceTab|TabGroup|VideoPlaybackTab|2355||
|43|VideoRenderTab|Tab|VideoSourceTab|2359||
|44|VideoAxes|UIAxes|VideoRenderTab|2363||
|45|HtmlTab|Tab|VideoSourceTab|2369||
|46|VideoHtml|HTML|HtmlTab|2373||
|47|Scale480pCheckBox|CheckBox|VideoPlaybackTab|2350||
|48|MuteVideoAudioCheckBox|CheckBox|VideoPlaybackTab|2345||
|49|UseExternalCheckBox|CheckBox|VideoPlaybackTab|2340||
|50|TimeLabel|Label|VideoPlaybackTab|2335||
|51|StopButton|Button|VideoPlaybackTab|2329|ButtonPushedFcn → StopButtonPushed (2330 → 1841)|
|52|PlayPauseButton|Button|VideoPlaybackTab|2323|ButtonPushedFcn → PlayPauseButtonPushed (2324 → 1836)|
|53|LoadAudioButton|Button|VideoPlaybackTab|2317|ButtonPushedFcn → LoadAudioButtonPushed (2318 → 1831)|
|54|LoadVideoButton|Button|VideoPlaybackTab|2311|ButtonPushedFcn → LoadVideoButtonPushed (2312 → 1826)|
|55|VisualizationPanel|Panel|UIFigure|1894||
|56|backward30second|Button|VisualizationPanel|2274|ButtonPushedFcn → backward30secondButtonPushed (2275 → 1645)|
|57|backward10second|Button|VisualizationPanel|2268|ButtonPushedFcn → backward10secondButtonPushed (2269 → 1654)|
|58|backward5second|Button|VisualizationPanel|2262|ButtonPushedFcn → backward5secondButtonPushed (2263 → 1663)|
|59|backward1second|Button|VisualizationPanel|2256|ButtonPushedFcn → backward1secondButtonPushed (2257 → 1672)|
|60|backward1frame|Button|VisualizationPanel|2250|ButtonPushedFcn → backward1frameButtonPushed (2251 → 1681)|
|61|forward1frame|Button|VisualizationPanel|2244|ButtonPushedFcn → forward1frameButtonPushed (2245 → 1690)|
|62|forward1second|Button|VisualizationPanel|2238|ButtonPushedFcn → forward1secondButtonPushed (2239 → 1699)|
|63|forward5second|Button|VisualizationPanel|2232|ButtonPushedFcn → forward5secondButtonPushed (2233 → 1708)|
|64|forward10second|Button|VisualizationPanel|2226|ButtonPushedFcn → forward10secondButtonPushed (2227 → 1717)|
|65|forward30second|Button|VisualizationPanel|2220|ButtonPushedFcn → forward30secondButtonPushed (2221 → 1726)|
|66|currentTimeValue|Label|VisualizationPanel|2214||
|67|currentTimeLabel|Label|VisualizationPanel|2209||
|68|currentFrameValue|Label|VisualizationPanel|2203||
|69|currentFrameLabel|Label|VisualizationPanel|2198||
|70|TimeBar|Slider|VisualizationPanel|2190|ValueChangedFcn → TimeBarValueChanged (2193 → 1635)<br>ValueChangingFcn → TimeBarValueChanging (2194 → 1622)|
|71|TabGroup|TabGroup|VisualizationPanel|2130||
|72|window_30|Tab|TabGroup|2136||
|73|time_2_30|Label|window_30|2158||
|74|time_1_30|Label|window_30|2153||
|75|ZoomInPointer_30|Image|window_30|2148||
|76|ZoomInPlot_30|UIAxes|window_30|2141|ButtonDownFcn → ZoomInPlot_30ButtonDown (2144 → 1810)|
|77|window_3|Tab|TabGroup|2163||
|78|time_2_3|Label|window_3|2185||
|79|time_1_3|Label|window_3|2180||
|80|ZoomInPointer_3|Image|window_3|2175||
|81|ZoomInPlot_3|UIAxes|window_3|2168|ButtonDownFcn → ZoomInPlot_3ButtonDown (2171 → 1818)|
|82|VisTabGroup|TabGroup|VisualizationPanel|1906||
|83|GeneralVisTab|Tab|VisTabGroup|1911||
|84|timeLabel1_1|Label|GeneralVisTab|2002||
|85|timeLabel1_2|Label|GeneralVisTab|1997||
|86|timeLabel2_1|Label|GeneralVisTab|1992||
|87|timeLabel2_2|Label|GeneralVisTab|1987||
|88|timeLabel3_1|Label|GeneralVisTab|1982||
|89|timeLabel3_2|Label|GeneralVisTab|1977||
|90|timeLabel4_1|Label|GeneralVisTab|1972||
|91|timeLabel4_2|Label|GeneralVisTab|1967||
|92|rangePointer_1|Image|GeneralVisTab|1962||
|93|rangePointer_2|Image|GeneralVisTab|1957||
|94|currentPointer|Image|GeneralVisTab|1952||
|95|Visualization_1|UIAxes|GeneralVisTab|1943|ButtonDownFcn → Visualization_1ButtonDown (1948 → 1766)|
|96|Visualization_2|UIAxes|GeneralVisTab|1934|ButtonDownFcn → Visualization_2ButtonDown (1939 → 1773)|
|97|Visualization_3|UIAxes|GeneralVisTab|1925|ButtonDownFcn → Visualization_3ButtonDown (1930 → 1780)|
|98|Visualization_4|UIAxes|GeneralVisTab|1916|ButtonDownFcn → Visualization_4ButtonDown (1921 → 1787)|
|99|LinegraphTab|Tab|VisTabGroup|2007||
|100|ValueLabel8_1|Label|LinegraphTab|2124||
|101|ValueLabel8_2|Label|LinegraphTab|2118||
|102|ValueLabel7_1|Label|LinegraphTab|2112||
|103|ValueLabel7_2|Label|LinegraphTab|2106||
|104|ValueLabel6_1|Label|LinegraphTab|2100||
|105|ValueLabel6_2|Label|LinegraphTab|2094||
|106|ValueEditField5_1|NumericEditField|LinegraphTab|2089|ValueChangedFcn → ValueEditField5ValueChanged (2090 → 1754)|
|107|ValueEditField5_2|NumericEditField|LinegraphTab|2084|ValueChangedFcn → ValueEditField5ValueChanged (2085 → 1754)|
|108|timeLabel5_1|Label|LinegraphTab|2079||
|109|timeLabel5_2|Label|LinegraphTab|2074||
|110|timeLabel6_1|Label|LinegraphTab|2069||
|111|timeLabel6_2|Label|LinegraphTab|2064||
|112|timeLabel7_1|Label|LinegraphTab|2059||
|113|timeLabel7_2|Label|LinegraphTab|2054||
|114|timeLabel8_1|Label|LinegraphTab|2049||
|115|timeLabel8_2|Label|LinegraphTab|2044||
|116|Visualization_5|UIAxes|LinegraphTab|2036||
|117|Visualization_6|UIAxes|LinegraphTab|2028||
|118|Visualization_7|UIAxes|LinegraphTab|2020||
|119|Visualization_8|UIAxes|LinegraphTab|2012||
|120|Label|Label|VisualizationPanel|1900||
