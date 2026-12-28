# 验收清单与测试状态 — 今天吃点啥

> 本文件严格区分「已完成并验证」「已配置但未验证」「尚未执行」的条目。禁止将「YAML 已创建」等同于「Codemagic 构建成功」，禁止在未实测的情况下勾选真机项，亦禁止虚报食材数据、图片版权或图片覆盖率。

## 1. 环境说明（核验日期：2026-12-28，任务 `T4.1-FOOD-02`）

- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（所有 AI Agent、Git、Flutter 与 Codemagic 操作均以此目录为准）
- **开发机 OS**：Windows 11（无 macOS / Xcode，无 Android SDK）
- **Flutter / Dart SDK**：Flutter `3.47.9` (stable) / Dart `3.13.7`（位于 `D:\tools\flutter\bin`）
- **本地自动化验证真实结果（英文工作副本，`T4.1-FOOD-02`）**：
  - `flutter pub get`：**已通过**（退出码 0，已索引 `assets/images/foods/` 全部 100 张 WebP）
  - `flutter analyze`：**已通过**（`No issues found!`，退出码 0，耗时 7.6s）
  - `flutter test --reporter expanded`：**已通过**（**41 / 41 全部通过**，退出码 0，纯离线运行）
  - 100 张图片技术规格校验：**已通过**（全部 100/100 均通过 Pillow 完整解码、格式 `WEBP`、尺寸精确 `560×420`、总计 `2,908.3 KB` / `2.84 MB`，均值 `29.1 KB/张`）
  - `codemagic.yaml`、iOS 工程与 Bundle ID 校验：**已确认零改动**（保持 `flutter: 3.47.9`、`com.yinzhipeng.fitnessfood`、证书 `"测试证书"`、描述文件 `fitness_food_adhoc_profile`）
  - `T3.6-IAP-01` 7 天试用与一次性买断逻辑校验：**零改动**（全部 13 项内购/试用测试 100% 通过）

## 2. iOS 云端构建、内购与食材库交付状态

| 项目 | 配置内容 | 当前状态 |
|---|---|---|
| 唯一英文开发目录 | `C:\PycharmProjects\fitness_food_randomizer`（完整工程、Git 历史与文档） | **已完成并验证** |
| GitHub 私有仓库 | `https://github.com/yinzhipeng123/fitness-food-randomizer.git`（远端 `origin/main` 已含 `0fc1ce1`；本次 `T4.1-FOOD-02` 已在本地 `main` 提交，按既有 Git 工作流待用户确认后普通推送） | **本地已提交，待确认推送** |
| iOS 应用配置与 Codemagic 工作流 | Display Name=`今天吃点啥`，Bundle ID=`com.yinzhipeng.fitnessfood`，`codemagic.yaml`（`flutter: 3.47.9`、手动签名 `"测试证书"` / `fitness_food_adhoc_profile`） | **保持未改动（前期 50 食材版已获用户真机认可；本次 100 食材版尚未触发云端构建）** |
| Apple 内购商品（`T3.6-IAP-01`） | 必选非消耗型：`com.yinzhipeng.fitnessfood.pro`（永久解锁 Pro）；可选：`com.yinzhipeng.fitnessfood.trial7d` | **客户端代码与模拟验证已完成；App Store Connect 真实商品尚未创建、Sandbox 真机购买尚未执行** |
| 食材库 500 总规划清单（`T4.1-FOOD-01` / `T4.1-FOOD-02`） | `docs/catalog/food_catalog_500.json` + `docs/FOOD_CATALOG_500.md`（8 大分类配额 65/60/110/85/55/45/35/45 = 500，零菜谱） | **已完成并自动化验证（100 已核验 + 400 `pending_verification` 未导入）** |
| 食材库 100 种活跃数据（`T4.1-FOOD-02`） | `assets/data/foods_v1.json`（`3.0.0-batch100`，保留原 50 ID + 新增 50 种 USDA SR Legacy / Foundation 官方核验单食材，含虾类/牛里脊/西兰花等 6 项引用精准修正） | **已完成并自动化验证（100 / 100 通过核验）** |
| 100 / 100 真实食材图片（`T4.1-FOOD-02`） | `assets/images/foods/<id>.webp`（100 张一对一 `560×420` 离线 WebP，仅限 `CC0`/`Public domain`/`CC BY`，经人工逐图视觉确认并在 `docs/DATA_SOURCES.md` 登记全部 6 项版权信息） | **已完成并自动化验证（100 / 100 = 100%，0 占位依赖）** |
| 100 种食材版 iOS IPA 与真机验收 | 需推送后触发 Codemagic `ios-adhoc-manual` 构建并在已注册 iPhone 上实测 | **未执行（按任务限制不触发云端构建）** |

## 3. 自动化功能与质量验收矩阵

