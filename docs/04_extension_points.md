# 04　独立 EDA 的接入点

**建议首版只读。** 一个单独启动的 MATLAB App Designer 应用，接收数值 Subject ID 和变量名，直接调用 multi-lib，在自身内存中计算和展示。VizSeek 不需要运行。只有将来要求在原窗口里看到新变量时，才需要考虑实验室认可的非核心变量发布流程。已有程序无需提供新接口。

## 核对口径

本组 04–07 沿用 [01 功能清单](01_feature_inventory.md)、[02 数据接口](02_data_interface.md) 和 [03 时间同步](03_variables_and_time_sync.md) 中的源码定位。当前方案全部采用 MATLAB。原文档中其他平台的设想不属于本方案。

- **Verified** 指核对过实际代码，表格中的源码行为默认属此类。**Inferred** 为设计建议、条件推导或预期结果。**Unknown** 为未验证的环境、数据与授权。所有示例仅供阅读，未执行。
- A 为当前 `vis_tool.mlapp` 内 `matlab/document.xml` 的 MATLAB 文本，从 classdef 起计 1 行，包含空行和注释。P 为 `VideoPlayerController.m`。D、M、S 分别是实验室 `multi-lib/data-access`、`multi-lib/data-analysis/manip`、`multi-lib/data-analysis/stats`。函数名即同名 .m 文件，特殊情况单列。库根按本机 `C:/space/CORE/repository_new/multi-lib` 定位。实际 path 优先级和仓库版本 Unknown。
- 只分析源码。没有运行应用、读取实验记录、访问核心变量名单、调用写入函数或更改现有代码。

## 两条相互独立的路径

```mermaid
flowchart LR
  U[独立 App Designer 窗口] --> I[数值 SID 与变量基名]
  I --> R[get_variable 或 get_variable_by_trial]
  R --> C[内存矩阵与分块]
  C --> T[分析表与派生候选]
  T --> E[独立预览和汇总]
  T -. 仅未来获准发布 .-> W[record_additional_variable]
  W --> D[受试者 derived 下的新 MAT]
  D --> V[原 VizSeek 下次初始化受试者]
  V --> L[SubjectVariablesListBox]
  L --> G[get_variable_by_trial_cat]
  G --> A[现有视图]
```

A124–183 的状态属性公开，但 A187、1460、1875 定义的加载、回调和组件方法均为 private。A2548–2572 的公开方法为构造和删除。A642–700 同时维护名称、原始矩阵、编码矩阵、列表和连续变量索引。**Inferred** 直接写公开属性会绕过这些更新，不适合作为扩展入口。不要操作控件、替换回调、借用播放器计时器或依赖 base workspace。

## 1　脱离主程序读取

以下为实际签名。调用仅依赖已配置的 MATLAB path、实验室根目录与相应的读取权限。D/get_multidir_root:13–20 从 MULTIDIR_ROOT 或 userpath 推导根，D/get_subject_dir:10–23 查表定位受试者。不要为 EDA 改动全局启动脚本。

|目标|函数及位置|输入、返回和取舍|
|---|---|---|
|精确枚举单人变量|`complete_path = get_variable_path(subject_id,variable_name,source_dir)` D:1–24，A503–519|只传 SID 得 derived 目录。按原应用的 *.mat 规则列出直接子文件并去扩展名。缺目录抛错|
|跨人检索|`[tnames,subsdata] = list_variables(IDs,substring,intersectFLAG,fullpathsFLAG,trimFLAG)` D:1、19–71|cIDs 展开 IDs，汇总去重，空格分词全部命中。默认去扩展名。intersectFLAG 将每人的列表与搜索结果求交，不等价于求所有人的共同变量。subsdata 在 trim 前赋值|
|文件存在性|`has_it = has_variable(subj_id,var_name)` D:1–11|只验文件存在，不能保证格式或试次有数据|
|全记录|`var_data = get_variable(subj_id,varname,force,source_dir)` D:1、13–47|常用前两参。返回 sdata.data 或回退结构体。缺文件默认抛错，force=true 可返回空。数值 SID 与字符路径前缀走不同分支|
|来源信息|`info = var_info(subject,var_name)` D:1、28–34|单独 load 取 sdata.info，字段缺失时 []。文件读取发生在 try 之前，I/O 错误仍可能抛出|
|保留试次|`chunks = get_variable_by_trial(subject_list,var_name,trial_values)` D:1、32–71|省略第 3 参取全部有效试次。单人优先，返回分块 cell；跨人会纵向拼接，不能只看块序号认人|
|复现显示输入|`rez = get_variable_by_trial_cat(subid,var,trialcol)` D:1–17，A658|应用传两参，默认不加试次列。纵拼各块，保留实验秒。无文件时 []，缺目录仍可能抛错|
|按目录读取|`var_data = get_variable_from_specified_directory(subj_id,sub_directory,varname)` D:1、12–35|要求 sdata.data。独立读取可行，原窗口不会扫描这个任意目录|

