# 营养数据来源与图片许可登记表 — 今天吃点啥

## 1. 权威营养数据参考原则

1. 本项目所有食材的宏量营养素与微量营养素信息均优先参考公开权威营养数据库与膳食指南：
   - **USDA FoodData Central (Foundation Foods / SR Legacy)** — 美国农业部公有领域（Public Domain / CC0）营养数据，支持离线合法再分发并注明出处。
   - **《中国食物成分表（标准版第 6 版）》** — 用于核对本土食材常见可食部位与食用口径；严禁整表照搬受版权保护原文，所有通俗解读文案均由本项目独立撰写。
   - **《中国居民膳食指南（2022）》** — 用于蔬菜、水果、全谷物、薯类、大豆、坚果及奶制品的每日建议摄入区间。
   - **国际运动营养学会（ISSN）蛋白质立场声明** — 用于健康健身成年人每日蛋白质参考区间。
2. **数据严谨与合规约束**：
   - 禁止未经授权抓取商业营养平台或受版权限制数据库。
   - 缺失的营养素数据必须明确为 `null`（未知），严禁自动写为 `0`。
   - 500 种食材总清单与分批核验机制见 [`docs/FOOD_CATALOG_500.md`](FOOD_CATALOG_500.md) 与 [`docs/catalog/food_catalog_500.json`](catalog/food_catalog_500.json)（当前阶段 A 已建成 500 种无重复单食材清单；其中 50 种已核验进入应用种子库，其余 450 种明确标记 `pending_verification`，不展示任何虚构营养数据）。

---

## 2. 阶段 B 首批 50 种已核验食材来源记录（`2.0.0-batch50`，任务 `T4.1-FOOD-01`）

最近核验日期：`2026-12-27`

