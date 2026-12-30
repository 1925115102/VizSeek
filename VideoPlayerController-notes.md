# VizSeek 播放器恢复记录

在 MATLAB 中将当前文件夹切换到 VizSeek 根目录，运行以下命令。关闭此前报错的应用实例后重新运行。实际选择受试者需要实验室的 multi-lib、配置和数据访问权限。

    which VideoPlayerController -all
    test_VideoPlayerController
    vis_tool

打开应用后先选择有效受试者，再进入 Video Playback 的 VideoRender 页加载视频。initializeSubject 在取得试次和提取范围后才调用 startupVideo。单独打开窗口不能证明数据接口工作正常。

## 调用点和接口

扫描项目文件树、Git 历史文件名、工程清单、文本和七个 mlapp 包中的 matlab/document.xml。行号来自当前包内 MATLAB 文本。六个历史版本无 PlayerCtl、VideoPlayerController 或 VideoReader 引用。历史文件名没有独立控制器。未逆向已编译 exe。当前 HTML 分支默认关闭，使用 uihtml 与 JavaScript 消息，不能提供 MATLAB 类和事件。1442 附近的 playTimer 驱动数据帧移动，缺少解码和音频。未更改应用或打包工程，旧 exe 不会自动获得修复。

- 170 声明 PlayerCtl VideoPlayerController。299–330 构造器接收 H 结构体，返回 handle。Axes 显示图像，Image 可以为空。BtnOpenVid、BtnOpenAud、BtnPlay、BtnStop 绑定 ButtonPushedFcn。Slider 绑定 ValueChangingFcn 和 ValueChangedFcn。LblTime 显示片段时间。ChkUseExt、ChkMuteVid、ChkScale480 绑定 ValueChangedFcn。原按钮回调为空，时间条回调内容已注释。
- 317–320 调用 setScale480p(true)、setMuteVideo(false)、setDefaultVideoFolder(path)、setDefaultAudioFolder(path)。默认目录仅用于文件选择。
- 324、327、330 注册 Loaded、TimeChanged、StateChanged。标准事件参数为源对象和事件数据，应用只读源对象。335–379 的监听器在 Loaded 时调用 setSegmentByFrames(first_frame + onset - 1, first_frame + offset - 1) 和 seek(0)，在 TimeChanged 时读取 CurrentTime，四舍五入到 0.1 秒后加 begin_time，在 StateChanged 时读取 IsPlaying 控制帧图 I/O。应用用 syncLock 避免回写递归。
- 569、574 从数据时间反向调用 seek(time - begin_time)。577–578 和时间回调注释引用 Duration、SegmentStart。1860–1861 切离视频时检查 IsPlaying 并调用 pause()。以上方法除构造器均无返回值。
- 补充公开方法 loadVideo(file)、loadAudio(file)、play()、stop()、stepFrames(signedCount)、delete() 和只读 CurrentFrame 便于测试。应用原有前后移动仍由应用自己的数据逻辑驱动。未加载时 seek 不操作。重复初始化同一坐标轴或销毁坐标轴时释放定时器和音频。

## 推断与限制

按固定帧率、从 1 开始的全文件帧号、包含首尾帧处理。SegmentStart=(first-1)/fps，Duration=(last-first+1)/fps，CurrentTime 和 seek 为片段相对秒。帧号裁到文件范围，时间裁到片段范围，结束保留末帧，再播放从头开始，停止回到片段起点。TimeBar 保留应用设置的绝对帧范围。连续拖动时也会重新定位音频。480p 只对更高画面使用最近邻缩小，不降低解码开销。

应用把片段零点映射为 begin_time。若提取起点并非试次起点、视频已裁剪、时钟有漂移或帧率可变，需要用实验室已知时间标记校准。控制器未获得 subject_id 或时间标定表，无法判断偏差。缺失或无效的 extract_range.txt 可能导致非有限帧号。应用自己的 syncLock 在数据回调异常时可能未复位。未改动这些逻辑。

使用 MATLAB 自带 VideoReader、timer、audioread、audioinfo、audioplayer 和 UI 组件。测试另用 VideoWriter、audiowrite。控制器不要求额外工具箱。视频和内嵌音频取决于操作系统编解码器和音频设备。外部音频假定与完整视频同零点，加载后优先替代内嵌音轨，静音框只控制内嵌音轨。没有可读音轨时可静音播放。音频一次读取剩余片段前两个声道，长片段可能耗内存。视频按经过时间索引读取，定时器约 30 ms，繁忙时跳帧，未做硬件时钟漂移补偿。

应用另依赖 multi-lib。直接调用包括 cIDs、get_experiment_dir、get_subject_dir、get_subject_info、get_age_at_exp、get_num_obj、get_object_label、get_trial_times、get_extract_range、time2frame_num、frame_num2time、get_data_type、get_variable_by_trial_cat、event_extract_ranges、event2cevent、cont2cevent、cstream2cevent、set_colors。工程清单还列出间接依赖。未核实整个实验室库的工具箱要求。

## 验证

R2024b Update 10 两次启动与合成测试通过。第二次从桌面项目根目录加载，显式加入 multi-lib 的 data-access 和 data-analysis/manip，which 成功解析 get_subject_dir 与 time2frame_num。默认启动的 R2023b 和 R2024b 批处理长期无日志，已停止。成功测试使用临时启动目录跳过用户 startup.m，未修改用户配置。正常启动延迟原因未确认。

脚本生成 20 帧 10 fps AVI 和 WAV，测试帧像素、缩放、片段、越界、步进、时间条、播放暂停、停止、自然结束、事件、外部音频选择、重复构造与关闭清理。未验证真实音频输出、唇音同步、手动文件选择、真实数据跨模态联动、长视频或打包部署。未使用参与者媒体。

原始 vis_tool.mlapp SHA-256 在部署前后均为 0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207。只新增文件，未覆盖原文件。
