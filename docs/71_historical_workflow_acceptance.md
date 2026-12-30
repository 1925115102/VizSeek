# 71 · 历史研究工作流验收

沿用文档 42 的 A–K 及 H 源码编号。证据分为 UI（真实控件回调）、API（合成集成测试）和代理（共享局部能力）。没有读入真实语料、影像或行为文件。代理值只检验结构，不代表相应历史实验的复现值。未定义的科学目标没有数值金标准。

|族与结论|研究问题、输入|操作与设置|预期 → 实测|来源、人工决策与限制|
|---|---|---|---|---|
|A 需辅助功能 H1|话语与注视是否指向同一对象，需带词元 ID 的话语和注意区间|Match temporal 同 Code、overlap，按对象 Group 后 countRows|标准化代理 X/Y 应三对 → verifyAcceptance 的 Pairs 为三行，第 2 对追至 X2/Y2。未算原话语频率|左右行可查。分词、同义词、重复话语定义与词元至原句映射须外部提供|
|B 需辅助功能 H2|词汇共现，需语句键及长词表两份|Match key 同语句，Filter 排除自配对，Group 词对计数|应按方向产生词对。仅验证 key 连接控件与重复键报告，未得到词对矩阵|能查两侧。须指定方向、词典版本、自配对、重复词和展开上限|
|C 超出范围 H6–7|由注释区间定位音视频|Slice relative，onset 后 0–3 秒|verifyTemporal/naming 预期和实际均 3 个请求。无媒体产物|可查窗口与锚点。录制起点、帧路径、转录偏移和导出需宿主确认|
|D UI 完整支持约定示例 H12–13|Behavior 中相邻间隔与同类间隔|按 onset 做 Sequence gap，或先 Filter Code=1。另 transition 后筛 1→1|verifyTemporal/behavior 预期和实际依次为 [0.5,1] 秒、2 秒、空集。试次 2 不跨接|Current/Next。先筛和后筛回答不同问题。历史分箱须确认端点|
|E 有条件支持 H17|Behavior 各类时间预算、频数|Mutate duration，Group Code，sum Duration 和 countRows|verifyAcceptance 预期与实测 Code 1、2 分别 3、0.5 秒及 3、1 次|成员和贡献可查。示例单主体跨试次汇总。每分钟分母、未出现类别网格、重叠互斥性需另给|
|F 需确认科学定义 H19–20、46–48|命名后目标注视，Observation / Anchor|relative clip [0,3)，覆盖 0–8，裁后算时长，按窗统计，registry 左连接，ifelse 明确补零|verifyTemporal 窗口实测与预期 [2,1.5,NaN] 秒，确认空窗后 [2,1.5,0]。testCompletion 实测计数 [2,1,0]|事件 2 被复用。查 Membership 与 Anchor。覆盖未知不可补零，需决定目标映射及等事件或等主体权重|
|G 需辅助功能 H21|页内跨模态向量，需页窗、对象 ID、预制特征|Slice event、Match 对象、Group 页与对象|预期页级向量。只验证 event 模式及对象匹配，未生成图像或语义向量|可查页关联，无法回溯像素。掩膜、热图重采样、嵌入版本、相似度需单独定义|
|H UI 完整支持约定示例 H25–27|ParentNaming 和 ChildEye 中已看与首次响应|Sequence next，末端 12 或下次起点减 0.1，left 同类 coversOnset 与 startsWithin first，按起点连接，筛选并求 proportion|verifyTemporal/naming 预期与实测已有 1、合格 2、延迟 0.4 秒、1 秒内 1/2。0.3 分支 [0,0]|左右状态、候选和统计贡献可查。起点只在示例唯一。须确认截断、覆盖和阈值|
|I 部分支持 H31–37|长表下比较目标与竞争物|Match category target，按对象 Group，Aggregate max，必要时按明确顺序 first|应得每窗比较结果。只验证类别与汇总组件，未执行动态多对象排名|可追选择的配对。宽转长、并列最大处理、可见面积分母待定|
|J 需确认科学定义 H38–45|同对象共同注意，Left / Right|temporal overlap 同类，Filter、Mutate 毫秒、Aggregate sum|testJointAttentionJ 预期与实测两对之和 3000 ms，第二对左 1 右 2。API|查两侧及复用。不能解释成并集。H40 和 H44 的角色、脸部优先级、手持阈值尚未统一|
|K 部分支持 H51|跨实验行为和词汇表|Match key SubjectID 与 Who，full、oneToOne、report|testVocabularyK 预期与实测右列 [55,11,NaN,NaN,65]，报告基数冲突，第五行仅右 4。API|父成员与缺侧可查。需跨实验身份表、版本和冲突策略，无写回|

可复核入口为 extensions/data_workbench/verification 下 verifyTemporal.m、verifyAcceptance.m 和 tests/testProductAcceptance.m。H 的操作见 [74](74_manual_researcher_acceptance_guide.md)。A、B、C、G、I 没有端到端历史验收，J、K 未作完整控件链复演。不能按注册模式数量推导研究工作流覆盖率。