**只读调用示意**　sid 是已获授权的数值标量，name 是从对应目录选择的字符向量，不带扩展名。四种结果用于对比，实际操作按任务选一种读法，避免重复网络 I/O。

```matlab
assert(isnumeric(sid) && isscalar(sid) && isfinite(sid))
assert(has_variable(sid,name))
kind = get_data_type(name);
raw = get_variable(sid,name);
assert(isnumeric(raw) && ismatrix(raw))
info = var_info(sid,name);
chunks = get_variable_by_trial(sid,name);
displayInput = get_variable_by_trial_cat(sid,name);
```

D/get_variable_by_subject:26–31、D/get_variable_by_trial:32–68、M/extract_ranges:27–48 表明分块读取先获取完整数据，再裁到有效窗口。A190–197 采用首末试次跨度。**Inferred** 需要保留跨试次完整事件时从 raw 开始，做逐试次 EDA 时保留 chunks，需要与原窗口对照时取 displayInput。三个问题的统计分母不同。

## 2　派生结果在原应用中的可见性

|结果位置|被发现？|被正确绘制？|
|---|---|---|
|独立 App 的内存矩阵、table、timetable|否|仅独立窗口预览|
|自定义子目录或其他位置的 MAT|否|A505–508 不递归，也没有路径输入框|
|derived 里的普通 MAT 或汇总表|可列出|不能据此认定可用。D/get_variable:36–40 可能返回结构体，下游要求数值列|
|derived 里合规、非空、与试次相交的 cont、cstream 或 cevent|下次成功扫描可列出|**Inferred** 满足 [05 契约](05_variable_contract.md) 时现有代码有完整显示路径。未执行发布或端到端验证|

**Verified** A1534–1566 SubjectIDInputValueChanged → A1548 updateSubjectVariables → A503–519 列目录。A1591–1604 选中后进入 A642–700，A659–665 拒绝空结果；成功后 A716–759、762–862、951–1126、864–949 分别更新当前值、概览、局部图和折线。仅 cont 进入折线。A1554–1561 的 Common 列表是固定八项，新增变量不会自动加入。

没有发现文件监听、公开 refresh 或内存变量注册接口。再次赋相同 SID 未必触发 ValueChanged。**Inferred** 最稳妥的可见性验证是另开原应用并正常初始化目标受试者。不要自动切换正在使用的窗口，A1539–1566 会重建播放器并清空选择。已选变量不会随文件变化自动重读。

## 3　决策和待确认事项

1. 首版读取与预览不需要写权限，不依赖 P，不接入 A349–380、553–580 的时间锁。
2. **Unknown** 实验室是否允许项目派生量进入共享 derived、允许哪些名称、谁负责处理同名竞争和失败日志。未确认前只提供内存预览的设计。
3. **Unknown** 某个 SID 是否有完整 timing、试次和元数据。A1539–1548 在枚举变量前还要加载其他接口，原应用初始化失败也会阻止新变量出现。
4. 后续算子选择见 [06](06_operator_inventory.md)，首版边界与验证计划见 [07](07_matlab_extension_design.md)。
