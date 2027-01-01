# Pixiv 小说工坊

一款专注于 Pixiv 小说的 Android 阅读器，基于开源项目 [Pixez Flutter](https://github.com/Notsfsssf/pixez-flutter) 裁剪改造，遵循 GPL-3.0 协议。

## 使用方法

### 下载安装

前往 GitHub Releases 发布页面下载最新 APK：

**[点击下载最新版本 APK](https://github.com/xiufanivan/PixivNovelReader/releases/latest)**

1. 打开上面的发布页面，在最新版本的 **Assets** 中下载 `.apk` 安装包。
2. 在手机上安装 APK（首次安装需允许浏览器或文件管理器“安装未知应用”）。
3. 打开应用，登录 Pixiv 账号或使用 Token 登录。
4. 登录后可在「发现」浏览推荐、排行榜和搜索小说，在「书架」查看最近阅读、动态、收藏与追更。
5. 阅读时点击屏幕中间可呼出上下工具栏，使用目录、正文搜索、评论和阅读设置等功能。

## 界面预览

> 以下截图使用演示数据生成，仅用于展示界面布局与阅读体验。

| 书架 | 发现 |
| --- | --- |
| ![书架](screenshots/shot_shelf.png) | ![发现](screenshots/shot_discover.png) |

| 排行榜 | 小说简介 |
| --- | --- |
| ![排行榜](screenshots/shot_rank.png) | ![小说简介](screenshots/shot_intro.png) |

| 阅读正文 | 正文搜索 |
| --- | --- |
| ![阅读正文](screenshots/shot_reader.png) | ![正文搜索](screenshots/shot_search.png) |

| 阅读设置 | 我的 |
| --- | --- |
| ![阅读设置](screenshots/shot_reading_settings.png) | ![我的](screenshots/shot_me.png) |

## 功能

- Pixiv 账号登录 / Token 登录，自动获取个人信息
- 小说推荐、排行榜、搜索、系列目录、作者主页
- 书架：最近阅读、动态、收藏、追更
- 沉浸式阅读：上下/左右翻页、音量键翻页、翻页动画、字号与行距调节、进度恢复、目录、正文搜索
- 阅读设置：白天/夜间主题、跟随系统、阅读背景与文字颜色自定义
- 网络与连接：ECH / HTTP/3 / 兼容 / 标准网络模式与代理地址
- 下载与存储：EPUB / TXT 导出、阅读历史与屏蔽规则导入导出、缓存清理，默认以文章或系列标题命名
- 评论、内容与屏蔽、隐私说明

## 项目结构

```
lib/
├── main.dart                 # 应用入口
├── app/                      # 应用壳层、路由辅助与主题
│   ├── app_container.dart
│   ├── leader.dart
│   └── theme/
├── core/                     # 通用基础设施
│   ├── constants.dart
│   ├── exts.dart
│   ├── i18n.dart
│   ├── types.dart
│   ├── plugins/              # 本地平台插件 Dart 封装
│   ├── services/             # 网络请求辅助、存储、缓存、日志等
│   ├── utils/                # 工具函数与配色工具
│   └── widgets/              # 通用组件
├── data/                     # 数据层
│   ├── models/               # 数据模型（含 json_serializable 生成文件）
│   ├── network/              # API Client、OAuth、网络配置
│   └── stores/               # Riverpod 全局状态
├── features/                 # 业务功能页面
│   ├── about/                # 关于与开源许可
│   ├── auth/                 # 登录、Token、WebView
│   ├── comment/              # 评论
│   ├── novel/                # 小说核心功能
│   │   ├── author/           # 作者主页、作者作品/收藏
│   │   ├── bookmark/         # 收藏页
│   │   ├── discover/         # 发现页
│   │   ├── download/         # EPUB / TXT 下载
│   │   ├── history/          # 最近阅读
│   │   ├── rank/             # 排行榜
│   │   ├── reader/           # 阅读器
│   │   ├── recommend/        # 推荐
│   │   ├── search/           # 搜索
│   │   ├── series/           # 系列
│   │   ├── settings/         # 我的、阅读设置、存储
│   │   ├── shelf/            # 书架（最近/动态/收藏/追更）
│   │   ├── ui/               # 小说 UI 设计组件
│   │   └── widgets/          # 小说列表等复用组件
│   ├── report/               # 举报
│   ├── shield/               # 内容与屏蔽
│   ├── splash/               # 启动页
│   └── user/                 # 用户详情、关注列表
├── l10n/                     # 多语言 ARB 源文件
└── src/generated/i18n/       # 生成的本地化代码
```

## 开发与构建

环境要求：Flutter 3.x、JDK 17、Android SDK。

```bash
flutter pub get
flutter build apk --release --target-platform android-arm64
```

应用包名：`com.pixivnovelreader.app`。
