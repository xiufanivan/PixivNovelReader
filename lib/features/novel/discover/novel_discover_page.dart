import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/rank/novel_rank_page.dart';
import 'package:pixez/features/novel/recommend/novel_recom_page.dart';
import 'package:pixez/features/novel/search/novel_search_page.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/data/stores/account_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';
class NovelDiscoverPage extends ConsumerStatefulWidget {
  final VoidCallback? onOpenMe;

  const NovelDiscoverPage({super.key, this.onOpenMe});

  @override
  ConsumerState<NovelDiscoverPage> createState() => _NovelDiscoverPageState();
}

class _NovelDiscoverPageState extends ConsumerState<NovelDiscoverPage>
    with AutomaticKeepAliveClientMixin {
  int _tab = 0;

  @override
  bool get wantKeepAlive => true;

  void _openSearch([String? query]) {
    HapticUtil.selectionClick();
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => NovelSearchPage(initialQuery: query),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final account = ref.watch(accountStoreProvider).now;
    final p = context.novelPalette;
    return Container(
      color: p.background,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: NovelPageHead(
              eyebrow: 'DISCOVER',
              title: '发现',
              trailing: NovelAvatarButton(
                account: account,
                onTap: widget.onOpenMe,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openSearch(),
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.divider),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, size: 19, color: p.primary),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        '搜索小说、作者或标签',
                        style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                      ),
                    ),
                    Icon(Icons.tune_rounded, size: 17, color: p.textSecondary),
                  ],
                ),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.divider),
            ),
            child: Row(
              children: [
                for (final entry in const [(0, '推荐'), (1, '排行')])
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticUtil.selectionClick();
                        setState(() => _tab = entry.$1);
                      },
                      child: Container(
                        height: 33,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _tab == entry.$1
                              ? p.primarySoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          entry.$2,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: _tab == entry.$1
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: _tab == entry.$1 ? p.primary : p.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: const [
                NovelRecomPage(),
                NovelRankPage(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
