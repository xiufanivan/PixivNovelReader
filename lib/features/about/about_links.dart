import 'package:dio/dio.dart';

/// 发布地址配置。上传 GitHub 后填入对应地址即可启用检查更新和问题反馈。
class AboutLinks {
  static const String repositoryUrl =
      'https://github.com/xiufanivan/PixivNovelReader';
  static const String feedbackUrl =
      'https://github.com/xiufanivan/PixivNovelReader/issues/new';
  static const String latestReleaseApi =
      'https://api.github.com/repos/xiufanivan/PixivNovelReader/releases/latest';

  static bool get hasFeedback => feedbackUrl.isNotEmpty;
  static bool get hasUpdateSource => latestReleaseApi.isNotEmpty;
}

class AppUpdateInfo {
  final String tagName;
  final String htmlUrl;
  final String body;

  const AppUpdateInfo({
    required this.tagName,
    required this.htmlUrl,
    required this.body,
  });
}

class AppUpdateService {
  static Future<AppUpdateInfo?> fetchLatest() async {
    if (!AboutLinks.hasUpdateSource) return null;
    final response = await Dio().get<Map<String, dynamic>>(
      AboutLinks.latestReleaseApi,
      options: Options(
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'PixivNovelReader',
        },
      ),
    );
    final data = response.data;
    if (data == null) return null;
    return AppUpdateInfo(
      tagName: (data['tag_name'] ?? '').toString(),
      htmlUrl: (data['html_url'] ?? '').toString(),
      body: (data['body'] ?? '').toString(),
    );
  }

  static bool isNewerVersion(String latest, String current) {
    final a = _parseVersion(latest);
    final b = _parseVersion(current);
    final length = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < length; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av > bv;
    }
    return false;
  }

  static List<int> _parseVersion(String value) {
    final clean = value.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final core = clean.split(RegExp(r'[+-]')).first;
    return core
        .split('.')
        .map((part) => int.tryParse(part) ?? 0)
        .toList(growable: false);
  }
}
