# 41 · 合成性能与内存测量

[benchmarkWorkbench.m](../extensions/data_workbench/benchmarkWorkbench.m) 在 Windows MATLAB R2024b Update 10 运行。固定构造确定性数据，无随机依赖。四档各 12 个用例，48 次成功、0 失败、0 跳过。原始行数、秒数、输入输出与来源字节数、历史字节数、候选数、组数、窗口数及状态见 [benchmark.csv](review65/benchmark.csv)。NaN 表示不适用。数值取最终完整基准批次，未比较不同版本性能。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
r = benchmarkWorkbench();                    % 不写文件
small = benchmarkWorkbench('',[1000 10000]);  % 只测小规模
% benchmarkWorkbench(fullfile(tempdir,'wb-bench.csv')) 可逐案记录
```

## 实测耗时（毫秒）

|工作负载|1 千|1 万|10 万|100 万|
|---|---:|---:|---:|---:|
|Select|11.34|1.13|1.01|2.23|
|Filter|8.97|1.24|2.68|21.42|
|Slice 两个不重叠窗|19.46|2.55|9.56|88.21|
|SliceOverlap 两个重叠窗|2.01|3.02|14.93|121.75|
|Match 一对一命中部分|44.61|19.83|39.72|123.37|
|MatchDense 一对四命中部分|7.70|41.49|89.20|185.89|
|Group|4.72|1.59|8.14|100.54|
|Mutate|4.97|0.94|1.20|3.74|
|Aggregate|8.09|1.63|2.93|23.24|
|Sequence|20.83|4.81|26.20|364.33|
|Pipeline|14.12|4.49|17.17|164.64|
|WindowPipeline|13.03|11.65|57.95|712.23|

计时使用 tic/toc，覆盖 execute 与登记历史，排除造数、注册原始数据、对象测量及写 CSV。每案新工作区，预热一次小 Select，其他案例各测一次。首次加载、JIT 和缓存会影响小样本，不据此判断加速比、延迟保证或单调性。

## 百万行详细结果

|用例|结果行数|结果表 MB|来源 MB|历史 MB|
|---|---:|---:|---:|---:|
|Select|1,000,000|16.00|40.00|0.004|
|Filter|500,000|20.00|20.00|4.01|
|Slice|1,000,000|48.00|89.01|0.009|
|SliceOverlap|1,500,000|72.00|133.51|0.009|
|Match|20,000|2.04|27.21|110.69|
|MatchDense|80,000|8.16|36.81|110.69|
|Group|1,000,000|40.00|48.00|0.005|
|Mutate|1,000,000|48.00|40.00|0.004|
|Aggregate|1|0.001|18.00|0.008|
|Sequence|999,999|64.00|88.01|0.006|
|Pipeline|10|0.002|18.01|0.018|
|WindowPipeline|20|0.002|115.03|0.031|

MB 为十进制。whos 估算当前输入表、最终表、最终 Workbench 加直接 Provenance、整次工作区的引擎 History。没有测量进程峰值、临时数组、全部中间快照或底层共享情况。各列不可简单相加。主输入表约 40 MB。结果只有一行也可能带有百万条成员引用。Match 的逐锚点诊断在此负载中是重要存储成本，建议只展示摘要、按需展开。

## 数据构造与安全

- cevent 区间 [i,i+1)，单主体单试次，Code 为 i 模 10。Select 取两列，Filter 保留一半，Group 十组，Mutate 求时长，Aggregate 全表行数与起点均值，Sequence 按起点计算邻接间隔。
- Slice 两个半窗与两个 75% 窗对照，重叠长度为 N/2，分别产生 N、1.5N 条命中。没有测大量窗口的二次重叠检查。
- Match 取 m=min(N,20000) 个命中键，右表各键出现一次或四次。候选数为 m 或 4m，最多 80000，左侧仍完整扫描。每档改变单键密度，右表行数随之改变。没有测百万对百万全连接或无限笛卡尔积。
- Pipeline 为 duration → Group Code → Aggregate。WindowPipeline 为两窗 Slice → Sequence gap → Group WindowID 和 Code → Aggregate，统计行数与原起点均值。各自包含 10 和 20 个组。
- 可用数组内存低于 2 GB 或最大可用数组低于 512 MB 时跳过；同负载如前一档超过 20 秒、三个输出对象估算和超过 512 MB 或发生异常则不继续放大。检查发生在案例之间，不提供运行中断保障。未运行超过百万行、真实实验数据、非 Windows 平台、长时间多工作区压力或 UI 渲染负载。
