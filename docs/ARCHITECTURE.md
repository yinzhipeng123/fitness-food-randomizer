# 技术架构设计 — 今天吃点啥

## 1. 架构目标与原则

- **完全离线**：所有食材数据、图片资源、用户偏好、收藏与随机历史均保存在设备本地，无任何网络请求权限依赖。
- **严格分层**：UI（Presentation）、业务规则（Domain）、数据访问（Data）单向依赖，避免业务逻辑泄漏到 Widget。
- **确定性与可测试性**：营养计算引擎和随机推荐引擎均为纯 Dart 实现，不依赖 Flutter 引擎或 SQLite，可毫秒级运行完整单元测试。
- **克制选型**：只引入成熟、长期维护的基础包，避免重型框架与代码生成复杂度。

---

## 2. 依赖选型

| 包名 | 用途 | 选型理由 |
|---|---|---|
| `flutter` / `flutter_localizations` | 核心 UI 框架与中文本地化 | 官方 SDK，支持 Cupertino/Material 自适应体验 |
| `sqflite` | iOS / Android 本地 SQLite 数据库 | Flutter 生态最成熟的 SQLite 插件，离线查询与事务可靠 |
| `sqflite_common_ffi` | 桌面调试及单元测试环境下的 SQLite 实现 | 使数据库仓储测试可在 Windows/Linux/macOS CI 中直接运行真实 SQLite |
| `path` | 跨平台拼接数据库文件路径 | Dart 官方维护基础库 |
| `shared_preferences` | 轻量本地用户偏好、个人资料与隔离的试用/权益元数据存储 | 官方维护，支持测试环境 `setMockInitialValues` |
| `in_app_purchase` / `in_app_purchase_storekit` | Apple StoreKit 2 一次性非消耗型内购、价格查询、恢复购买与退款撤销核验（`T3.6-IAP-01`） | Flutter 官方生态维护，原生支持 iOS SwiftPM 与 StoreKit 2 `currentEntitlements` |

不接入任何自建后端网络库（`http`/`dio`）、广告 SDK、分析/埋点 SDK 或账号认证 SDK。

---

## 3. 分层目录结构

```text
lib/
├── main.dart                                # 应用入口、依赖装配与初始化
├── app/
│   ├── app.dart                             # MaterialApp、主题与中文本地化配置
│   └── app_dependencies.dart                # 轻量依赖注入容器（DB、Repos、Services、Controllers）
├── core/
│   ├── constants/
│   │   ├── app_constants.dart               # 全局常量、默认配置、过敏原字典
│   │   └── entitlement_constants.dart       # 试用 168h 与内购商品标识常量（T3.6-IAP-01）
│   └── utils/
│       └── number_formatters.dart           # 数值、克数与未知值安全格式化
├── domain/                                  # 【纯 Dart 层：零 Flutter / SQLite / StoreKit 依赖】
│   ├── entities/
│   │   ├── category.dart                    # 数据库驱动的分类与标签筛选项
│   │   ├── entitlement.dart                 # 试用状态机枚举、商品信息、验证权益与快照模型
│   │   ├── food.dart                        # 食材主实体（含审核状态、来源、文案、过敏原）
│   │   ├── food_nutrition_state.dart        # 生/熟/干/可食部状态与每 100g 营养成分（可空）
│   │   ├── nutrition_portion_result.dart    # 个性化参考食用量及透明计算解释
│   │   ├── random_history_entry.dart        # 随机历史记录实体
│   │   └── user_profile.dart                # 用户资料、健身目标、过敏原、不喜欢/排除项
│   ├── repositories/
│   │   ├── entitlement_storage_repository.dart # 独立试用/已验证权益持久化接口
│   │   ├── food_repository.dart             # 分类与食材查询接口
│   │   ├── purchase_service.dart            # 平台内购与权益核验服务接口
│   │   ├── user_data_repository.dart        # 收藏、随机历史接口
│   │   └── user_preferences_repository.dart # 个人资料、主题、引导状态接口
│   └── services/
│       ├── nutrition_calculator.dart        # 营养规则引擎（分品类单次参考份量 + 生熟换算 + 折算）
│       ├── food_randomizer.dart             # 随机推荐引擎（过滤、防连重、目标加权、多样性平衡）
│       └── trial_entitlement_engine.dart    # 纯 Dart 168h 试用与防时钟回调状态机
├── data/                                    # 【数据访问与平台服务层】
│   ├── database/
│   │   ├── app_database.dart                # SQLite 打开、建表、版本迁移与事务管理
│   │   └── database_seeder.dart             # 从本地 JSON 资源增量/幂等初始化核验食材库
│   ├── repositories/
│   │   ├── shared_prefs_entitlement_storage_repository.dart # 独立键名 + 校验和权益存储
│   │   ├── sqlite_food_repository.dart      # 分类、搜索、详情、筛选查询
│   │   ├── sqlite_user_data_repository.dart # 收藏与最近 20 条随机历史持久化
│   │   └── shared_prefs_user_preferences_repository.dart
│   └── services/
│       ├── storekit_purchase_service.dart   # 官方 in_app_purchase / StoreKit 2 生产实现
│       └── mock_purchase_service.dart       # 仅测试与 Debug 隔离使用的模拟实现
└── presentation/                            # 【表现层】
    ├── controllers/
    │   ├── app_controller.dart              # 食材与个人资料全局状态协调（ChangeNotifier）
    │   └── entitlement_controller.dart      # 试用生命周期、购买/恢复与 Debug 隔离控制器
    ├── theme/
    │   └── app_theme.dart                   # 奶油白浅色主题 + 深色模式 + 字体排版规范
    ├── widgets/
    │   ├── category_filter_bar.dart         # 数据库驱动的分类胶囊栏
    │   ├── debug_entitlement_sheet.dart     # 仅 Debug 可见的 7 项试用/购买模拟面板
    │   ├── food_image.dart                  # 食材图片展示（支持真实 WebP 与优雅统一占位）
    │   ├── nutrition_table_card.dart        # 清晰营养数据表格（自动区分未知值与 0）
    │   └── empty_state_view.dart            # 统一友好空状态组件
    └── pages/
        ├── entitlement/                     # 权益校验页、首次试用介绍页、到期锁定页、隐私与购买说明页
        ├── shell/main_shell_page.dart       # 底部 4 Tab 导航与安全区适配
        ├── onboarding/onboarding_page.dart  # 首次启动轻量资料引导
        ├── random/random_home_page.dart     # 首页：随机推荐与轻量可打断动画
        ├── library/food_library_page.dart   # 食材库：中/英文/别名搜索与分类筛选
        ├── favorites/favorites_page.dart    # 收藏列表与「收藏中随机」
        ├── profile/profile_page.dart        # 我的：资料编辑、过滤管理、隐私说明与重置
        └── detail/food_detail_page.dart     # 食材详情：12 项完整信息与生熟状态切换
```

