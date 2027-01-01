import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/data/models/tags.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/search/novel_result_list.dart';
import 'package:pixez/features/novel/search/novel_search_page.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/features/user/user_list.dart';
import 'package:pixez/data/stores/tag_history_store.dart';
import 'package:pixez/core/utils/haptic_util.dart';
class NovelResultPage extends ConsumerStatefulWidget {
  final String word;
  final String? translatedName;

  const NovelResultPage({Key? key, required this.word, this.translatedName})
    : super(key: key);

  @override
  _NovelResultPageState createState() => _NovelResultPageState();
}

class _NovelResultPageState extends ConsumerState<NovelResultPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(tagHistoryStoreProvider.notifier)
          .insert(
            TagsPersist(
              name: widget.word,
              translatedName: widget.translatedName ?? "",
            ),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 4,
          title: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => NovelSearchPage(initialQuery: widget.word),
                ),
              );
            },
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.divider),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 18, color: p.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.word,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottom: TabBar(
            onTap: (i) {
              HapticUtil.selectionClick();
            },
            tabs: const [
              Tab(child: Text('小说')),
              Tab(child: Text('作者')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            NovelResultList(word: widget.word),
            PainterList(
              futureGet: () => apiClient.getSearchUser(widget.word),
              isNovel: true,
            ),
          ],
        ),
      ),
    );
  }
}
