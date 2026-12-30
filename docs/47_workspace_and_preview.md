# 47 · 工作区与分页预览

从 VizSeek 项目根目录启动 [launchDataWorkbench](../extensions/data_workbench/launchDataWorkbench.m)。每次启动独立创建工作区、引擎和会话，不访问实验室 Interface。

```matlab
addpath(fullfile(pwd,'extensions','data_workbench'))
f = launchDataWorkbench();        % 默认合成演示
% launchDataWorkbench('empty')    % 空工作区
% launchDataWorkbench('large')    % 百万行合成 cont
```

## 操作入口

默认选中 ChildEye。上方 Undo、Redo 导航。左侧树按名称搜索，选中叶节点会清除搜索并回到第一页，第一输入同步更新。改变第一输入也会更新树和预览。搜索无结果时保留当前预览，空工作区显示空状态并停用执行与删除。双输入模式保留第二输入预览。

[AnalysisSession.list](../extensions/data_workbench/+vizseekwb/AnalysisSession.m) 在 VariableWorkspace.list() 的轻量清单上追加 Section。1 是 Original Variables；2 是一般派生结果；3 是带 Workbench.Members 的汇总表；4 是带 Workbench.Registry 的窗口表。普通切片带 Slice 信息，仍是派生变量。分类依据当前来源结构，与输出名称及固定登记顺序无关。默认有 6 个原始变量和 5 个演示结果。首次启动的五步演示操作保留在历史中，不进入用户撤销路径。

## 预览

- 表格只读。首、前、后、末页和每页 50、100、500、1000 行均可用。切换页大小回首页。空数据保留列和总数，范围显示 0–0 / 0。
- 中央显示来源类别、适配器类型、行列数、Subject、Trial、时间单位。ID 是标量时直接显示，逐行值提示查看列，未知时不推断。秒提示基于演示的标准时间列，尚未支持任意外部表的单位推断。
- Metadata、Diagnostics、Provenance 在打开时才读取摘要。大数组和嵌套结构显示类型与尺寸。Filter 来源页显示实际阈值。下方最近 20 次操作按时间倒序显示。完整 History 仍在引擎内。
- 页码只影响 table 的索引切片。execute 传工作区输入名。百万行测试证明最后一页不是分析输入。未实现流式磁盘读取，原始数据和已登记结果仍驻留内存。

![百万行合成数据的末页](ui72/million.png)

## 清理

选中派生变量后点击 Delete derived variable。先检查派生依赖，存在子结果时阻止删除并报告占用者。符合条件时要求确认，并提示会移除多少导航步骤，默认取消。确认后仅调用 removeDerived 删除指定条目，再刷新树与导航。原始变量不能删除。清理不会级联删除其他结果，也没有恢复已删除数据的回收站。
