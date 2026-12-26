# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-27
- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（**今后所有 AI Agent、Git、Flutter 与 Codemagic 操作均必须以此英文目录为准**）
- **当前阶段**：Phase 1–3、`T3.5-PUSH-01`、`T3.5-SIGN-01`、`527c915`（锁定 `flutter: 3.47.9`）、`T3.6-IAP-01`（7 天试用与一次性买断 Pro，本地提交 `9a89074`）均已完成；**本次完成任务 `T4.1-FOOD-01` 第一里程碑（阶段 A 500 种结构化食材主清单 + 阶段 B 50 种 USDA 核验单食材升级 + 30/50 经视觉与商业许可审核的离线真实 WebP 图片系统 + UI 适配 + 41 项自动化测试全部通过）**，已本地提交，暂未推送 GitHub（等待用户确认）。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 唯一本地开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | 纯英文路径，原旧中文目录 `C:\PycharmProjects\食品随机APP` 已彻底删除 |
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| Codemagic 环境 | `instance_type: mac_mini_m2`、`flutter: 3.47.9`、`xcode: latest`、`cocoapods: default` | `codemagic.yaml` 与手动签名引用 `"测试证书"` / `fitness_food_adhoc_profile` 保持未改动 |
| Git 分支与 Remote | 当前分支 `main`（已追踪 `origin/main`）；`origin` → `https://github.com/yinzhipeng123/fitness-food-randomizer.git` | 远端 `origin/main` 当前为 `527c915`；本地领先 2 次提交（`9a89074` `T3.6-IAP-01` + 本次 `T4.1-FOOD-01`），待用户确认后推送 |
| 推送网络备注 | Windows 本机系统代理 `127.0.0.1:10808`（未修改系统代理或全局 Git 配置） | 推送时如直连受限，单次命令可使用 `-c http.proxy=http://127.0.0.1:10808` |
| App Display Name / Bundle ID | `今天吃点啥` / `com.yinzhipeng.fitnessfood`（iOS Deployment Target `15.0`） | 保持不变 |
| 当前活跃食材库与图片覆盖 | **50 种**已核验活跃食材（`2.0.0-batch50`）/ **500 种**结构化规划总清单；真实实拍 WebP **30 / 50（60.0%）**（占 500 总规划 **6.0%**） | 其余 20 种活跃食材使用统一原创占位图，450 种阶段 C 食材标记 `pending_verification` |
| 当前资产与 IPA 增量预估 | 种子 JSON `148.1 KB` + 占位图 `5.7 KB` + 30 张 WebP `914.4 KB` = **`~1.04 MB`** | 推算 500 种全量 JSON（`~1.5 MB`）+ 500 张同规格 WebP（`~14.9 MB`）合计 IPA 资产增量约 **`15–17 MB`** |

---

## 2. 近期关键任务记录

### 2.1 任务 `T4.1-FOOD-01`：食材库扩容与真实图片升级（阶段 A + 阶段 B，2026-12-27，本地提交待确认推送）

- **阶段 A（500 种结构化单食材总清单与核验机制）**：
  - 新增 [`docs/catalog/food_catalog_500.json`](catalog/food_catalog_500.json) 与 [`docs/FOOD_CATALOG_500.md`](FOOD_CATALOG_500.md)，严格对齐 8 大目标分类配额（肉禽与蛋类 65、鱼虾海鲜 60、蔬菜菌菇 110、水果莓类 85、全谷物与薯类 55、豆类及豆制品 45、坚果与种子 35、乳制品及其他 45，合计 500 种），唯一稳定 ID、中英文名与常见别名全量无重复，清晰区分 `single_whole_ingredient`（405 种）与 `minimally_processed_single_food`（95 种），严禁菜谱/复合餐食。
  - 50 种已核验条目标记 `verified` 并与活跃种子 1-to-1 对齐；其余 450 种标记 `pending_verification`，不附带任何虚构营养数据。
- **阶段 B（50 种 USDA 核验单食材 + 升级数据零丢失修复）**：
  - 将 `assets/data/foods_v1.json` 从 `1.0.0-starter20`（20 种）升级为 `2.0.0-batch50`（**50 种**，保留全部原 20 ID 以兼容老用户收藏与历史；新增 30 种逐条核验 USDA FoodData Central SR Legacy / Foundation FDC/NDB 编号与每 100g 生熟态数值，零虚构数据、零夸大宣传）。
  - 分类分布：肉禽与蛋类 7、鱼虾海鲜 6、蔬菜菌菇 11、水果莓类 8、全谷物与薯类 6、豆类及豆制品 4、坚果与种子 4、乳制品及其他 4（同时兼容 `high_protein` 快捷标签组与 `other` 分类）。
  - **关键修复**：发现并修复 `DatabaseSeeder.ensureSeeded` 原本使用 `ConflictAlgorithm.replace` 在 `PRAGMA foreign_keys = ON` 下升级种子版本时会触发 `DELETE` 并级联清空 `favorites` / `random_history` 的隐患，已改为事务内原位 `UPDATE` + `INSERT`，并通过专门的升级兼容性测试验证 100% 保留老用户收藏与历史。