| 类别 | 验收项 | 状态 | 实际验证方式 |
|---|---|---|---|
| **工程与静态检查** | 英文路径下 `flutter analyze` 零问题 | **已完成并验证** | `flutter analyze` (`No issues found!`) |
| **随机推荐算法** | 全库与分类随机、过敏/排除/审核过滤、50 次零连重、空分类安全返回、目标权重与保底 | **已完成并验证** | `test/domain/food_randomizer_test.dart` |
| **营养计算引擎** | 分品类独立规则、体重/目标差异、生熟双向换算、营养折算、缺失值保 `null` 回退、极端值与特殊人群保护 | **已完成并验证** | `test/domain/nutrition_calculator_test.dart` |
| **100 食材完整性与 USDA 核验（`T4.1-FOOD-02`）** | 100 种总数断言、唯一 ID/中英文名、精确 8 分类配额（13/12/22/17/11/9/7/9）、100% 保留原有 50 ID、虾类 `#175179`/`#175180` 与牛里脊 `#171767`/`#170641` 与西兰花 `#169967` 修正断言、数值区间、零禁用夸大词、500 清单 100+400 同步 | **已完成并验证** | `test/data/seed_data_integrity_test.dart` |
| **100/100 图片存在性、1-to-1 映射与版权登记（`T4.1-FOOD-02`）** | 100/100 实拍文件存在且均为合法 `560×420` WebP、文件名与食材 ID 精确 1-to-1、零重复/零孤儿文件、仅含 `CC0`/`Public domain`/`CC BY` 且零 `NC`/`ND`/`SA`/`GFDL`、全部含作者/来源/许可 URL、100 条均登记在 `docs/DATA_SOURCES.md` | **已完成并验证** | `test/data/seed_data_integrity_test.dart` + Pillow 全量解码 + 逐图人工视觉复核 |
| **SQLite 升级保护、收藏与历史时间戳保留（`T4.1-FOOD-02`）** | 100 种幂等导入、8 大主分类 + 高蛋白随机无连重、新老中英文及别名搜索、`2.0.0-batch50` → `3.0.0-batch100` 事务原位升级 100% 保留既有收藏、历史记录及精确 `drawn_at` 时间戳、新增 50 种正常收藏与查历史 | **已完成并验证** | `test/data/sqlite_repositories_test.dart` |
| **离线图片加载、缺图回退与长名适配（`T4.1-FOOD-02`）** | 离线 `precacheImage` 解码新增与补齐实拍 WebP 无回退层、缺图自动优雅回退不崩溃、食材库 `共 100 种匹配食材` 与新老长名称别名检索、收藏列表与弹窗缩略图在 375×667 + 1.5x 字号下零溢出 | **已完成并验证** | `test/widget/food_image_and_catalog_ui_test.dart` |
| **核心端到端 UI 与适配** | 首次试用启动、离线引导、4 Tab、连点随机、收藏抽签、详情生熟切换、深色模式、375×667 小屏、1.5x 字号与减少动态效果 | **已完成并验证** | `test/widget/app_ui_test.dart` |
| **试用状态机与权益防绕过（`T3.6-IAP-01`）** | 5 状态精确边界、Pro 最高优先级、时钟回调防护、退款撤销、重启/前后台/断网容错、全屏硬锁防绕过、真实动态价格展示及 Debug/Release 严格隔离 | **已完成并验证** | `test/domain/trial_entitlement_engine_test.dart`、`test/data/entitlement_controller_test.dart`、`test/widget/entitlement_ui_test.dart` |
| **100 食材版 iPhone 真机回归与阶段 C（100 → 500）** | 100 种食材/100 张实拍图真机滑动与视觉验收、App Store Connect 真实商品 Sandbox 联调、剩余 400 种食材分批核验 | **尚未执行** | 待后续批次与真机安装后执行 |

## 4. 100 种食材版 iPhone 真机验收清单（待下一次 IPA 安装后逐项勾选）

- [ ] `[T4.1-FOOD-02]` 覆盖安装升级后，旧版 50 种时的收藏记录、随机历史与历史时间全部完整保留
- [ ] `[T4.1-FOOD-02]` 食材库列表展示全部 100 种食材，左侧缩略图全部为真实食材照片（0 占位图）、比例一致无拉伸、快速滚动流畅
- [ ] `[T4.1-FOOD-02]` 首页随机卡片大图展示清晰准确、与食材名称一致、不遮挡营养数据与按钮
- [ ] `[T4.1-FOOD-02]` 8 大主分类 + 「高蛋白」筛选及新老别名搜索（如「青花鱼」「车厘子」「小油菜」「红菜头」「帕玛森芝士」「EVOO」）准确流畅
- [ ] `[T4.1-FOOD-02]` 详情页查看 `鲜虾仁`（`#175179`/`#175180`）与 `牛里脊`（`#171767`/`#170641`）生熟重切换、营养数据与图片版权信息准确
- [ ] `[T4.1-FOOD-02]` 开启飞行模式（完全断网）后冷启动、浏览全部 100 种食材与 100 张离线实拍 WebP 全部秒开无破图
- [ ] `[T3.6-IAP-01]` 7 天试用与试用到期全屏锁定页工作正常，拉取真实 App Store 价格并完成 Sandbox 购买、恢复与退款撤销验收
