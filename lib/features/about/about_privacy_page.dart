import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';

class AboutPrivacyPage extends StatelessWidget {
  const AboutPrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('隐私说明')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          _section(
            context,
            title: '本地保存',
            items: const [
              '登录状态与登录凭据',
              '阅读历史、阅读进度与书架状态',
              '阅读设置、主题与配色偏好',
              '标签、作者和作品 ID 屏蔽规则',
              '图片与临时缓存',
            ],
          ),
          _section(
            context,
            title: '网络访问',
            items: const [
              '登录、浏览、搜索、收藏、评论与正文加载会直接请求 Pixiv 官方接口',
              '下载的 EPUB、TXT 与图片只写入本机存储，不会上传到其他服务器',
              '点击外部链接时会交给系统浏览器打开',
            ],
          ),
          _section(
            context,
            title: '数据控制',
            items: const [
              '可在「下载与存储」清理缓存，或导出、导入阅读历史和屏蔽规则',
              '退出登录会清除本机保存的登录凭据',
              '应用不接入广告或统计 SDK',
            ],
          ),
        ],
      ),
    );
  }

  Widget _section(
    BuildContext context, {
    required String title,
    required List<String> items,
  }) {
    final p = context.novelPalette;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: p.textSecondary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: p.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          items[i],
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.65,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
