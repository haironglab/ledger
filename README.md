# ledger_app

纯本地、面向 Android 的个人记账 App。单人单设备、无需登录，聚焦「记一笔 → 账单明细 → 统计看板」最小闭环。MVP（V1.0）范围与验收基线见 [`docs/mvp_spec.md`](docs/mvp_spec.md)。

## 功能范围

| 模块 | V1.0（MVP） | 延后（V1.1+） |
| --- | --- | --- |
| 记账核心 | 支出/收入录入、编辑、删除 | 多账户、转账、周期记账、多币种 |
| 分类体系 | 内置 13 项固定分类（支出 8 + 收入 5） | 自定义分类、二级子分类 |
| 账单明细 | 按月切换、按日期分组、按类型/分类筛选 | 关键词搜索、跨年范围、图片附件 |
| 统计看板 | 月度收支结余、分类占比饼图与排行 | 年度趋势、预算预警、资产负债表 |
| 数据管理 | 纯本地 SQLite 持久化 | 账号登录、云同步、多设备、CSV/DB 导出 |

## 技术栈

- **框架**：Flutter 3.50.1 / Dart 3.14.0（stable）
- **UI**：[`material_ui`](https://pub.dev/packages/material_ui)（本项目统一使用 `package:material_ui/material_ui.dart`，**不使用**已弃用的 `package:flutter/material.dart`）
- **本地存储**：[`sqflite`](https://pub.dev/packages/sqflite)（SQLite）
- **图表**：`fl_chart`（统计看板，待引入）

## 快速开始

```bash
# 环境要求：Flutter SDK 见 android/local.properties 中的 flutter.sdk
flutter pub get     # 安装依赖
flutter analyze     # 静态检查（要求 0 issues）
flutter test        # 运行测试
flutter run         # 运行到设备（Android 优先）
```

## 目录结构

```
lib/
  main.dart                    # 入口：初始化数据库 → runApp
  data/
    db/app_database.dart       # SQLite 单例封装：建表、索引、种子分类
    dao/ledger_repository.dart # 数据访问层：增删改查、汇总、分类聚合
  models/                      # Category / Transaction / Summary 实体
  ui/                          # 页面：明细、统计、记一笔、主框架
  utils/                       # 金额、日期、图标工具
docs/
  mvp_spec.md                  # MVP 规格与验收基线
  development_todo.md          # 开发任务清单
test/
  widget_test.dart             # 主框架冒烟测试
  money_test.dart              # 金额工具单元测试
  date_util_test.dart          # 日期工具单元测试
```

## 开发约定（关键约束）

- **金额**：底层一律以整数「分」存储（`amount_cents`），所有汇总/结余/占比均基于分计算，仅在 UI 渲染最后一刻格式化为 `¥ 元.角分`。
- **币种**：固定人民币 `¥`。
- **日期**：`occurred_at` 统一按设备本地日期存储（`YYYY-MM-DD` 字符串），避免 UTC 时区导致凌晨记账掉到前一天/上月；`created_at` 记录创建时间戳用于同日排序。
- **外键**：连接时开启 `PRAGMA foreign_keys = ON`；`transactions.category_id` 关联 `categories.id` 且 `ON DELETE RESTRICT`，为 V1.1 自定义分类预留扩展口。
- **校验**：金额必填且 > 0、最多 2 位小数、上限 `9,999,999.99`；备注 ≤ 50 字；非法时用 SnackBar 提示并阻止提交；保存期间禁用按钮防连点重复写入。
- **删除**：账单删除必须弹出二次确认对话框。
- **分类**：MVP 内置 13 项分类（见 `lib/data/db/app_database.dart` 的 `_defaultCategories`），不开放增删改。

## 当前进度

- ✅ 数据库层：建表、索引、外键、13 项默认分类种子数据
- ✅ 数据模型 / Repository：增删改查、月度汇总、分类聚合
- ✅ 记一笔页面：新增/编辑复用、分类网格、金额校验、日期选择
- ✅ 账单明细：月份切换、汇总卡、筛选条、日期分组、左滑/长按删除
- ✅ 统计看板：`fl_chart` 饼图 + 分类排行
- ⬜ Repository 集成测试、更多 Widget 测试、真机验收（见 [`docs/development_todo.md`](docs/development_todo.md)）
