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

---

## 2. 第一批 20 种已核验示例食材来源记录（`1.0.0-starter20`）

最近核验日期：`2026-12-24`

| # | ID | 中文名 | 主分类 | 主参考来源与条目匹配 | 营养状态覆盖 | 审核状态 |
|---:|---|---|---|---|---|---|
| 1 | `food_chicken_breast` | 鸡胸肉 | 肉类与禽类 | USDA FDC SR Legacy #171077 (生) / #171477 (熟) | 生重 / 熟重 | approved |
| 2 | `food_beef_tenderloin` | 牛里脊 | 肉类与禽类 | USDA FDC SR Legacy #170208 (生) / #170209 (熟) | 生重 / 熟重 | approved |
| 3 | `food_egg` | 鸡蛋 | 乳制品与蛋类 | USDA FDC SR Legacy #173424 (水煮) / #171287 (生) | 熟重 / 生重 | approved |
| 4 | `food_salmon` | 三文鱼 | 鱼虾与海鲜 | USDA FDC SR Legacy #175167 (生) / #175168 (熟) | 生重 / 熟重 | approved |
| 5 | `food_shrimp` | 鲜虾仁 | 鱼虾与海鲜 | USDA FDC SR Legacy #175180 (生) / #175181 (熟) | 生重 / 熟重 | approved |
| 6 | `food_cod` | 真鳕鱼 | 鱼虾与海鲜 | USDA FDC SR Legacy #171955 (生) / #171956 (熟) | 生重 / 熟重 | approved |
| 7 | `food_broccoli` | 西兰花 | 蔬菜与菌菇 | USDA FDC SR Legacy #170379 (生) / #170380 (熟) | 生重 / 熟重 | approved |
| 8 | `food_spinach` | 菠菜 | 蔬菜与菌菇 | USDA FDC SR Legacy #168462 (生) / #168463 (熟) | 生重 / 熟重 | approved |
| 9 | `food_shiitake` | 鲜香菇 | 蔬菜与菌菇 | USDA FDC SR Legacy #169242 (鲜) | 生重 | approved |
| 10 | `food_strawberry` | 草莓 | 水果与莓类 | USDA FDC Foundation/SR Legacy #167762 | 可食部鲜重 | approved |
| 11 | `food_blueberry` | 蓝莓 | 水果与莓类 | USDA FDC SR Legacy #171711 | 可食部鲜重 | approved |
| 12 | `food_raspberry` | 树莓 | 水果与莓类 | USDA FDC SR Legacy #167755 | 可食部鲜重 | approved |
| 13 | `food_oats` | 燕麦片 | 谷物与薯类 | USDA FDC SR Legacy #173904 (干) / #173905 (熟) | 干重 / 熟重 | approved |
| 14 | `food_sweet_potato` | 红薯 | 谷物与薯类 | USDA FDC SR Legacy #168482 (生) / #168483 (熟) | 生重 / 熟重 | approved |
| 15 | `food_brown_rice` | 糙米 | 谷物与薯类 | USDA FDC SR Legacy #169704 (熟) / #169703 (干) | 熟重 / 干重 | approved |
| 16 | `food_firm_tofu` | 北豆腐 | 豆类与豆制品 | USDA FDC SR Legacy #172475 | 鲜重 | approved |
| 17 | `food_edamame` | 毛豆仁 | 豆类与豆制品 | USDA FDC SR Legacy #168411 | 熟重（去壳） | approved |
| 18 | `food_walnut` | 核桃仁 | 坚果与种子 | USDA FDC SR Legacy #170187 | 干重 | approved |
| 19 | `food_almond` | 原味巴旦木 | 坚果与种子 | USDA FDC SR Legacy #170567 | 干重 | approved |
| 20 | `food_greek_yogurt` | 无糖希腊酸奶 | 乳制品与蛋类 | USDA FDC SR Legacy #170903 | 即食净重 | approved |

### 覆盖校验

- 主分类分布：肉禽 2、鱼虾海鲜 3、蔬菜菌菇 3、水果莓类 3、谷物薯类 3、豆类豆制品 2、坚果种子 2、乳制品蛋类 2，共 **20** 种。
- 「高蛋白」标签精选覆盖 9 种跨分类食材；全部 20 种均为日常易购、营养科学、无重复单品，生熟重均收敛在同一食材 ID 下。

---

## 3. 图片资产许可登记表

| 文件路径 | 用途 | 格式 | 来源与许可 | 核验日期 |
|---|---|---|---|---|
| `assets/images/placeholder_food.webp` | 暂缺正式实拍图时的统一视觉占位资源 | WebP (960×720) | 本项目本地脚本原创绘制，100% 自有版权，非卡通/非 Emoji | 2026-12-24 |

> 后续 Phase 5 接入真实摄影 WebP 食材图时，每一张正式图片均须在此表登记来源、创作者/授权协议（如 CC0 / 自拍 / 商业授权）与核验日期，禁止未经授权抓取外部图片。
