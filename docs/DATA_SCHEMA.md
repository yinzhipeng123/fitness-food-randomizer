# 数据库 Schema 与种子数据规范 — 今天吃点啥

## 1. 设计目标

1. 所有分类均由数据库驱动，支持主分类与营养标签快捷筛选。
2. 同一食材的「生重 / 熟重 / 干重 / 可食部」作为营养状态附属在同一食材 ID 下，**绝不拆分成多条随机食材**。
3. 所有数值型营养素字段允许 `NULL`（未知），严禁将未知值自动写为 `0`。
4. 明确记录审核状态（`approved` / `draft` / `rejected`）、数据来源、版本号与最近核验日期；客户端只向用户展示与随机抽取 `approved` 记录。

---

## 2. SQLite 表结构（Schema Version 1）

### 2.1 `app_meta`（元数据表）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| `key` | TEXT | PRIMARY KEY | 元数据键（如 `seed_version`） |
| `value` | TEXT | NOT NULL | 元数据值（如 `1.0.0-starter20`） |

### 2.2 `categories`（分类与快捷筛选表）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY | 唯一分类 ID（如 `meat_poultry`、`high_protein`） |
| `name` | TEXT | NOT NULL | 完整中文分类名（如 `肉类与禽类`） |
| `short_name` | TEXT | NOT NULL | 胶囊栏短名称（如 `肉禽`、`高蛋白`） |
| `kind` | TEXT | NOT NULL | `primary`（主分类）或 `tag_filter`（标签快捷筛选） |
| `tag_key` | TEXT | NULL | 当 `kind='tag_filter'` 时对应的营养标签键（如 `high_protein`） |
| `sort_order` | INTEGER | NOT NULL | 展示排序 |
| `show_in_random_bar` | INTEGER | NOT NULL DEFAULT 1 | 是否显示在首页随机筛选栏（0/1） |
| `show_in_library_bar` | INTEGER | NOT NULL DEFAULT 1 | 是否显示在食材库筛选栏（0/1） |

### 2.3 `foods`（健康食材主表）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY | 全局唯一语义化稳定 ID（如 `food_chicken_breast`） |
| `name_zh` | TEXT | NOT NULL | 中文规范名称 |
| `name_en` | TEXT | NOT NULL | 英文名称 |
| `aliases_json` | TEXT | NOT NULL | JSON 字符串数组，常见别名（用于搜索） |
| `primary_category_id` | TEXT | NOT NULL | 外键 -> `categories(id)`（仅指向 `primary` 分类） |
| `portion_group` | TEXT | NOT NULL | 份量规则分组：`high_protein` / `staple` / `vegetable` / `fruit` / `nut_seed` / `dairy` / `legume` / `other` |
| `nutrition_tags_json` | TEXT | NOT NULL | JSON 字符串数组（如 `["high_protein","low_fat","muscle_friendly"]`） |
| `image_path` | TEXT | NOT NULL | 本地资源路径（WebP 优先）或统一占位路径 |
| `image_license` | TEXT | NOT NULL | 图片来源与许可说明 |
| `edible_part` | TEXT | NOT NULL | 可食部位说明（如 `去皮去骨鸡胸肉`、`可食果肉`） |
| `default_state_code` | TEXT | NOT NULL | 默认展示的营养状态编码（如 `raw` / `cooked` / `edible_raw` / `dry`） |
| `one_line_benefit` | TEXT | NOT NULL | 首页卡片一句话营养优势（≤ 36 字） |
| `key_vitamins_json` | TEXT | NOT NULL | 主要维生素列表（JSON 数组） |
| `key_minerals_json` | TEXT | NOT NULL | 主要矿物质列表（JSON 数组） |
| `featured_nutrients_json` | TEXT | NOT NULL | 特色营养成分列表（JSON 数组，如 Omega-3、花青素） |
| `why_recommended` | TEXT | NOT NULL | 为什么推荐 |
| `body_benefits` | TEXT | NOT NULL | 对身体的好处 |
| `fitness_value` | TEXT | NOT NULL | 对健身的价值 |
| `eating_suggestions` | TEXT | NOT NULL | 简单食用建议（非菜谱） |
| `precautions` | TEXT | NOT NULL | 食用注意事项 |
| `allergens_json` | TEXT | NOT NULL | 过敏原编码列表（JSON 数组，如 `["fish"]`、`["egg"]`） |
| `data_source` | TEXT | NOT NULL | 权威数据来源与条目匹配说明 |
| `data_version` | TEXT | NOT NULL | 数据集版本号（如 `v1.0.0`） |
| `last_verified_date` | TEXT | NOT NULL | 最近核验日期（ISO-8601 `YYYY-MM-DD`） |
| `review_status` | TEXT | NOT NULL | `approved` / `draft` / `rejected` |

