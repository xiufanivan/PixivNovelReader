import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/types.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_list.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';

class NovelNewList extends StatefulWidget {
  final String? providerTag;

  const NovelNewList({super.key, this.providerTag});

  @override
  State<NovelNewList> createState() => _NovelNewListState();
}

class _NovelNewListState extends State<NovelNewList>
    with AutomaticKeepAliveClientMixin<NovelNewList> {
  @override
  bool get wantKeepAlive => true;

  late FutureGet futureGet;
  String _scope = 'public';

  @override
  void initState() {
    futureGet = () => apiClient.getNovelFollow('public');
    super.initState();
  }

  void _showScopeSheet() {
    final p = context.novelPalette;
    showModalBottomSheet(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        Widget option(String value, String title, String sub) {
          final selected = _scope == value;
          return NovelFlatCard(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () {
              setState(() {
                _scope = value;
                futureGet = () => apiClient.getNovelFollow(value);
              });
              Navigator.of(sheetCtx).pop();
            },
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_rounded, size: 20, color: p.primary),
              ],
            ),
          );
        }

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '关注范围',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                option('public', '公开关注', '展示公开关注作者的新作'),
                option('private', '私密关注', '仅自己可见的私密关注作者新作'),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = context.novelPalette;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '关注作者的新作',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _scope == 'public' ? '公开关注 · 仅显示公开新作' : '私密关注 · 仅自己可见',
                      style: TextStyle(fontSize: 11, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _showScopeSheet,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.divider),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: p.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _scope == 'public' ? '公开' : '私密',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: p.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: NovelLightingList(
            futureGet: futureGet,
            providerTag: widget.providerTag,
            showSearch: true,
            searchHint: '搜索关注动态',
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          ),
        ),
      ],
    );
  }
}