---

## 4. 数据流与交互链路

```mermaid
flowchart TD
    UI["Presentation (Pages & Widgets)"] --> CTRL["AppController (ChangeNotifier)"]
    CTRL --> RAND["FoodRandomizer (Domain Service)"]
    CTRL --> CALC["NutritionCalculator (Domain Service)"]
    CTRL --> FOOD_REPO["FoodRepository (Interface)"]
    CTRL --> DATA_REPO["UserDataRepository (Interface)"]
    CTRL --> PREF_REPO["UserPreferencesRepository (Interface)"]

    FOOD_REPO -.-> SQL_FOOD["SqliteFoodRepository"]
    DATA_REPO -.-> SQL_DATA["SqliteUserDataRepository"]
    PREF_REPO -.-> SP_PREF["SharedPrefsUserPreferencesRepository"]

    SQL_FOOD --> DB["AppDatabase (SQLite)"]
    SQL_DATA --> DB
    SEED["assets/data/foods_v1.json"] --> DB
```

### 关键机制

1. **离线启动与种子校验**：
   - 应用启动时打开本地 SQLite 数据库。
   - 检查 `meta` 表中的 `seed_version`：首次启动或升级到新版食材包时，在单个事务内幂等写入 `categories`、`foods`、`food_nutrition_states` 表；用户自己的 `favorites`、`random_history` 表完全保留不被清空。
2. **数据驱动分类**：
   - 首页随机筛选栏和食材库筛选栏统一读取 `FoodRepository.getCategories()`，通过 `kind` 字段区分主分类（`primary`）与营养标签快捷组（`tag_filter`，如「高蛋白」），杜绝在多页面硬编码分类数组。
3. **生熟状态统一建模**：
   - 同一食材（如「鸡胸肉」）在 `foods` 表只有一条主记录，防止重复占用随机名额；其「生重」「水煮熟重」在 `food_nutrition_states` 表中以一对多关联，通过 `yield_factor` 支持双向生熟重量换算与对应营养重算。
4. **本地数据一键清除**：
   - 「我的」页执行清除数据时，原子清空 `favorites`、`random_history` 表并重置 `SharedPreferences` 个人资料为默认值，保留只读食材库数据，保障清除后应用立即可用。
