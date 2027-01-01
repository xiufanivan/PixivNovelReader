/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
 * PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 *
 */

import 'package:easy_refresh/easy_refresh.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez/core/widgets/refresh_header.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/widgets/novel_bookmark_button.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_store.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/author/novel_users_page.dart';
import 'package:pixez/core/exts.dart';
import 'package:pixez/features/novel/reader/novel_viewer.dart';
import 'package:pixez/data/stores/mute_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';

class NovelRecomPage extends ConsumerStatefulWidget {
  const NovelRecomPage({super.key});

  @override
  _NovelRecomPageState createState() => _NovelRecomPageState();
}

class _NovelRecomPageState extends ConsumerState<NovelRecomPage>
    with AutomaticKeepAliveClientMixin {
  late final String _tag = '${identityHashCode(this)}';
  late EasyRefreshController _easyRefreshController;
  bool _initialLoading = true;

  @override
  void initState() {
    _easyRefreshController = EasyRefreshController(
      controlFinishLoad: true,
      controlFinishRefresh: true,
    );
    super.initState();
    Future.microtask(() async {
      try {
        await ref
            .read(novelLightingStoreProvider(_tag).notifier)
            .bind(
              () => apiClient.getNovelRecommended(),
              controller: _easyRefreshController,
            );
      } finally {
        if (mounted) setState(() => _initialLoading = false);
      }
    });
  }

  @override
  void dispose() {
    _easyRefreshController.dispose();
    super.dispose();
  }

  void _openNovel(int id, {Novel? novel}) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (BuildContext context) =>
            NovelViewerPage(id: id, novel: novel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = ref.watch(novelLightingStoreProvider(_tag));
    ref.watch(muteStoreProvider);
    final novels =
        state.novels.where((element) => !element.hateByUser()).toList()
          ..sort((a, b) => b.totalBookmarks.compareTo(a.totalBookmarks));
    return EasyRefresh.builder(
      header: PixezDefault.header(context),
      onRefresh: () =>
          ref.read(novelLightingStoreProvider(_tag).notifier).fetch(),
      onLoad: () => ref.read(novelLightingStoreProvider(_tag).notifier).next(),
      controller: _easyRefreshController,
      callRefreshOverOffset: 10,
      refreshOnStart: true,
      childBuilder: (context, physics) {
        if (novels.isEmpty) {
          final hasError = state.errorMessage != null;
          final loading = _initialLoading;
          return NovelFadeSwitcher(
            child: KeyedSubtree(
              key: ValueKey<String>(
                loading ? 'loading' : (hasError ? 'error' : 'empty'),
              ),
              child: ListView(
                physics: physics,
                padding: const EdgeInsets.only(top: 120),
                children: [
                  if (loading)
                    const Center(child: CircularProgressIndicator())
                  else if (hasError)
                    Column(
                      children: [
                        Text(
                          '推荐内容加载失败',
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.color,
                          ),
                        ),
                        TextButton(
                          onPressed: () => ref
                              .read(novelLightingStoreProvider(_tag).notifier)
                              .fetch(),
                          child: const Text('重试'),
                        ),
                      ],
                    )
                  else
                    const NovelEmptyState(
                      icon: Icons.auto_stories_outlined,
                      title: '这里还没有内容',
                      subtitle: '下拉刷新试试。',
                    ),
                ],
              ),
            ),
          );
        }
        return NovelFadeSwitcher(
          child: KeyedSubtree(
            key: const ValueKey<String>('content'),
            child: ListView.builder(
              physics: physics,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: novels.length,
              itemBuilder: (context, index) {
                final novel = novels[index];
                return NovelBookRow(
                  novel: novel,
                  subtitle:
                      '${novel.user.name} · ${novelLengthText(novel.textLength)}',
                  onTap: () => _openNovel(novel.id, novel: novel),
                  onAuthorTap: () {
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute(
                        builder: (_) => NovelUsersPage(id: novel.user.id),
                      ),
                    );
                  },
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        novelCountText(novel.totalBookmarks),
                        style: TextStyle(
                          fontSize: 10.5,
                          color: context.novelPalette.textSecondary,
                        ),
                      ),
                      NovelBookmarkButton(novel: novel),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}
