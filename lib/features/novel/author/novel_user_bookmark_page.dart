import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/types.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_list.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/data/stores/account_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';

class NovelUserBookmarkPage extends ConsumerStatefulWidget {
  final int id;
  final String tag;

  NovelUserBookmarkPage({required this.id, required this.tag});

  @override
  _NovelUserBookmarkPageState createState() => _NovelUserBookmarkPageState();
}

class _NovelUserBookmarkPageState extends ConsumerState<NovelUserBookmarkPage>
    with AutomaticKeepAliveClientMixin {
  String restrict = 'public';
  late FutureGet _futureGet = () =>
      apiClient.getUserBookmarkNovel(widget.id, restrict);

  @override
  bool get wantKeepAlive => true;

  void _setRestrict(String value) {
    if (restrict == value) return;
    setState(() {
      restrict = value;
      _futureGet = () => apiClient.getUserBookmarkNovel(widget.id, restrict);
    });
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
        Widget option(String value, String title) {
          final selected = restrict == value;
          return NovelFlatCard(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            onTap: () {
              _setRestrict(value);
              Navigator.of(sheetCtx).pop();
            },
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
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
                  '收藏范围',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                option('public', '公开收藏'),
                option('private', '私密收藏'),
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
    final account = ref.watch(accountStoreProvider).now;
    final isMine = account != null && account.userId == widget.id.toString();
    return Column(
      children: [
        if (isMine)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Text(
                  restrict == 'public' ? '公开收藏' : '私密收藏',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _showScopeSheet,
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.divider),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bookmark_border_rounded,
                          size: 14,
                          color: p.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          restrict == 'public' ? '公开' : '私密',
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
            futureGet: _futureGet,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          ),
        ),
      ],
    );
  }
}
