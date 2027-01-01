/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
 * PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 *
 */

import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/leader.dart';
import 'package:pixez/data/models/trend_tags.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/search/novel_result_page.dart';
import 'package:pixez/features/novel/series/novel_series_page.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/author/novel_users_page.dart';
import 'package:pixez/features/novel/reader/novel_viewer.dart';
import 'package:pixez/data/stores/tag_history_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';
class NovelSearchPage extends ConsumerStatefulWidget {
  final String? initialQuery;

  const NovelSearchPage({Key? key, this.initialQuery}) : super(key: key);

  @override
  _NovelSearchPageState createState() => _NovelSearchPageState();
}

class _NovelSearchPageState extends ConsumerState<NovelSearchPage> {
  late TextEditingController _textEditingController;
  final FocusNode _focusNode = FocusNode();
  List<TrendTags> _tags = [];
  int? _id;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(tagHistoryStoreProvider.notifier).fetch();
    });
    _textEditingController = TextEditingController(
      text: widget.initialQuery ?? '',
    );
    _updateId(_textEditingController.text);
    _fetchTags();
    if ((widget.initialQuery ?? '').isEmpty) {
      Future.delayed(const Duration(milliseconds: 180), () {
        if (mounted) _focusNode.requestFocus();
      });
    }
  }

  Future<void> _fetchTags() async {
    try {
      Response response = await apiClient.getNovelTrendTags();
      TrendingTag trendingTag = TrendingTag.fromJson(response.data);
      if (mounted) {
        setState(() {
          _tags = trendingTag.trend_tags;
        });
      }
    } catch (_) {}
  }

  void _updateId(String value) {
    final trimmed = value.trim();
    final i = int.tryParse(trimmed);
    setState(() => _id = i);
  }

  void _submit([String? value]) {
    final q = (value ?? _textEditingController.text).trim();
    if (q.isEmpty) return;
    HapticUtil.selectionClick();
    Leader.push(context, NovelResultPage(word: q));
  }

  @override
  void dispose() {
    _textEditingController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tagHistory = ref.watch(tagHistoryStoreProvider);
    final p = context.novelPalette;
    final histories = tagHistory.tags.where((e) => e.type == 1).toList();
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 14, 6),
              child: Row(
                children: [
                  NovelIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.divider),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, size: 19, color: p.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _textEditingController,
                              focusNode: _focusNode,
                              style: TextStyle(
                                fontSize: 14,
                                color: p.textPrimary,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                hintText: '搜索小说、作者或标签',
                                hintStyle: TextStyle(
                                  fontSize: 13.5,
                                  color: p.textSecondary,
                                ),
                              ),
                              textInputAction: TextInputAction.search,
                              onChanged: _updateId,
                              onSubmitted: (v) => _submit(v),
                            ),
                          ),
                          if (_textEditingController.text.isNotEmpty)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                _textEditingController.clear();
                                _updateId('');
                                _focusNode.requestFocus();
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(Icons.close_rounded,
                                    size: 17, color: p.textSecondary),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _submit(),
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '搜索',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: p.onAccent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  if (_id != null) ...[
                    _boxTitle('直接前往 ID'),
                    _idCard(
                      icon: Icons.menu_book_outlined,
                      title: '$_id',
                      subtitle: '小说 ID · 打开这篇小说',
                      onTap: () => Leader.push(context, NovelViewerPage(id: _id!)),
                    ),
                    _idCard(
                      icon: Icons.collections_bookmark_outlined,
                      title: '$_id',
                      subtitle: '系列 ID · 打开系列目录',
                      onTap: () => Leader.push(context, NovelSeriesPage(_id!)),
                    ),
                    _idCard(
                      icon: Icons.person_outline_rounded,
                      title: '$_id',
                      subtitle: '作者 ID · 打开作者主页',
                      onTap: () => Leader.push(context, NovelUsersPage(id: _id!)),
                    ),
                  ],
                  if (histories.isNotEmpty) ...[
                    Row(
                      children: [
                        Expanded(child: _boxTitle('搜索历史')),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => ref
                              .read(tagHistoryStoreProvider.notifier)
                              .deleteAll(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              '清空',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final item in histories)
                          NovelChip(
                            text: '#${item.name}',
                            onTap: () => _submit(item.name),
                          ),
                      ],
                    ),
                  ],
                  if (_tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _boxTitle('热门标签'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in _tags)
                          NovelChip(
                            text:
                                '#${(tag.translatedName?.isNotEmpty == true) ? tag.translatedName! : tag.tag}',
                            onTap: () => _submit(tag.tag),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    '支持小说名、标签、作者名，也可以直接输入数字 ID 快速跳转。',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.6,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _boxTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: context.novelPalette.textSecondary,
        ),
      ),
    );
  }

  Widget _idCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final p = context.novelPalette;
    return NovelFlatCard(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: p.primary),
          ),
          const SizedBox(width: 12),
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
                  subtitle,
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 19, color: p.textSecondary),
        ],
      ),
    );
  }
}
