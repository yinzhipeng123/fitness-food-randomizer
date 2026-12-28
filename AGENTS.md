# AGENTS.md — AI 协作与交接总入口

> 本文件面向所有参与「今天吃点啥」开发的 AI 工程助手（Codex、Gemini、Claude 等）和人类开发者。开始任何开发任务前，请先阅读本文件与 `docs/AI_HANDOFF.md`。

## 0. 唯一有效开发目录（最高优先约定）

- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`
- **GitHub 私有仓库（`origin`）**：`https://github.com/yinzhipeng123/fitness-food-randomizer.git`
- **强制约定**：今后所有 AI Agent、Git、Flutter、Codemagic 及脚本操作均**必须**在 `C:\PycharmProjects\fitness_food_randomizer` 目录内执行。任何历史遗留的中文路径目录均已废弃，严禁再作为开发目录或同步代码。

## 1. 项目定位（不可违背的红线）

- **项目名称**：今天吃点啥（`what_to_eat_today`）
- **核心形态**：面向健身人群的**健康单食材**随机推荐移动应用（Flutter + Dart，iOS 优先，兼容 Android）。
- **核心边界**：
  1. **只随机推荐单个健康食材**，不生成菜谱，不推荐完整餐食。
  2. **不是**卡路里记录器、减肥打卡工具或复杂饮食管理软件。
  3. **完全离线、无需注册、无需服务器、不接入在线 AI API、不接入广告 SDK、不接入第三方用户追踪 SDK**。
  4. **严禁夸大或伪科学宣传**：禁止出现「吃某食物直接增肌」「快速燃脂」「保证不掉肌肉」「治疗疾病」「替代训练」等表述。
  5. **严禁虚构营养数据或用 0 填补缺失值**：未知营养素必须为 `null`，在 UI 中显示为「暂无数据 / —」。
  6. **严禁使用卡通食材图或 Emoji 替代正式食材照片**：未就绪的正式图片统一使用占位资源，正式图片必须记录清晰来源与许可。

## 2. 文档导航

| 文档 | 用途 |
|---|---|
| [README.md](README.md) | 项目概览、唯一开发目录、运行方式、测试命令与目录说明 |
| [codemagic.yaml](codemagic.yaml) | 历史 Codemagic macOS 云端构建配置归档（已迁移至 GitHub Actions，不再依赖） |
| [.github/workflows/ios-build.yml](.github/workflows/ios-build.yml) | GitHub Actions 公开仓库免费标准 `macos-15` iOS Ad Hoc 手动编译工作流（`T4.3-CI-01`） |
| [docs/GITHUB_ACTIONS_GUIDE.md](docs/GITHUB_ACTIONS_GUIDE.md) | GitHub Actions iOS 云端编译、Secrets 配置、证书导出与排错指南（`T4.3-CI-01`） |
| [docs/PRODUCT.md](docs/PRODUCT.md) | V1.0 产品需求文档（定位、页面、规则、约束） |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | 分层架构、状态管理、离线存储与模块职责 |
| [docs/DATA_SCHEMA.md](docs/DATA_SCHEMA.md) | SQLite 表结构、JSON 种子结构与生熟状态模型 |
| [docs/NUTRITION_RULES.md](docs/NUTRITION_RULES.md) | 个性化参考食用量规则引擎、公式、边界与免责声明 |
| [docs/DATA_SOURCES.md](docs/DATA_SOURCES.md) | 营养数据权威来源、食材匹配记录、图片许可登记表 |
| [docs/FOOD_CATALOG_500.md](docs/FOOD_CATALOG_500.md) | 500 种健康单食材规划清单、8 大分类配额与分批核验规范（`T4.1-FOOD-01` / `T4.1-FOOD-02`） |
| [docs/DECISIONS.md](docs/DECISIONS.md) | 重要架构与产品决策记录（ADR） |
| [docs/IAP_GUIDE.md](docs/IAP_GUIDE.md) | 7 天试用与 Apple StoreKit 永久买断接入方案、Guideline 3.1.1 合规分析与 App Store Connect 清单（`T3.6-IAP-01`） |
| [docs/ACCEPTANCE.md](docs/ACCEPTANCE.md) | 验收清单、静态分析/测试/云端构建/真机验证状态 |
| [docs/tasks.md](docs/tasks.md) | 分阶段任务追踪（Phase 1–6） |
| [docs/AI_HANDOFF.md](docs/AI_HANDOFF.md) | 最新进度、已完成内容、已知问题与下一步工作 |

## 3. 代码分层约定

```text
lib/
  app/            # 应用入口、依赖装配、根路由与生命周期
  core/           # 常量、日期/数值工具、通用异常
  domain/         # 纯 Dart 层：实体、枚举、仓储接口、营养计算引擎、随机引擎（严禁依赖 Flutter UI 或 SQLite）
  data/           # SQLite 建库与迁移、JSON 种子导入、SharedPreferences、仓储实现
  presentation/   # 主题、全局控制器（ChangeNotifier）、页面与可复用组件
assets/
  data/           # 经审核的本地食材 JSON 数据集
  images/         # 统一占位资源与合规 WebP 食材图片
```

## 4. 开发与提交规范

1. **禁止重复实现**：动工前先阅读 `docs/AI_HANDOFF.md` 与 `docs/tasks.md`，确认现状。
2. **目录与敏感文件红线**：仅在 `C:\PycharmProjects\fitness_food_randomizer` 内开发；严禁向 Git 提交 `.p12`、`.p8`、`.mobileprovision`、`.cer`、`.key`、API Key 或其他敏感凭据。
3. **数据扩充纪律**（Phase 4）：食材扩充按分批核验推进（已完成 `20 -> 50 -> 100`，后续按需向 `200 -> 300 -> 500` 推进），每批均须完成去重、单位核验、生熟状态核验、来源登记、文案合规审核与图片逐图视觉与版权许可检查（仅限 `CC0` / `Public Domain` / `CC BY`）。生重和熟重属于同一食材的不同营养状态，不得拆分占用食材计数；升级种子库严禁删库重装或使用 `INSERT OR REPLACE` 触发外键级联删除收藏与历史。
4. **每次阶段结束必须执行**：
   - 在 `C:\PycharmProjects\fitness_food_randomizer` 运行 `flutter analyze` 与 `flutter test` 并记录真实结果。
   - 如当前环境无法编译 iOS/真机，必须如实记录为「未执行」，**禁止声称真机验收通过**。
   - 更新 `docs/AI_HANDOFF.md`、`docs/tasks.md`、`docs/ACCEPTANCE.md` 及其他受影响的文档。
   - 创建清晰的本地 Git commit；**未经用户明确许可，禁止 `git push` 或提交应用商店审核**。
5. **Windows 开发环境提示**：本机 Flutter SDK 位于 `D:\tools\flutter\bin`（若未加入全局 `PATH`，在 PowerShell 中先设置 `$env:PATH = "D:\tools\flutter\bin;$env:PATH"`）。
