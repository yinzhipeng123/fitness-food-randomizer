# 今天吃点啥（What To Eat Today）

面向健身人群的**纯离线健康单食材随机推荐 APP**（Flutter + Dart，iOS 优先，兼容 Android）。

## 唯一开发目录与远程仓库

- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（所有 AI Agent、Git、Flutter 与 Codemagic 操作均以此英文路径为准）
- **GitHub 公开仓库**：`https://github.com/yinzhipeng123/fitness-food-randomizer.git`
- **iOS 云端构建（主方案）**：[`.github/workflows/ios-build.yml`](.github/workflows/ios-build.yml)（GitHub Actions 免费标准 `macos-15` Runner 手动触发 Ad Hoc `.ipa` 构建，详见 [docs/GITHUB_ACTIONS_GUIDE.md](docs/GITHUB_ACTIONS_GUIDE.md)）

## 核心特性

- **只推荐单一健康食材**：不生成菜谱、不做热量打卡器、不推完整餐食，解决日常买菜与备餐选择困难。
- **科学营养说明**：每种食材清晰解释「是什么、为什么推荐、关键营养素、对身体与健身的客观价值、怎么吃更健康、注意事项与过敏原」。
- **个性化单次参考份量**：基于纯 Dart 透明规则引擎，结合体重、身高、年龄、健身目标、训练频率、活动水平与餐次，按食材类别独立计算并明确标注生重/熟重/干重/可食部口径，支持生熟重量实时换算。
- **完全离线与隐私保护**：内置 SQLite 食材数据库与本地偏好存储，无需注册、无需联网、无服务器、无在线 AI、无广告与第三方追踪，支持一键清除本机个人数据。
- **精致视觉与无障碍适配**：奶油白 + 清新自然绿主题，支持深色模式、SafeArea、小屏适配、系统字体缩放与减少动态效果设置。

## 当前进度

- **Phase 1–3**：工程初始化、基础健康食材库、完整 4 Tab + 详情页 + 引导页、营养规则与随机引擎均已完成。
- **Phase 3.5（iOS 云端构建配置）**：唯一英文开发路径、iOS Bundle ID（`com.yinzhipeng.fitnessfood`）、全套图标与启动屏、`codemagic.yaml`（`flutter: 3.47.9`）与手动签名配置均已就绪。
- **Phase 3.6（`T3.6-IAP-01`）**：已完成 7 天免费试用与一次性永久买断 Pro 架构、不可绕过门禁、StoreKit 接入代码与 Debug 隔离测试能力（待 App Store Connect 商品配置与真机 Sandbox 验收）。
- **Phase 4（`T4.1-FOOD-01` / `T4.1-FOOD-02` / `T4.4-FOOD-01`）**：已完成 500 种结构化健康单食材总清单，并将应用内活跃食材库扩充至 **300 种**经 USDA 官方核验的独立单食材（`4.0.0-batch300`，100% 保留原有 100 种），达成 **300 / 300（100%）** 商业合规离线 WebP 实拍照片全覆盖（总计 `9.00 MB`），同时保持老用户收藏与随机历史零丢失无损升级。
- **Phase 4.2（`T4.2-NUTRITION-01`）**：已完成全项目营养计算引擎审计与目标驱动统一重构，支持生理性别/体重/身高/年龄/活动水平/训练频率/每日餐次/三大健身目标动态计算 BMR、TDEE、每日热量范围与蛋白/脂肪/碳水目标，全部 300 种食材接入动态份量与目标差异化文案，精准修复特殊人群保守模式触发逻辑。
- **Phase 4.3（`T4.3-CI-01`）**：已完成全仓库与全历史安全审计并将仓库转为公开（Public），新建 GitHub Actions 免费标准 `macos-15` 手动触发 iOS Ad Hoc 编译工作流（`.github/workflows/ios-build.yml`）与完整操作指南（`docs/GITHUB_ACTIONS_GUIDE.md`），已完成 5 项签名 Secrets 配置并验证通过，彻底脱离 Codemagic 付费编译。
- 详细进度、未完成任务与下一阶段计划请查看 [docs/AI_HANDOFF.md](docs/AI_HANDOFF.md) 与 [docs/tasks.md](docs/tasks.md)。

## 目录概览

```text
assets/
  data/foods_v1.json    # 经 USDA 官方核验的本地健康食材数据集（当前 300 种）
  images/               # 300 张 560×420 商业合规离线 WebP 食材实拍图与安全回退占位图
codemagic.yaml          # Codemagic macOS 云端 iOS Ad Hoc 构建工作流
docs/                   # 完整产品、架构、Schema、营养规则、500 清单、来源与交接文档
lib/
  app/                  # 应用配置与依赖装配
  core/                 # 常量与安全格式化工具
  domain/               # 纯 Dart 实体、仓储接口、营养计算引擎、随机推荐引擎
  data/                 # SQLite 建库/种子导入与 SharedPreferences 持久化
  presentation/         # 主题、状态控制器、5 大核心页面与组件
test/                   # 营养规则、随机算法、数据合规、SQLite 持久化与 Widget 适配测试
```

## 开发与测试命令

> 请务必在唯一开发目录 `C:\PycharmProjects\fitness_food_randomizer` 下执行。如 Windows 未将 Flutter 加入全局 `PATH`，先执行：`$env:PATH = "D:\tools\flutter\bin;$env:PATH"`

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
