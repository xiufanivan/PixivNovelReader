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

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/types.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/bookmark/novel_bookmark_revision.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_list.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/data/stores/account_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';

class NovelBookmarkPage extends ConsumerStatefulWidget {
  final int? id;
  final String? providerTag;

  const NovelBookmarkPage({Key? key, this.id, this.providerTag})
    : super(key: key);
  @override
  _NovelBookmarkPageState createState() => _NovelBookmarkPageState();
}

class _NovelBookmarkPageState extends ConsumerState<NovelBookmarkPage>
    with AutomaticKeepAliveClientMixin<NovelBookmarkPage> {
  @override
  bool get wantKeepAlive => true;

  String restrict = 'public';
  late FutureGet futureGet;
  late int id;
  @override
  void initState() {
    super.initState();
    id = widget.id ?? int.parse(ref.read(accountStoreProvider).now!.userId);
    futureGet = () => apiClient.getUserBookmarkNovel(id, restrict);
    novelBookmarkRevision.addListener(_onBookmarkChanged);
  }

  @override
  void dispose() {
    novelBookmarkRevision.removeListener(_onBookmarkChanged);
    super.dispose();
  }

  void _onBookmarkChanged() {
    if (!mounted) return;
    setState(() {
      futureGet = () => apiClient.getUserBookmarkNovel(id, restrict);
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
        Widget option(String value, String title, String sub) {
          final selected = restrict == value;
          return NovelFlatCard(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () {
              setState(() {
                restrict = value;
                futureGet = () => apiClient.getUserBookmarkNovel(id, value);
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
                  '收藏范围',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                option('public', '公开收藏', '所有人可见'),
                option('private', '私密收藏', '仅自己可见'),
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
    final isMine = account != null && int.tryParse(account.userId) == id;
    return Column(
      children: <Widget>[
        if (isMine)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 2, 18, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '我的收藏',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        restrict == 'public' ? '公开收藏 · 所有人可见' : '私密收藏 · 仅自己可见',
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
            futureGet: futureGet,
            providerTag: widget.providerTag,
            showSearch: true,
            searchHint: '搜索收藏',
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          ),
        ),
      ],
    );
  }
}
