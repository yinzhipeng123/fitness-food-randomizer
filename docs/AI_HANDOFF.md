# AI 交接文档（AI_HANDOFF）— 今天吃点啥

- **最后更新**：2026-12-28
- **唯一有效本地开发目录**：`C:\PycharmProjects\fitness_food_randomizer`（**今后所有 AI Agent、Git、Flutter 与 Codemagic 操作均必须以此英文目录为准**）
- **当前阶段**：Phase 1–3、`T3.5-PUSH-01`、`T3.5-SIGN-01`、`527c915`、`T3.6-IAP-01`（`9a89074`）、`T4.1-FOOD-01`（`0fc1ce1`，已推送至 `origin/main` 并经用户 50 食材真机初步验收认可）均已完成；**本次已完成任务 `T4.1-FOOD-02`（食材库从 50 种扩容至 100 种经 USDA 官方核验单食材 + 100/100 商业合规离线真实 WebP 图片全覆盖 + 虾类/牛里脊/西兰花等 USDA 引用修正 + 50→100 收藏/历史/时间戳零丢失升级测试 + `flutter analyze` 0 issues + `flutter test` 41/41 全部通过）**，已在本地 `main` 分支提交，按项目既有 Git 工作流待用户确认后普通推送至 `origin/main`。

---

## 1. 环境与关键配置快照

| 配置项 | 当前值 | 备注 |
|---|---|---|
| 唯一本地开发目录 | `C:\PycharmProjects\fitness_food_randomizer` | 纯英文路径，原旧中文目录已彻底删除 |
| 本地 Flutter / Dart SDK | Flutter `3.47.9` (stable) / Dart `3.13.7` | SDK 位于 `D:\tools\flutter\bin` |
| Codemagic 环境与签名 | `mac_mini_m2`、`flutter: 3.47.9`、`xcode: latest`、证书 `"测试证书"`、描述文件 `fitness_food_adhoc_profile` | `codemagic.yaml` 保持零改动，未触发云端构建 |
| Git 分支与 Remote | 当前分支 `main`（追踪 `origin/main`）；`origin` → `https://github.com/yinzhipeng123/fitness-food-randomizer.git` | 远端 `origin/main` 为 `0fc1ce1`；本地 `main` 领先 1 次 `T4.1-FOOD-02` 提交，待用户确认后普通推送 |
| 推送网络备注 | Windows 本机代理 `http://127.0.0.1:10808`（不修改系统代理或全局 Git 配置） | 直连受限时仅在单次 `git push` 使用 `-c http.proxy=http://127.0.0.1:10808` |
| App Display Name / Bundle ID | `今天吃点啥` / `com.yinzhipeng.fitnessfood`（iOS Deployment Target `15.0`） | 保持不变 |
| 当前活跃食材库与图片覆盖 | **100 种**已核验活跃食材（`3.0.0-batch100`）/ **500 种**结构化规划总清单（余 400 种 `pending_verification` 未导入）；真实实拍 WebP **100 / 100（100.0%）** | **0 种活跃食材依赖占位图**；全部 100 张经逐图视觉确认与商业许可核查 |
| 当前离线食材资产实测体积 | 100 张 `560×420` WebP **`2,908.3 KB`（`2.84 MB`，均值 `29.1 KB/张`）** + `foods_v1.json` **`305.2 KB`** + 安全回退占位图 `5.7 KB` = **`~3.14 MB`** | 离线秒开、无网络依赖、IPA 增量极可控 |

---

## 2. 本次任务完成记录：`T4.1-FOOD-02`（2026-12-28）

### 2.1 食材库扩容（50 种 → 100 种）与 USDA 官方数据核验
- **保留全部既有 50 种稳定 ID、中文名与分类归属**，按 500 总规划 8 大分类精确 1/5 等比配额新增 50 种独立健康单食材，总数达 **100 种**（零重复、零复合菜品/菜谱）：
  - 肉禽与蛋类 `13`（既有 7 + 新增 6）
  - 鱼虾与海鲜 `12`（既有 6 + 新增 6）
  - 蔬菜与菌菇 `22`（既有 11 + 新增 11）
  - 水果与莓类 `17`（既有 8 + 新增 9）
  - 全谷物与薯类 `11`（既有 6 + 新增 5）
  - 豆类及豆制品 `9`（既有 4 + 新增 5）
  - 坚果与种子 `7`（既有 4 + 新增 3）
  - 乳制品及其他 `9`（既有 4 + 新增 5）
