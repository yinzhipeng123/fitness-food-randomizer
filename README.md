# 今天吃点啥（What To Eat Today）

面向健身人群的**纯离线健康单食材随机推荐 APP**（Flutter + Dart，iOS 优先，兼容 Android）。

## 核心特性

- **只推荐单一健康食材**：不生成菜谱、不做热量打卡器、不推完整餐食，解决日常买菜与备餐选择困难。
- **科学营养说明**：每种食材清晰解释「是什么、为什么推荐、关键营养素、对身体与健身的客观价值、怎么吃更健康、注意事项与过敏原」。
- **个性化单次参考份量**：基于纯 Dart 透明规则引擎，结合体重、身高、年龄、健身目标、训练频率、活动水平与餐次，按食材类别独立计算并明确标注生重/熟重/干重/可食部口径，支持生熟重量实时换算。
- **完全离线与隐私保护**：内置 SQLite 食材数据库与本地偏好存储，无需注册、无需联网、无服务器、无在线 AI、无广告与第三方追踪，支持一键清除本机个人数据。
- **精致视觉与无障碍适配**：奶油白 + 清新自然绿主题，支持深色模式、SafeArea、小屏适配、系统字体缩放与减少动态效果设置。

## 当前进度

- **Phase 1（工程初始化）与 Phase 2（20 种已核验示例食材 + 完整 4 Tab 交互界面）+ Phase 3（规则引擎与测试）**：已实现并通过静态分析与自动化测试。
- 详细进度、未完成任务与下一阶段计划请查看 [docs/AI_HANDOFF.md](docs/AI_HANDOFF.md) 与 [docs/tasks.md](docs/tasks.md)。

## 目录概览

```text
assets/
  data/foods_v1.json    # 经核验的本地健康食材数据集（首批 20 种）
  images/               # 统一 WebP 占位图与后续合规真实食材照片
docs/                   # 完整产品、架构、Schema、营养规则、来源与交接文档
lib/
  app/                  # 应用配置与依赖装配
  core/                 # 常量与安全格式化工具
  domain/               # 纯 Dart 实体、仓储接口、营养计算引擎、随机推荐引擎
  data/                 # SQLite 建库/种子导入与 SharedPreferences 持久化
  presentation/         # 主题、状态控制器、5 大核心页面与组件
test/                   # 营养规则、随机算法、数据合规、SQLite 持久化与 Widget 适配测试
```

## 开发与测试命令

> 如使用 Windows 且 Flutter 未加入系统 `PATH`，可先执行：`$env:PATH = "D:\tools\flutter\bin;$env:PATH"`

```bash
# 获取依赖
flutter pub get

# 静态代码检查
flutter analyze

# 运行全部单元测试、SQLite FFI 持久化测试与 Widget 适配测试
flutter test
```

## 文档索引

详见 [AGENTS.md](AGENTS.md) 中的完整文档导航。
