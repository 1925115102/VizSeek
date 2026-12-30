# 82 · Sprint 7.6B 验证报告

**本轮交回开发者试用。** MATLAB R2024b，原生独立工作台，数据均为合成示例。验证分为 121 个自动化测试、原 8 套 UI 回调验证与新增 1 套 UI 回调验证。没有进行新版真人验收，也没有开始 Event-based Alignment 或 Sprint 8。

## 基线与回归

修改前在 Documents/Codex/viz76b/backup 备份完整扩展并逐项核对 SHA-256。修改前与 7.6A 最终清单相符。[基线](ui76b/base.csv) 与 [最终清单](ui76b/final.csv) 覆盖整个扩展、vis_tool.mlapp、VideoPlayerController.m。后两项散列一致。multi-lib 未改动，未计算全库散列。未改变实验室读取、原始界面、视频和同步，也没有修改分析引擎、注册表及 private 计算函数。

|类型|修改前|修改后|
|---|---|---|
|MATLAB runtests|[117/117](ui76b/baselineTests.csv)|[121/121](ui76b/finalTests.csv)，逐名检查原用例均保留|
|verifySummaries、verifyWorkbenchShell、verifyReversibleWorkspace、verifyEditors|[首次](ui76b/base0.log)及[未改代码复测](ui76b/baseRetry.log)|[4 套通过](ui76b/post0.log)|
|verifyInspection、verifyTemporal、verifyAcceptance|[基线](ui76b/base1.log)|[3 套通过](ui76b/post1.log)|
|verifyResearcherUI|[基线](ui76b/base2.log)|[通过](ui76b/post2.log)，[最终复测](ui76b/final.log)|
|verifyInteraction|新增|[跨步骤、双层分页与展示验证](ui76b/verified.log)|

修改前 verifyWorkbenchShell 第 79 行缩放后的宽度断言首次失败，未改代码重跑后通过。未降低断言要求，原因尚未确认。基线 verifyResearcherUI 在 DONE 后复现两条 MATLAB 自动停止运行中计时器的警告。复测在回调结束后通过 drawnow 与短暂等待处理退出事件，未见同样警告。没有证据证明具体计时器来源或此问题已永久消失。未更改产品关闭逻辑。

## 验收证据

1. **Filter**。testInteraction 检查四种集合输入、负值、小数、科学计数、重复值、非法表达式、空集合、非法分隔、数值越界和字符串列表。verifyInteraction 从 ChildEye 生成 Duration，先改第二条再回改第一条，构造 (Code 属于 [1,3,5] OR NOT (Code = 2)) AND Duration ≥ 0.5。追加和移除第四条后，其余草稿保持不变。检查原控件值、技术预览和 History 实际序列化参数，再与独立构造参数直接调用引擎所得完整表比较。验证 Undo、Redo、Revise 及新阈值分支保留。列表粘贴由一次性设置完整文本并触发回调模拟，未操作系统剪贴板。
2. **Group**。ChildEye 有 18 条，3 组各 6 条，比例均为 6/18。原始顺序、历史与三组记录行号逐项核对。验证单组、全组折叠，搜索与清除，Sequence 下一事件和 Aggregate countRows 与引擎对照一致。初次新增测试误读了隐藏的原序预览，修正为先验证分组里的 Neighbor，再切 Original Order 比较全表。
3. **缺失和规模**。2,612 条记录，两个分组键，包含缺失时为 2,501 组。第 1 组 112 条，第三页为第 101–112 行。第二组页从第 5 组开始。测试检索 target、无匹配、NaN、#2501 与 #0。exclude 时第一组的分母仍为 2,612。首轮截图中数值 NaN 转字符串导致组标题空白，已单独处理标题和搜索并增加断言。[修正后截图](ui76b/after/missing.png) 同时展示 NaN、[missing]、Yes 和 No。
4. **回归范围**。8 个算子、34 种模式、16 种统计方法继续可用，检查历史、只读 Data Audit、溯源、分支、删除保护、空表和百万行原序预览。最后的缺失键文本修正后复跑自动化测试和研究者 UI 验证，单记录标题改用单数后再跑新增交互验证。百万行原序预览未用于估算百万分组的渲染性能。

## 文件清单与理由

相对 extensions/data_workbench 共 6 个已有文件调整、5 个新增文件。

|文件|理由|
|---|---|
|launchDataWorkbench.m|接入组合页面，保留原序视图和各自分页，处理紧凑尺寸|
|+vizseekwb/parameterEditor.m|独立内联规则、组边界、删除与预览，去掉共享定位菜单|
|+vizseekwb/numberList.m（新增）|安全解析数值集合|
|+vizseekwb/groupPage.m|复用现有分组信息，支持有限的指定组集合与键值标签|
|+vizseekwb/groupDisplay.m（新增）|只读页的逻辑值、空值、缺失值和标签投影|
|+vizseekwb/groupInspector.m（新增）|组合摘要和成员、展开、搜索、双层分页|
|verification/verifyEditors.m|改为直接编辑各规则与粘贴数字列表，保留结果和恢复检查|
|verification/verifyTemporal.m|调整嵌套 Filter 与 ifelse 的控件定位，保留时间分析验证|
|verification/verifyResearcherUI.m|检查独立标题、规则、Proportion 以及同时存在的各成员表|
|tests/testInteraction.m（新增）|新增 4 个测试，覆盖语法、非法输入、显示与独立编辑|
|verification/verifyInteraction.m（新增）|真实回调、历史与直接执行对照、合成大分组和截图|

新增 docs/80、81、82 与 docs/ui76b 的修改前后截图、测试清单、运行日志及哈希清单。没有删除原自动化测试。三套已有回调验证随已移除控件更新定位。

## 复核方式和剩余限制

在扩展根目录将当前目录与 verification 加入 MATLAB 路径，运行 assertSuccess(runtests('tests'))。表中的 UI 函数各传独立的截图目录，verifyTemporal 另传 'MABCD'。具体交互见 [手工复核单](80_manual_usability_feedback_round2.md) 和 [设计说明](81_filter_rule_builder_and_group_presentation.md)。

深层条件和多组记录需要滚动。结构变化重新生成控件，滚动位置可能变化。组检索使用显示文本片段，精确定位建议 #组号。超大表的末页仍可能扫描大量成员索引。其他诊断页的原生逻辑列保留旧展示。真实粘贴手感、不同屏幕缩放和长时间连续操作仍需开发者确认。