| # | ID | 中文名 | 主分类 | 主参考来源与条目匹配（每 100g 口径） | 营养状态覆盖 | 图片状态 | 审核状态 |
|---:|---|---|---|---|---|---|---|
| 1 | `food_chicken_breast` | 鸡胸肉 | 肉禽与蛋类 | USDA FDC SR Legacy #171077 (生) / #171477 (熟) | 生重 / 熟重 | 实拍 WebP | approved |
| 2 | `food_beef_tenderloin` | 牛里脊 | 肉禽与蛋类 | USDA FDC SR Legacy #170208 (生) / #170209 (熟) | 生重 / 熟重 | 实拍 WebP | approved |
| 3 | `food_egg` | 鸡蛋 | 肉禽与蛋类 | USDA FDC SR Legacy #173424 (水煮) / #171287 (生) | 熟重 / 生重 | 实拍 WebP | approved |
| 4 | `food_salmon` | 三文鱼 | 鱼虾与海鲜 | USDA FDC SR Legacy #175167 (生) / #175168 (熟) | 生重 / 熟重 | 实拍 WebP | approved |
| 5 | `food_shrimp` | 鲜虾仁 | 鱼虾与海鲜 | USDA FDC SR Legacy #175180 (生) / #175181 (熟) | 生重 / 熟重 | 实拍 WebP | approved |
| 6 | `food_cod` | 真鳕鱼 | 鱼虾与海鲜 | USDA FDC SR Legacy #171955 (生) / #171956 (熟) | 生重 / 熟重 | 占位图（待补） | approved |
| 7 | `food_broccoli` | 西兰花 | 蔬菜与菌菇 | USDA FDC SR Legacy #170379 (生) / #170380 (熟) | 生重 / 熟重 | 实拍 WebP | approved |
| 8 | `food_spinach` | 菠菜 | 蔬菜与菌菇 | USDA FDC SR Legacy #168462 (生) / #168463 (熟) | 生重 / 熟重 | 占位图（待补） | approved |
| 9 | `food_shiitake` | 鲜香菇 | 蔬菜与菌菇 | USDA FDC SR Legacy #169242 (鲜) | 生重 | 实拍 WebP | approved |
| 10 | `food_strawberry` | 草莓 | 水果与莓类 | USDA FDC Foundation/SR Legacy #167762 | 可食部鲜重 | 实拍 WebP | approved |
| 11 | `food_blueberry` | 蓝莓 | 水果与莓类 | USDA FDC SR Legacy #171711 | 可食部鲜重 | 实拍 WebP | approved |
| 12 | `food_raspberry` | 树莓 | 水果与莓类 | USDA FDC SR Legacy #167755 | 可食部鲜重 | 实拍 WebP | approved |
| 13 | `food_oats` | 燕麦片 | 全谷物与薯类 | USDA FDC SR Legacy #173904 (干) / #173905 (熟) | 干重 / 熟重 | 实拍 WebP | approved |
| 14 | `food_sweet_potato` | 红薯 | 全谷物与薯类 | USDA FDC SR Legacy #168482 (生) / #168483 (熟) | 生重 / 熟重 | 实拍 WebP | approved |
| 15 | `food_brown_rice` | 糙米 | 全谷物与薯类 | USDA FDC SR Legacy #169703 (干) / #169704 (熟) | 熟重 / 干重 | 实拍 WebP | approved |
| 16 | `food_firm_tofu` | 北豆腐 | 豆类及豆制品 | USDA FDC SR Legacy #172475 (Firm Tofu) | 鲜重 | 占位图（待补） | approved |
| 17 | `food_edamame` | 毛豆仁 | 豆类及豆制品 | USDA FDC SR Legacy #168411 (Edamame, prepared) | 熟重（去壳） | 占位图（待补） | approved |
| 18 | `food_walnut` | 核桃仁 | 坚果与种子 | USDA FDC SR Legacy #170187 (English Walnuts) | 干重 | 实拍 WebP | approved |
| 19 | `food_almond` | 原味巴旦木 | 坚果与种子 | USDA FDC SR Legacy #170567 (Almonds) | 干重 | 实拍 WebP | approved |
| 20 | `food_greek_yogurt` | 无糖希腊酸奶 | 乳制品及其他 | USDA FDC SR Legacy #170903 (Plain Lowfat Greek Yogurt) | 即食净重 | 占位图（待补） | approved |
| 21 | `food_chicken_thigh` | 去皮鸡腿肉 | 肉禽与蛋类 | USDA FDC SR Legacy #173627 (生) / #172388 (烤熟) | 生重 / 熟重 | 占位图（待补） | approved |
| 22 | `food_pork_tenderloin` | 猪里脊 | 肉禽与蛋类 | USDA FDC SR Legacy #168249 (生) / NDB 10061 (烤熟) | 生重 / 熟重 | 占位图（待补） | approved |
| 23 | `food_turkey_breast` | 火鸡胸肉 | 肉禽与蛋类 | USDA FDC SR Legacy #171098 (生) / #171496 (烤熟) | 生重 / 熟重 | 占位图（待补） | approved |
| 24 | `food_quail_egg` | 鹌鹑蛋 | 肉禽与蛋类 | USDA FDC SR Legacy #172191 (Quail Egg, raw) | 可食净重 | 实拍 WebP | approved |
| 25 | `food_tuna` | 金枪鱼 | 鱼虾与海鲜 | USDA FDC SR Legacy #173706 (生) / #173707 (干热烹熟) | 生重 / 熟重 | 占位图（待补） | approved |
| 26 | `food_sea_bass` | 鲈鱼 | 鱼虾与海鲜 | USDA FDC SR Legacy #175142 (生) / #173694 (烹熟) | 生重 / 熟重 | 实拍 WebP | approved |
| 27 | `food_scallop` | 扇贝肉 | 鱼虾与海鲜 | USDA FDC SR Legacy #174220 (生) / #167742 (清蒸熟) | 生重 / 熟重 | 占位图（待补） | approved |
| 28 | `food_asparagus` | 芦笋 | 蔬菜与菌菇 | USDA FDC SR Legacy #168389 (生) / #168390 (水煮熟) | 生重 / 熟重 | 实拍 WebP | approved |
| 29 | `food_kale` | 羽衣甘蓝 | 蔬菜与菌菇 | USDA FDC SR Legacy #168421 (Kale, raw) | 生重 | 实拍 WebP | approved |
| 30 | `food_tomato` | 番茄 | 蔬菜与菌菇 | USDA FDC SR Legacy #170457 (Tomatoes, red, ripe, raw) | 可食部鲜重 | 实拍 WebP | approved |
| 31 | `food_cucumber` | 黄瓜 | 蔬菜与菌菇 | USDA FDC SR Legacy #168409 (Cucumber, with peel, raw) | 可食部鲜重 | 实拍 WebP | approved |
| 32 | `food_carrot` | 胡萝卜 | 蔬菜与菌菇 | USDA FDC SR Legacy #170393 (Carrots, raw) | 生重 | 实拍 WebP | approved |
| 33 | `food_purple_cabbage` | 紫甘蓝 | 蔬菜与菌菇 | USDA FDC SR Legacy #169977 (Cabbage, red, raw) | 生重 | 占位图（待补） | approved |
| 34 | `food_white_button_mushroom` | 白口蘑 | 蔬菜与菌菇 | USDA FDC SR Legacy #169251 (Mushrooms, white, raw) | 生重 | 占位图（待补） | approved |
| 35 | `food_okra` | 秋葵 | 蔬菜与菌菇 | USDA FDC SR Legacy #169260 (Okra, raw) | 生重 | 实拍 WebP | approved |
| 36 | `food_avocado` | 牛油果 | 水果与莓类 | USDA FDC SR Legacy #171705 (Avocados, raw) | 可食部鲜重 | 占位图（待补） | approved |
| 37 | `food_banana` | 香蕉 | 水果与莓类 | USDA FDC SR Legacy #173944 (Bananas, raw) | 可食部鲜重 | 占位图（待补） | approved |
| 38 | `food_apple` | 苹果 | 水果与莓类 | USDA FDC SR Legacy #171688 (Apples, raw, with skin) | 可食部鲜重 | 实拍 WebP | approved |
| 39 | `food_kiwifruit` | 猕猴桃 | 水果与莓类 | USDA FDC SR Legacy #168153 (Kiwifruit, green, raw) | 可食部鲜重 | 实拍 WebP | approved |
| 40 | `food_grapefruit` | 西柚 | 水果与莓类 | USDA FDC SR Legacy #174673 (Grapefruit, pink and red, raw) | 可食部鲜重 | 占位图（待补） | approved |
| 41 | `food_quinoa` | 藜麦 | 全谷物与薯类 | USDA FDC SR Legacy #168874 (干) / #168917 (熟) | 熟重 / 干重 | 占位图（待补） | approved |
| 42 | `food_sweet_corn` | 甜玉米 | 全谷物与薯类 | USDA FDC SR Legacy #169998 (生粒) / NDB 11168 (煮熟粒) | 熟重（净粒） / 生重（净粒） | 实拍 WebP | approved |
| 43 | `food_potato` | 土豆 | 全谷物与薯类 | USDA FDC SR Legacy #170026 (生) / #170438 (带皮煮熟去皮) | 生重 / 熟重 | 实拍 WebP | approved |
| 44 | `food_chickpea` | 鹰嘴豆 | 豆类及豆制品 | USDA FDC SR Legacy #173757 (熟) / #173756 (干) | 熟重 / 干重 | 实拍 WebP | approved |
| 45 | `food_black_bean` | 黑豆 | 豆类及豆制品 | USDA FDC SR Legacy #173735 (熟) / #173734 (干) | 熟重 / 干重 | 占位图（待补） | approved |
| 46 | `food_chia_seed` | 奇亚籽 | 坚果与种子 | USDA FDC SR Legacy #170554 (Chia seeds, dried) | 干重 | 实拍 WebP | approved |
| 47 | `food_pumpkin_seed` | 南瓜籽仁 | 坚果与种子 | USDA FDC SR Legacy #170556 (Pumpkin seed kernels, dried) | 干重 | 占位图（待补） | approved |
| 48 | `food_lowfat_milk` | 低脂纯牛奶 | 乳制品及其他 | USDA FDC SR Legacy / Foundation (NDB 01082 / FDC #746753, 1%) | 即饮净重 | 实拍 WebP | approved |
| 49 | `food_cottage_cheese` | 低脂茅屋奶酪 | 乳制品及其他 | USDA FDC SR Legacy #173417 (Cottage cheese, lowfat 1%) | 即食净重 | 占位图（待补） | approved |
| 50 | `food_extra_virgin_olive_oil` | 特级初榨橄榄油 | 乳制品及其他 | USDA FDC SR Legacy #171413 (Olive oil) | 净重 | 占位图（待补） | approved |

### 覆盖校验（诚实口径）

- **当前应用已核验可用食材**：**50 种**（保留全部原 20 种稳定 ID，向后兼容既有收藏与随机历史；`food_egg` 归类对齐至 `meat_poultry` 肉禽与蛋类）。
- **阶段 B 8 大主分类分布**：肉禽与蛋类 7、鱼虾海鲜 6、蔬菜菌菇 11、水果莓类 8、全谷物与薯类 6、豆类及豆制品 4、坚果与种子 4、乳制品及其他 4，合计 **50** 种。
- **阶段 A 500 种规划总清单**：共 **500** 种独立食材（肉禽与蛋类 65、鱼虾海鲜 60、蔬菜菌菇 110、水果莓类 85、全谷物与薯类 55、豆类及豆制品 45、坚果与种子 35、乳制品及其他 45），其中 50 种为 `verified`，450 种为 `pending_verification`（待阶段 C 分批核验，无任何虚构营养数值）。
- **真实图片覆盖率**：当前 **30 / 50（60.0%）** 活跃食材已接入经人工视觉复核与商业许可审核的真实食物摄影 WebP，占 500 种总规划的 **30 / 500（6.0%）**；其余 20 种活跃食材宁缺毋滥，统一使用原创离线占位图 `assets/images/placeholder_food.webp`，不混入错误食材、带水印、成品菜肴或有版权风险的图片。

---

## 3. 图片资产许可登记表

### 3.1 许可筛选红线

- **仅允许**：`CC0 1.0`、`Public domain`、`CC BY`（2.0 / 3.0 / 4.0，保留清晰署名与来源链接）或本项目原创拍摄/绘制素材。
- **严禁入库**：`CC BY-NC`、`CC BY-ND`、`CC BY-SA`（传染性 Copyleft 风险）、`GFDL`、未知许可、搜索引擎直接抓取图、带水印/品牌包装图、与目标食材不符的图或成品复合菜肴图。
- 所有 30 张入库实拍图均统一规范为 `560×420`（4:3）WebP 压缩格式（平均约 `30.5 KB/张`，合计 `914.4 KB`），支持 100% 离线加载。

### 3.2 通用占位资源

| 文件路径 | 用途 | 格式与体积 | 作者 | 许可 | 来源说明 | 核验日期 |
|---|---|---|---|---|---|---|
| `assets/images/placeholder_food.webp` | 暂缺正式实拍图或异常回退时的统一离线占位图 | WebP (960×720, 5.7 KB) | 项目自有 | 100% 自有版权 | 本地脚本原创绘制，非卡通/非 Emoji | 2026-12-24 |

### 3.3 已核验真实食材摄影登记表（30 张，`T4.1-FOOD-01`）

| # | 文件路径 | 对应食材 | 格式与体积 | 作者 | 许可协议 | 原始来源与页面链接 | 核验日期 |
|---:|---|---|---|---|---|---|---|
| 1 | `assets/images/foods/food_almond.webp` | 原味巴旦木 | WebP (560×420, 47.1 KB) | Rafael Ortega Díaz | Public domain | [Wikimedia Commons: File:Almendras-rafax.JPG](https://commons.wikimedia.org/wiki/File:Almendras-rafax.JPG) | 2026-12-27 |
| 2 | `assets/images/foods/food_apple.webp` | 苹果 | WebP (560×420, 23.8 KB) | Krishnam Moosaddee krishnam_moosaddee | CC0 | [Wikimedia Commons: File:Apples 2016 (Unsplash).jpg](https://commons.wikimedia.org/wiki/File:Apples_2016_(Unsplash).jpg) | 2026-12-27 |
| 3 | `assets/images/foods/food_asparagus.webp` | 芦笋 | WebP (560×420, 22.6 KB) | Alabama Extension | CC0 | [Wikimedia Commons: File:Asparagus Prepped for Cooking.jpg](https://commons.wikimedia.org/wiki/File:Asparagus_Prepped_for_Cooking.jpg) | 2026-12-27 |
| 4 | `assets/images/foods/food_beef_tenderloin.webp` | 牛里脊 | WebP (560×420, 11.8 KB) | Openverse Contributor | CC0 1.0 | [Openverse (rawpixel): Beef steaks. Free food](https://www.rawpixel.com/image/5901728/beef-steaks-free-food-public-domain-cc0-photo) | 2026-12-27 |
| 5 | `assets/images/foods/food_blueberry.webp` | 蓝莓 | WebP (560×420, 9.4 KB) | Ryan Hagerty | Public domain | [Wikimedia Commons: File:Close up of cluster of ripened wild blueberries fruit.jpg](https://commons.wikimedia.org/wiki/File:Close_up_of_cluster_of_ripened_wild_blueberries_fruit.jpg) | 2026-12-27 |
| 6 | `assets/images/foods/food_broccoli.webp` | 西兰花 | WebP (560×420, 72.2 KB) | Jeffery Martin | CC0 | [Wikimedia Commons: File:Broccoli florets on ice.jpg](https://commons.wikimedia.org/wiki/File:Broccoli_florets_on_ice.jpg) | 2026-12-27 |
| 7 | `assets/images/foods/food_brown_rice.webp` | 糙米 | WebP (560×420, 98.4 KB) | Fumikas Sagisavas | CC0 | [Wikimedia Commons: File:Tricolor brown rice.jpg](https://commons.wikimedia.org/wiki/File:Tricolor_brown_rice.jpg) | 2026-12-27 |
| 8 | `assets/images/foods/food_carrot.webp` | 胡萝卜 | WebP (560×420, 37.5 KB) | Evan-Amos | Public domain | [Wikimedia Commons: File:Vegetable-Carrot-Bundle-wStalks.jpg](https://commons.wikimedia.org/wiki/File:Vegetable-Carrot-Bundle-wStalks.jpg) | 2026-12-27 |
| 9 | `assets/images/foods/food_chia_seed.webp` | 奇亚籽 | WebP (560×420, 33.2 KB) | MaRoKa ( Diskussion ) | CC0 | [Wikimedia Commons: File:Salvia hispanica seeds.jpg](https://commons.wikimedia.org/wiki/File:Salvia_hispanica_seeds.jpg) | 2026-12-27 |
| 10 | `assets/images/foods/food_chicken_breast.webp` | 鸡胸肉 | WebP (560×420, 12.0 KB) | kakyusei | CC0 | [Wikimedia Commons: File:Raw chicken slices.jpg](https://commons.wikimedia.org/wiki/File:Raw_chicken_slices.jpg) | 2026-12-27 |
| 11 | `assets/images/foods/food_chickpea.webp` | 鹰嘴豆 | WebP (560×420, 75.6 KB) | Fumikas Sagisavas | CC0 | [Wikimedia Commons: File:Chickpeas (1).jpg](https://commons.wikimedia.org/wiki/File:Chickpeas_(1).jpg) | 2026-12-27 |
| 12 | `assets/images/foods/food_cucumber.webp` | 黄瓜 | WebP (560×420, 12.0 KB) | Garitzko | Public domain | [Wikimedia Commons: File:Bended cucumber.jpg](https://commons.wikimedia.org/wiki/File:Bended_cucumber.jpg) | 2026-12-27 |
| 13 | `assets/images/foods/food_egg.webp` | 鸡蛋 | WebP (560×420, 13.9 KB) | safaritravelplus | CC0 | [Wikimedia Commons: File:A Tray Of Eggs.jpg](https://commons.wikimedia.org/wiki/File:A_Tray_Of_Eggs.jpg) | 2026-12-27 |
| 14 | `assets/images/foods/food_kale.webp` | 羽衣甘蓝 | WebP (560×420, 44.3 KB) | Forest and Kim Starr | CC BY 3.0 us | [Wikimedia Commons: File:Starr-170615-0243-Brassica oleracea-leaves kale-Hydroponics Town Sand Island-Midway Atoll (36223747971).jpg](https://commons.wikimedia.org/wiki/File:Starr-170615-0243-Brassica_oleracea-leaves_kale-Hydroponics_Town_Sand_Island-Midway_Atoll_(36223747971).jpg) | 2026-12-27 |
| 15 | `assets/images/foods/food_kiwifruit.webp` | 猕猴桃 | WebP (560×420, 17.0 KB) | rajucreddy | CC0 | [Wikimedia Commons: File:Kiwi Kaleidoscope Nature's Circular Elegance by Raju C Reddy.jpg](https://commons.wikimedia.org/wiki/File:Kiwi_Kaleidoscope_Nature%27s_Circular_Elegance_by_Raju_C_Reddy.jpg) | 2026-12-27 |
| 16 | `assets/images/foods/food_lowfat_milk.webp` | 低脂纯牛奶 | WebP (560×420, 5.4 KB) | www.Pixel.la Free Stock Photos | CC0 | [Wikimedia Commons: File:Milk (24299977096).jpg](https://commons.wikimedia.org/wiki/File:Milk_(24299977096).jpg) | 2026-12-27 |
| 17 | `assets/images/foods/food_oats.webp` | 燕麦片 | WebP (560×420, 12.9 KB) | Lemon tart | CC0 | [Wikimedia Commons: File:Yulaf ezmesi.jpg](https://commons.wikimedia.org/wiki/File:Yulaf_ezmesi.jpg) | 2026-12-27 |
| 18 | `assets/images/foods/food_okra.webp` | 秋葵 | WebP (560×420, 37.8 KB) | Bill Tarpenning | Public domain | [Wikimedia Commons: File:Bucket of raw okra pods.jpg](https://commons.wikimedia.org/wiki/File:Bucket_of_raw_okra_pods.jpg) | 2026-12-27 |
| 19 | `assets/images/foods/food_potato.webp` | 土豆 | WebP (560×420, 45.1 KB) | Scott Bauer, USDA ARS | Public domain | [Wikimedia Commons: File:Patates.jpg](https://commons.wikimedia.org/wiki/File:Patates.jpg) | 2026-12-27 |
| 20 | `assets/images/foods/food_quail_egg.webp` | 鹌鹑蛋 | WebP (560×420, 39.7 KB) | Openverse Contributor | CC0 1.0 | [Openverse (rawpixel): Free quail eggs image](https://www.rawpixel.com/image/5923894/photo-image-public-domain-food-free) | 2026-12-27 |
| 21 | `assets/images/foods/food_raspberry.webp` | 树莓 | WebP (560×420, 9.6 KB) | MartinThoma | CC0 | [Wikimedia Commons: File:3-himbeeren-2.jpg](https://commons.wikimedia.org/wiki/File:3-himbeeren-2.jpg) | 2026-12-27 |
| 22 | `assets/images/foods/food_salmon.webp` | 三文鱼 | WebP (560×420, 46.4 KB) | FULVIO_TOGNON | CC0 | [Wikimedia Commons: File:Raw salmon fillets.jpg](https://commons.wikimedia.org/wiki/File:Raw_salmon_fillets.jpg) | 2026-12-27 |
| 23 | `assets/images/foods/food_sea_bass.webp` | 鲈鱼 | WebP (560×420, 11.3 KB) | Olivier Dugornay | CC BY 4.0 | [Wikimedia Commons: File:Bar (Dicentrarchus labrax) (Ifremer 00735-84702) (cropped).jpg](https://commons.wikimedia.org/wiki/File:Bar_(Dicentrarchus_labrax)_(Ifremer_00735-84702)_(cropped).jpg) | 2026-12-27 |
| 24 | `assets/images/foods/food_shiitake.webp` | 鲜香菇 | WebP (560×420, 35.4 KB) | Wikimedia Commons Contributor | Public domain | [Wikimedia Commons: File:Lentinula edodes USDA.jpg](https://commons.wikimedia.org/wiki/File:Lentinula_edodes_USDA.jpg) | 2026-12-27 |
| 25 | `assets/images/foods/food_shrimp.webp` | 鲜虾仁 | WebP (560×420, 49.9 KB) | Openverse Contributor | CC0 1.0 | [Openverse (rawpixel): Free delicious prawns image](https://www.rawpixel.com/image/5901218/photo-image-public-domain-nature-food) | 2026-12-27 |
| 26 | `assets/images/foods/food_strawberry.webp` | 草莓 | WebP (560×420, 18.6 KB) | rumpleteaser from Nagoya, Japan | CC BY 2.0 | [Wikimedia Commons: File:Berries (6088088987).jpg](https://commons.wikimedia.org/wiki/File:Berries_(6088088987).jpg) | 2026-12-27 |
| 27 | `assets/images/foods/food_sweet_corn.webp` | 甜玉米 | WebP (560×420, 30.8 KB) | The original Uploader was wstoakLL at English Wikipedia | Public domain | [Wikimedia Commons: File:VegCorn.jpg](https://commons.wikimedia.org/wiki/File:VegCorn.jpg) | 2026-12-27 |
| 28 | `assets/images/foods/food_sweet_potato.webp` | 红薯 | WebP (560×420, 17.4 KB) | Fructibus | CC0 | [Wikimedia Commons: File:Curved sweet potato 2017 A1.jpg](https://commons.wikimedia.org/wiki/File:Curved_sweet_potato_2017_A1.jpg) | 2026-12-27 |
| 29 | `assets/images/foods/food_tomato.webp` | 番茄 | WebP (560×420, 11.4 KB) | GTSPACE | CC0 | [Wikimedia Commons: File:Burmese Tomatoes.jpg](https://commons.wikimedia.org/wiki/File:Burmese_Tomatoes.jpg) | 2026-12-27 |
| 30 | `assets/images/foods/food_walnut.webp` | 核桃仁 | WebP (560×420, 11.9 KB) | Potkettle | CC BY 3.0 | [Wikimedia Commons: File:Whole walnut kernel and shell.jpg](https://commons.wikimedia.org/wiki/File:Whole_walnut_kernel_and_shell.jpg) | 2026-12-27 |
