# 74 · 研究人员手工验收单

**待真人执行。** 已完成程序调用真实控件的自动验证，尚无人工作答或计时。请主持人预先把 extensions/data_workbench 加入 MATLAB 路径，按各任务指定的启动方式打开独立合成窗口。参与者只使用界面。每次在 Operations 选输入、Operation、Mode，核对 Command preview，填写不同的 Output name，点 Execute。每步检查 Table、Diagnostics、Provenance 后再继续。需要修改用 Revise，不覆盖旧结果。

## 1 · 哪些行为至少持续半秒

主持人打开 launchDataWorkbench()。选 18 行 ChildEye。Mutate → duration，列名 Duration，输出 Timed。Filter → where，Duration 选 ge，阈值 0.5，输出 Half。核对 12 行保留、6 行拒绝，等于 0.5 的要保留。查看 Half 第 1 行的来源应为 ChildEye 第 3 行，经 Timed 可看原起止。回原表仍有 18 行才通过。阈值边界错误、原表改变或来源不符即失败。

## 2 · 每人等权和每条记录等权是否相同

新开 launchDataWorkbench('units')。选 UnitEvents，Aggregate → summary，方法 proportion，列 Value，Denominator 选 valid，列名 P，输出 Overall。回 UnitEvents，Group → by 移除默认键，只加入 SubjectID，Missing 选 error，输出 Persons。对 Persons 重复上述统计得到 Rates，再对 Rates 的 P 做 mean。应见 Overall 为 0.25，两人分别为 0、1，最终为 0.5。Analysis 查有效事件 4、缺失 1、最后分母 2。Provenance 查看两人再追事件，第五条缺失不贡献有效分母。两种权重都能解释才通过，缺失被计作零或两次分母相同即失败。

## 3 · 调整阈值能否保留两版

沿用任务 1。Half 后 Undo，输入应回 Timed。Redo 后确认仍 12 行且 History 未新增成功操作。再 Undo，改为 0.3，命名 Loose 后执行。两版分别 12、15 行，Diagnostics 拒绝 6、3 行。History 中旧分支可查，Redo 不再沿旧路径前进。分别打开 Provenance 对照同一 Timed 和各自不同的阈值。能找回两版才通过，覆盖、错误恢复或无故重算即失败。

## 4 · 命名后首次注视

主持人打开 launchDataWorkbench('temporal')。只对这个合成数据假设全程有观测，同 Code 表示同对象。

1. ParentNaming 做 Sequence → next，按 onset，Columns 选 OnsetSec，新列 NextOn。Mutate → subtract 用 NextOn 减 0.1 得 Cut。再用 ifelse 在 NextOn ismissing 时填 12，否则取列 Cut，列名 Stop。输出 Limits，核对 5.9、9.9、12。
2. Limits 和 ChildEye 做 Match → temporal，Join 选 left。启用两侧 SubjectID 键、同 Code、Coverage true，左时间用 OnsetSec、Stop，右用原起止。关系 coversOnset，输出 Already。Revise 改为 startsWithin、first、按 OnsetSec，输出 Response。Analysis → Anchors 候选应为 0、2、0。
3. 对 Response 用 subtract 从 R_OnsetSec 减 L_OnsetSec 得 Latency，输出 Lags。Lags 和 Already 用 Match → key，以两侧 L_OnsetSec 连接。Filter 保留 R_MatchStatus 等于 observedEmpty。该例起点唯一。
4. Mutate → ifelse 建 Hit，L_Latency range [0,1] 且 L_MatchStatus 等于 matched 时 1，否则 0。Aggregate → proportion，Hit 按 rows。应排除已看的一次，其余两次延迟分别 0.4 秒和无响应，Hit 为 1、0，比率 0.5。沿 Provenance 查看第二次命名和 6.4 秒注视。上述均满足才通过。若丢失未响应、误选第二候选或无法区分已看即失败。

## 5 · 汇总值由哪些原始事件产生

新开 temporal，选 Behavior。Mutate → duration 建 Duration，Group → by 仅选 Code。Aggregate → summary 设置 sum Duration 为 Seconds，再点 + Add 加 countRows 为 N。两组应为 3 秒 3 次、0.5 秒 1 次。Analysis 核对成员数，Provenance 选第一行和 Seconds，贡献应均为真，依次点成员及 Follow，Back 返回。Code 1 来自原表 1、3、4 行，起点 0、3、10 秒，最后一条属试次 2。Step details 可查参数。原表不变且能逐项解释才通过，缺成员或身份不符即失败。

|任务|通过 / 失败 / 未完成|耗时|困惑控件|意外行为|科学解释疑问|改进建议|
|---|---|---|---|---|---|---|
|1|||||||
|2|||||||
|3|||||||
|4|||||||
|5|||||||

记录人 ______ 日期 ______ MATLAB 版本及窗口大小 ______ 需要主持人提示的步骤 ______