- **USDA FoodData Central 官方原始数据全量核验与引用修正**：
  - 直接对照美国农业部官方公有领域完整 JSON（SR Legacy 2018-04 + Foundation Foods 2024-10-31）核对全部 100 种食材每 100g 生熟态数值，缺失项保持 `null`（如鲜虾仁及熟板栗 `fiberG: null`）。
  - 修正既有 6 处引用问题：
    1. `food_shrimp`（鲜虾仁）：由错位 `#175180/#175181`（其中 `#175181` 实为溪红点鲑）精确修正为 **`#175179`（生，NDB 15270）** / **`#175180`（熟，NDB 15271）**。
    2. `food_beef_tenderloin`（牛里脊）：由混合部位熟肉 `#170208/#170209` 精确修正为牛里脊纯瘦肉 **`#171767`（生，NDB 23372）** / **`#170641`（烤熟，NDB 13442）**。
    3. `food_broccoli`（西兰花）熟态：由冷冻 `#170380` 精确对齐至新鲜水煮 **`#169967`（NDB 11091）**。
    4. `food_pork_tenderloin`（猪里脊）熟态：补齐 FDC **`#168250`**。
    5. `food_sweet_corn`（甜玉米）熟态：补齐 FDC **`#169999`** 与精确纤维 `2.4g`。
    6. `food_lowfat_milk`（低脂纯牛奶）：由失效 `#746753` 统一修正为 SR Legacy **`#170872`（NDB 01082）**。
- `docs/catalog/food_catalog_500.json` 与 `docs/FOOD_CATALOG_500.md` 同步更新为 `100` 已核验 + `400` `pending_verification`（不提前导入剩余 400 种）。

### 2.2 100 / 100 真实食材摄影全覆盖与完整版权登记
- 为原有 50 种中缺失实拍的 20 种与新增 50 种全部补齐真实单食材摄影（新增 70 张 + 保留原 30 张 = **100 张** `assets/images/foods/<id>.webp`，100% 统一 `560×420` WebP）。
- **严格商业许可合规（零 `NC`/`ND`/`SA`/`GFDL`）**：`CC0` / `CC0 1.0` **60 张**、`Public domain` **25 张**、`CC BY`（2.0/3.0/4.0）**15 张**（Wikimedia Commons 96 张、Openverse/rawpixel 3 张、FreeFoodPhotos.com 1 张）。
- **双重质检**：全部 70 张新增图片均经人工逐图视觉复核（剔除错图、菜肴、水印、包装图、重复图，并对 5 张白底影棚宽图做了留白居中优化），且 100 张图均经 Pillow 解码校验尺寸与格式。
- `docs/DATA_SOURCES.md` 已完整登记全部 100 种食材 USDA 编号与官方查询链接，以及全部 100 张图片的 6 项版权溯源信息（食材 ID、图片文件名、作者、许可证类型、许可证来源链接、原始图片来源 URL）。

### 2.3 数据库无损升级与自动化验证结果
- `DatabaseSeeder` 维持事务内原位 `UPDATE` + `INSERT`（绝不删库重装、绝不使用 `INSERT OR REPLACE` 触发级联删除），并在 `test/data/sqlite_repositories_test.dart` 新增 `2.0.0-batch50` → `3.0.0-batch100` 回归测试，严格断言既有收藏、抽取历史及精确 `drawn_at` 时间戳 100% 保留，新增 50 种可正常收藏与记录历史。
- **本地验证真实结果**：
  - `flutter pub get`：通过（退出码 0）。
  - `flutter analyze`：**`No issues found!`**（退出码 0，7.6s）。
  - `flutter test --reporter expanded`：**41 / 41 全部通过**（退出码 0，纯离线运行）。
- **严格边界核查**：未修改 `codemagic.yaml`、iOS 工程、Bundle ID、`lib/` 业务与 `T3.6-IAP-01` 7 天试用/内购逻辑；未触发 Codemagic、未提交 App Store 审核、无任何证书/私钥/敏感文件。

---

## 3. 历史已完成里程碑索引

- **`T4.1-FOOD-01`（`0fc1ce1`，已推送 `origin/main`）**：建立 500 种食材总清单、20→50 扩库、30/50 首批实拍 WebP 与 UI 升级。
- **`T3.6-IAP-01`（`9a89074`，已推送 `origin/main`）**：完成 7 天试用与一次性买断永久 Pro 架构、不可绕过门禁、StoreKit 接入代码与 Debug 隔离测试面板（详见 `docs/IAP_GUIDE.md`；App Store Connect 商品尚未创建）。
- **`T3.5-SIGN-01` & `527c915`（已推送 `origin/main`）**：修复 Codemagic 手动签名证书引用 `"测试证书"` 并锁定 `flutter: 3.47.9`。

---

## 4. 已知未完成项与下一步建议

1. **GitHub 推送待用户确认**：本次 `T4.1-FOOD-02` 已在本地 `main` 分支提交，按 `AGENTS.md` 规范等待用户确认后普通推送至 `origin/main`（不强推）。
2. **100 食材版 iPhone 真机验收未执行**：受本次任务限制未触发 Codemagic 构建，推送后由用户按需启动 `ios-adhoc-manual` 在真机验收 100 种食材与 100/100 实拍图效果及覆盖升级数据保留情况。
3. **App Store Connect 商品与 Sandbox 联调（`T3.6-IAP-01`）**：仍待按 `docs/IAP_GUIDE.md` 创建 `com.yinzhipeng.fitnessfood.pro` 后真机实测。
4. **阶段 C 剩余 400 种食材**：保持 `pending_verification` 未导入，后续按需分批推进（`100 → 200 → 300 → 500`）。