- **阶段 B（真实食材摄影 WebP 与界面优化）**：
  - `Food` 实体新增 `imageAsset` 规范属性并在 `pubspec.yaml` 注册 `assets/images/foods/`。
  - 通过 Wikimedia Commons 官方 API 与 Openverse（rawpixel）筛选仅限商业友好无传染性许可（`CC0` / `Public domain` / `CC BY`，零 `NC`/`ND`/`SA`/`GFDL`）的真实摄影，并对每一张候选图完成人工视觉复核（剔除所有错图、水印、成品菜、品牌包装图），最终入库 **30 张** `560×420` 离线 WebP（合计 `914.4 KB`，平均 `30.5 KB/张`），实拍覆盖率如实为 **30 / 50（60.0%）**，其余 20 种保持原创占位图，绝不凑数。所有 30 张图片作者、许可与原始 URL 均已登记在 `docs/DATA_SOURCES.md`。
  - 升级 `FoodImage`（支持 `cacheWidth: 256/960` 控内存、`gaplessPlayback`、无崩溃缺图回退默认占位图），优化首页随机大图、食材库左侧缩略图、详情页大图、收藏列表及「从收藏中随机抽中」弹窗缩略图，并对长食材名称做 2 行换行/省略保护，确保不遮挡文本与按钮。
- **本地自动化验证结果**：
  - `flutter pub get`：通过（退出码 0）。
  - `flutter analyze`：**`No issues found!`**（退出码 0）。
  - `flutter test --reporter expanded`：**41 / 41 全部通过**（退出码 0，纯离线运行；覆盖原 32 项 + 新增 9 项清单配额、数据完整性、WebP 存在性与许可、分类随机、别名搜索、升级收藏兼容、离线解码、缺图回退与 375×667 1.5x 字号适配测试）。
- **合规边界与未执行项**：
  - 未修改 `codemagic.yaml`、Flutter SDK 版本（`3.47.9`）、签名引用或 `T3.6-IAP-01` 试用/内购业务规则。
  - 未执行阶段 C 其余 450 种食材核验、未推送 GitHub、未启动 Codemagic、未执行 iPhone 真机验证。

### 2.2 任务 `T3.6-IAP-01`：7 天试用与一次性永久买断 Pro 系统（2026-12-27，本地提交 `9a89074`，待推送）

- 已完成 `in_app_purchase 3.3.2` + `in_app_purchase_storekit 0.4.17+1` 接入、纯 Dart 168 小时状态机、不可绕过根门禁、首次试用页、到期全屏锁定页、隐私说明页与 Debug 隔离 7 项测试面板（详见 `docs/IAP_GUIDE.md` 与 `ADR-011`）。App Store Connect 真实商品 `com.yinzhipeng.fitnessfood.pro` 尚未创建。

### 2.3 任务 `T3.5-SIGN-01` 与 `flutter: 3.47.9` 锁定（2026-12-26，已推送 `a5370e2` → `527c915`）

- 已将手动签名证书引用修正为 `"测试证书"` 并将 Codemagic Flutter 版本锁定为 `3.47.9`，远端 `origin/main` 已同步至 `527c915`。

---

## 3. 已知问题与待处理状态

1. **本地 2 次提交待确认推送**：`9a89074`（`T3.6-IAP-01`）与本次 `T4.1-FOOD-01` 均仅在本地 `main` 分支，待用户确认后普通推送至 `origin/main`。
2. **阶段 B 仍有 20 种食材使用占位图（覆盖率 60.0%）**：本轮因 Openverse 匿名 API 触发限流（HTTP 429）且部分 Commons 候选为菜肴/不符食材被人工复核否决，坚持「宁缺毋滥」保留优雅占位图，待阶段 C 通过合规开源图库或自拍继续补齐。
3. **阶段 C 剩余 450 种食材待分批核验**：后续按 `50 → 150 → 300 → 500` 分批引入 USDA /《中国食物成分表》权威数据与对应实拍 WebP。
4. **App Store Connect 商品与真机验收待办**：需按 `docs/IAP_GUIDE.md` 创建 `com.yinzhipeng.fitnessfood.pro` 并通过 Codemagic `ios-adhoc-manual` 打包后在已注册 iPhone 上完成真机与 Sandbox 实测。

---

## 4. 下一步操作（待用户确认与执行）

1. 确认是否将本地 `T3.6-IAP-01` 与 `T4.1-FOOD-01` 提交普通推送至 GitHub `origin/main`。
2. 确认是否触发 Codemagic `ios-adhoc-manual` 打包真机验收 50 种食材、真实图片展示效果及 7 天试用/锁定流程。
3. 如继续扩库，按 `docs/FOOD_CATALOG_500.md` 进入 `T4.1-FOOD-01` 阶段 C（`50 → 150 → 300 → 500` 营养核验与实拍 WebP 补齐）。
