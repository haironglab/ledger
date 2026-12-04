# 轻记

轻记是一款仅面向 Android 的个人记账应用。无需登录或联网，账本保存在本机。随手记一笔，按月回看收支，再从统计里了解钱花在哪儿。

## 界面预览

| 账单明细 | 编辑账单 | 月度统计 |
| :---: | :---: | :---: |
| <img src="docs/screenshot/Screenshot_20261204_175318.png" width="220" alt="账单明细页：月度收支汇总、筛选和按日分组的账单"> | <img src="docs/screenshot/Screenshot_20261204_175958.png" width="220" alt="编辑账单页：收入分类、金额、日期和备注"> | <img src="docs/screenshot/Screenshot_20261204_175922.png" width="220" alt="月度统计页：收支概览、分类占比环形图和排行"> |

## 功能

- **记一笔**：支出/收入切换、内置分类网格、金额校验（> 0、最多两位小数）、日期选择、备注（≤ 50 字）；新增与编辑复用同一页面，支持删除。
- **账单明细**：按月查看收支结余，按类型或分类筛选，账单按日分组并显示小计。左滑或长按可删除，删除前会询问确认。
- **统计看板**：月度收支结余与笔数概览、分类占比饼图、分类排行（占比/笔数/进度条）。
- **数据管理**：纯本地 SQLite 持久化，金额按整数「分」存储。账本不参与 Android 系统备份和换机迁移；当前不支持导出，卸载或清除应用数据会删除账本。

## 技术栈

- Flutter 3.50 / Dart 3.14
- [`material_ui`](https://pub.dev/packages/material_ui)（Material 界面组件）
- [`sqflite`](https://pub.dev/packages/sqflite)（SQLite 本地存储）
- [`fl_chart`](https://pub.dev/packages/fl_chart)（统计图表）

## 快速开始

环境要求：Flutter SDK（stable）和 Android SDK。可以在 Linux 上开发和运行测试，但应用只构建到 Android，不需要 `linux/` 或 `web/` 工程。

```bash
flutter pub get --enforce-lockfile
flutter devices
flutter run -d emulator-5554  # 替换为上一步列出的 Android 设备 ID
```

项目提交了 `pubspec.lock`，依赖安装应使用其中记录的软件源（`pub.dev`）；若本机设置了 `PUB_HOSTED_URL`，发布验证时请使用与锁文件一致的源。

已纳入 Git 的 Android 配置应从 Git 恢复。确需补齐 Flutter 模板文件时，在仓库根目录运行 `flutter create --template=app --platforms=android --no-overwrite .`，不要运行不指定平台的 `flutter create .`。

## 构建发布包

自签 APK 或提交 Google Play 前，将 [`android/key.properties.example`](android/key.properties.example) 复制为 `android/key.properties`，填入自己的签名密钥信息（Google Play 使用上传密钥）。`storeFile` 可用绝对路径或相对于 `android/` 的路径。不要提交配置、密码或 keystore。

没有 `android/key.properties` 时，release 产物保持未签名，供 F-Droid 等渠道签名；本地试跑使用 `flutter run`，不要分发 debug 包。

```bash
# 按 CPU 架构拆分的 release APK（配置签名后可直接安装）
flutter build apk --release --split-per-abi

# 上架 Google Play 的 App Bundle
flutter build appbundle --release
```

产物位置：

- `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`（主流真机）
- `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk`（老设备）
- `build/app/outputs/flutter-apk/app-x86_64-release.apk`（x86_64 设备或模拟器）
- `build/app/outputs/bundle/release/app-release.aab`（上架用）

## 测试与检查

```bash
flutter analyze     # 静态检查（要求 0 issues）
flutter test        # 单元测试、SQLite 集成测试和 Widget 回归测试
```

## 目录结构

```
android/                       # Android 工程（仅此一个平台）
lib/
  main.dart                    # 入口：启动界面、打开账本并处理失败重试
  data/
    db/app_database.dart       # SQLite 单例：建表、索引、种子分类
    dao/ledger_repository.dart # 数据访问层：增删改查、汇总、聚合
  models/                      # Category / Transaction / Summary 实体
  ui/                          # 页面：明细、统计、记一笔、主框架
  utils/                       # 金额、日期、图标、动效工具
fastlane/metadata/android/     # 应用商店描述（中/英）
metadata/                      # F-Droid 构建元数据
docs/
  screenshot/                  # README 界面截图
  mvp_spec.md                  # MVP 规格与验收基线
  development_todo.md          # 开发与发布检查清单
test/                          # 单元、SQLite 集成与 Widget 测试
```

## 发布信息

| 项 | 值 |
|---|---|
| 应用名 | 轻记 |
| 包名（applicationId） | `com.hairong.qingji` |
| 版本 | `1.0.0+1` |

发布前用 `apksigner verify --print-certs <APK>` 检查自签 APK 的证书，并在真机上用同渠道签名验证覆盖安装和账单保留。不同签名的包不能互相覆盖；不要为了换渠道而卸载有账单的版本。

F-Droid 配方引用 `v1.0.0`。先验收候选提交，再创建并发布与配方匹配的标签，最后用 F-Droid 构建环境验证该版本。

## 设计约定

- **金额**：底层以整数「分」存储，所有计算基于分完成，仅在 UI 渲染时格式化为 `¥ 元.角分`。
- **日期**：`occurred_at` 按设备本地日期存储（`YYYY-MM-DD`），避免 UTC 时区偏移导致凌晨记账落入前一天/上月。
- **分类**：MVP 内置 13 项分类（支出 8 + 收入 5），不开放增删改。
- **动效**：页面切换、按压反馈和图表过渡保持简短；部分动效会随系统「移除动画」设置关闭。

## 许可证

本项目基于 [GPL-3.0](LICENSE) 开源。

发布资料：[应用商店描述](fastlane/metadata/android/) · [F-Droid 构建元数据](metadata/com.hairong.qingji.yml) · [验收与发布清单](docs/development_todo.md)。
