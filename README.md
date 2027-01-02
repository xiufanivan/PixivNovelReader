<div align="center">
  <img src="assets/images/icon.png" width="112" alt="Pixiv 小说工坊" />
  <h1>Pixiv 小说工坊</h1>
  <p>一款专注于 Pixiv 小说的 Android 阅读器<br />基于 <a href="https://github.com/Notsfsssf/pixez-flutter">Pixez Flutter</a> 裁剪改造，遵循 GPL-3.0 协议。</p>
  <p>
    <a href="https://github.com/xiufanivan/PixivNovelReader/releases/latest"><img src="https://img.shields.io/github/v/release/xiufanivan/PixivNovelReader?display_name=tag&amp;sort=semver" alt="最新版本" /></a>
    <img src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&amp;logoColor=white" alt="Android 7.0+" />
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&amp;logoColor=white" alt="Flutter 3.x" />
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPL--3.0-orange.svg" alt="GPL-3.0" /></a>
  </p>
  <p>
    <a href="https://github.com/xiufanivan/PixivNovelReader/releases/latest"><strong>⬇️ 下载最新 APK</strong></a>
    &nbsp;·&nbsp;
    <a href="https://github.com/xiufanivan/PixivNovelReader/issues/new">问题反馈</a>
    &nbsp;·&nbsp;
    <a href="https://github.com/xiufanivan/PixivNovelReader/releases">更新日志</a>
  </p>
</div>

## 使用方法

### 下载安装

> 系统要求：Android 7.0 及以上。

前往 GitHub Releases 发布页面下载最新 APK：

**[点击前往下载最新版本 APK](https://github.com/xiufanivan/PixivNovelReader/releases/latest)**

1. 打开发布页面，在最新版本的 **Assets** 中下载 `.apk` 安装包。
2. 在手机上安装 APK（首次安装需允许浏览器或文件管理器“安装未知应用”）。
3. 打开应用，登录 Pixiv 账号或使用 Token 登录。
4. 登录后可在「发现」浏览推荐、排行榜和搜索小说，在「书架」查看最近阅读、动态、收藏与追更。
5. 阅读时点击屏幕中间可呼出上下工具栏，使用目录、正文搜索、评论和阅读设置等功能。

## 界面预览

> 以下截图使用演示数据生成，仅用于展示界面布局与阅读体验。

|  |  |  |  |
| :---: | :---: | :---: | :---: |
| ![书架](screenshots/shot_shelf.png) | ![发现](screenshots/shot_discover.png) | ![排行榜](screenshots/shot_rank.png) | ![小说简介](screenshots/shot_intro.png) |
| **书架** | **发现** | **排行榜** | **小说简介** |
| ![阅读正文](screenshots/shot_reader.png) | ![正文搜索](screenshots/shot_search.png) | ![阅读设置](screenshots/shot_reading_settings.png) | ![我的](screenshots/shot_me.png) |
| **阅读正文** | **正文搜索** | **阅读设置** | **我的** |

## 功能特性

### 发现与书架

- 小说推荐、排行榜、搜索（支持收藏量排序与结果筛选）
- 小说简介、系列目录、作者主页
- 书架：最近阅读、动态、收藏、追更
- 书架内搜索，追更系列更新数量与已看标记
- 阅读历史与阅读进度自动保存，再次打开可从上次位置继续

### 沉浸式阅读

- 支持左右翻页 / 上下滚动，平移 / 淡入翻页动画
- 音量键翻页、自动翻页、屏幕常亮
- 目录跳转、正文搜索并定位高亮
- 字号、行距、页边距、段间距调节
- 白天 / 夜间主题、跟随系统、自定义阅读背景与字体颜色
- 亮度条与跟随系统亮度

### 下载与数据

- EPUB / TXT 导出，默认以文章或系列标题命名
- 下载与存储管理、缓存清理
- 阅读历史与屏蔽规则管理
- 数据备份与恢复，支持导出 / 导入

### 网络与其他

- 网络与连接：ECH / HTTP/3 / 兼容 / 标准网络模式与代理地址
- 评论、内容与屏蔽、隐私说明
- 检查更新、问题反馈、开源许可

## 常见问题

**应用从哪里下载或更新？**

前往 [GitHub Releases](https://github.com/xiufanivan/PixivNovelReader/releases/latest) 下载最新 APK；也可以在应用内「我的 → 关于 → 检查更新」检测新版本，确认后会跳转到发布页。

**安装 APK 时提示无法安装怎么办？**

请在系统设置中允许浏览器或文件管理器“安装未知应用”。应用要求 Android 7.0 及以上。

**如何登录？**

应用支持 Pixiv 账号登录和 Token 登录。登录后可同步个人信息并使用收藏、追更、评论等功能。

**阅读记录和设置保存在哪里？**

阅读进度、阅读历史、书架记录和设置默认保存在本机。可通过应用内的数据备份与恢复功能导出或导入。

**遇到问题怎么反馈？**

请在 [GitHub Issues](https://github.com/xiufanivan/PixivNovelReader/issues) 提交问题，并尽量附上机型、系统版本和复现步骤。

## 项目结构

<details>
<summary><b>查看项目结构</b></summary>

```text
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

</details>

## 开发与构建

环境要求：Flutter 3.x、JDK 17、Android SDK；最低支持 Android 7.0（API 24）。

```bash
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm64
```

应用包名：`com.pixivnovelreader.app`。

## 许可证与声明

- 本项目基于 [Pixez Flutter](https://github.com/Notsfsssf/pixez-flutter) 裁剪改造，遵循 [GPL-3.0](LICENSE) 协议。
- 本项目是非官方第三方客户端，与 Pixiv Inc. 无任何关联。
- 小说内容、封面图片及相关商标版权归原作者与 Pixiv 所有，请遵守 Pixiv 服务条款及内容版权规定。
- 感谢 Pixez Flutter 原作者及所有开源依赖的贡献者。
