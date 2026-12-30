# 44 · Sprint 6.5 变更与验收

## 基线与保护

Windows，MATLAB 24.2.0.3361896 (R2024b) Update 10。从独立启动目录仅添加扩展路径。修改前核对公共签名和哈希，运行全部原 77 项，assertSuccess 与数量断言通过，26 个 MATLAB 文件 checkcode 无报告。随后完整复制扩展至独立工作目录 review65/backup，逐文件核对 SHA-256 一致，才开始修改。

[原始哈希](review65/baseline.sha256) 与 [最终哈希](review65/final.sha256) 相对 extensions/data_workbench。两个旧实现文件内容改变，四个新增文件。旧接口、可信回调、全部原测试文件保持不变。

|文件|审查前后相同的 SHA-256|
|---|---|
|vis_tool.mlapp|0289937790D40190B97D86403E5FA02D0B0E8B5DBC85C36C860D50BF86B3F207|
|VideoPlayerController.m|4B2A9FF879B5A0F007722F3DE38DDD8F1AC4B81A34AE50CEC5BA14AF858B93FF|

## 变更

|文件|理由|
|---|---|
|+vizseekwb/private/matchRows.m|恢复可验证的隐藏主体作为非时间连接的隔离条件，不改变输出投影|
|+vizseekwb/private/transform.m|duration 遇到显式非秒单位拒绝执行，不改变时间坐标|
|+vizseekwb/operatorRegistry.m|公开只读目录、参数、简单依赖、示例及限制|
|+vizseekwb/describeError.m|基于异常或失败历史生成用户提示，保留原始细节|
|benchmarkWorkbench.m|可重复合成基准与资源保护|
|tests/testCoreReview.m|9 个审查测试，包括矩阵、注册表、缺陷和跨算子组合|

## 最终实测

[逐项结果](review65/tests.csv) 和 [基准明细](review65/benchmark.csv)。全套 86 通过、0 失败、0 未完成，最终 30 个 .m 文件逐一断言 checkcode 结果为空。未使用新工具箱或网络服务。

|套件|通过|
|---|---:|
|testInfrastructure|10|
|testOperators|10|
|testGroups|11|
|testSlice|13|
|testSequence|14|
|testMatch|19|
|testCoreReview|9|

testRegistry 和 testRegistryPolicies 执行 34 个模式示例，核实枚举、默认参数、二输入派生锚点和目录依赖。testOrderedMatrix 在一个测试中执行全部 64 格。testHiddenSubject、testUnitGuard 先复现原行为再验证修复。testUnknownCoverage、testAuditRoles、testPublicSurface、testStatisticalUnit 检查空窗、跨角色来源、失败原子性和统计单位。这些内部用例没有重复计入 86 项。基准另有 48 个独立场景。

```matlab
root = fullfile(pwd,'extensions','data_workbench');
addpath(root)
files = dir(fullfile(root,'**','*.m'));
for k = 1:numel(files)
    issues = checkcode(fullfile(files(k).folder,files(k).name));
    assert(isempty(issues),files(k).name)
end
r = runtests(fullfile(root,'tests'));
assertSuccess(r)
assert(numel(r)==86)
```

复核方法见 [37](37_core_engine_review.md) 至 [43](43_ui_readiness_report.md)。未启动原应用、访问参与者数据、修改 multi-lib、开发 UI 或实现统计推断与模板。通过合成回归并不等同于实验室接入认证。Sprint 6.5 在独立 UI 开发前结束。