### 2.4 `food_nutrition_states`（食材生熟与营养状态表）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY | 唯一状态 ID（如 `food_chicken_breast__raw`） |
| `food_id` | TEXT | NOT NULL | 外键 -> `foods(id)` |
| `state_code` | TEXT | NOT NULL | `raw`（生重）/ `cooked`（熟重）/ `dry`（干重）/ `edible_raw`（可食部鲜重）/ `ready_to_eat`（即食净重） |
| `state_label` | TEXT | NOT NULL | 中文状态展示名（如 `生重（去皮去骨）`、`水煮熟重`） |
| `weight_basis_label` | TEXT | NOT NULL | 克数后缀标识（如 `生重`、`熟重`、`干重`、`可食部鲜重`） |
| `yield_from_base` | REAL | NOT NULL DEFAULT 1.0 | 相对基准状态的重量换算系数（如生鸡胸 100g 煮熟约 75g，则熟态 `yield_from_base = 0.75`，基准生态为 `1.0`） |
| `energy_kcal` | REAL | NULL | 每 100g 能量（kcal），未知为 `NULL` |
| `protein_g` | REAL | NULL | 每 100g 蛋白质（g），未知为 `NULL` |
| `fat_g` | REAL | NULL | 每 100g 脂肪（g），未知为 `NULL` |
| `carbs_g` | REAL | NULL | 每 100g 碳水化合物（g），未知为 `NULL` |
| `fiber_g` | REAL | NULL | 每 100g 膳食纤维（g），未知为 `NULL` |
| `typical_serving_min_g` | REAL | NOT NULL | 常见合理单次下限（g，当前状态口径） |
| `typical_serving_max_g` | REAL | NOT NULL | 常见合理单次上限（g，当前状态口径） |
| `reference_note` | TEXT | NULL | 营养数据匹配备注（如 USDA FDC ID） |

索引：
- `idx_foods_category` ON `foods(primary_category_id)`
- `idx_foods_review_status` ON `foods(review_status)`
- `idx_food_states_food_id` ON `food_nutrition_states(food_id)`

### 2.5 `favorites`（本地收藏表）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| `food_id` | TEXT | PRIMARY KEY | 外键 -> `foods(id)` |
| `created_at` | INTEGER | NOT NULL | 收藏时间戳（UTC 毫秒） |

### 2.6 `random_history`（本地随机历史表）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| `id` | INTEGER | PRIMARY KEY AUTOINCREMENT | 自增主键 |
| `food_id` | TEXT | NOT NULL | 抽中的食材 ID |
| `category_filter_id` | TEXT | NULL | 当时选择的分类/筛选 ID（`NULL` 表示全部） |
| `drawn_at` | INTEGER | NOT NULL | 抽取时间戳（UTC 毫秒） |

保留策略：每次写入新记录后自动裁剪，仅保留本地最近 **20 条**记录。

---

## 3. 过敏原标准编码字典

| 编码 | 中文名 | 典型覆盖食材 |
|---|---|---|
| `egg` | 鸡蛋 | 鸡蛋、蛋清、鹌鹑蛋 |
| `dairy` | 乳制品（牛奶/乳糖） | 纯牛奶、无糖酸奶、希腊酸奶、奶酪 |
| `fish` | 鱼类 | 三文鱼、鳕鱼、鲈鱼、金枪鱼 |
| `shellfish` | 甲壳与贝类海鲜 | 鲜虾、扇贝、青口、蟹 |
| `soy` | 大豆及豆制品 | 北豆腐、毛豆、豆浆、纳豆 |
| `tree_nut` | 树坚果 | 核桃、巴旦木、腰果、开心果 |
| `peanut` | 花生 | 花生 |
| `gluten` | 麸质谷物 | 燕麦（可能交叉接触标注）、全麦、大麦 |
| `sesame` | 芝麻 | 黑芝麻、白芝麻 |

---

## 4. 本地 JSON 种子结构（`assets/data/foods_v1.json`）

种子文件包含顶层字段：
- `seedVersion`：版本字符串（用于判断是否需要刷新 SQLite 只读目录）
- `categories`：分类数组
- `foods`：食材数组，每个食材内嵌 `states` 数组

数据校验规则（由单元测试强制守卫）：
1. 所有 `food.id` 全局唯一，无重复中文名称。
2. 每个 `approved` 食材必须至少包含 1 个 `state`，且 `default_state_code` 必须命中其中一个状态。
3. 所有能量/蛋白质/脂肪/碳水/纤维数值要么为 `null`，要么为非负合理值（无负数，能量不超过 950 kcal/100g）。
4. 文案字段不得包含禁用夸大词（如「直接增肌」「快速燃脂」「燃烧脂肪」「治疗疾病」「包治」「保证不掉肌肉」「替代训练」）。
5. 所有食材必须声明 `dataSource`、`dataVersion`、`lastVerifiedDate` 与 `imageLicense`。
