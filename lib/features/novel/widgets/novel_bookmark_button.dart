/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
 * FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 *
 */

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/features/novel/bookmark/novel_bookmark_revision.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez/core/utils/haptic_util.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';

class NovelBookmarkButton extends ConsumerStatefulWidget {
  final Novel novel;

  const NovelBookmarkButton({Key? key, required this.novel}) : super(key: key);

  @override
  _NovelBookmarkButtonState createState() => _NovelBookmarkButtonState();
}

class _NovelBookmarkButtonState extends ConsumerState<NovelBookmarkButton> {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onLongPress: () async {
        if (!widget.novel.isBookmarked) {
          try {
            await apiClient.postNovelBookmarkAdd(widget.novel.id, "private");
            HapticUtil.heavy();
            setState(() {
              widget.novel.isBookmarked = true;
            });
            novelBookmarkRevision.value++;
          } catch (e) {}
        } else {
          try {
            await apiClient.postNovelBookmarkDelete(widget.novel.id);
            HapticUtil.light();
            setState(() {
              widget.novel.isBookmarked = false;
            });
            novelBookmarkRevision.value++;
          } catch (e) {}
        }
      },
      child: IconButton(
        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        iconSize: 20,
        icon: NovelBookmarkIcon(
          active: widget.novel.isBookmarked,
          size: 20,
          activeColor: Theme.of(context).colorScheme.primary,
          inactiveColor:
              Theme.of(context).textTheme.bodySmall!.color ??
              Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        onPressed: () async {
          if (!widget.novel.isBookmarked) {
            try {
              await apiClient.postNovelBookmarkAdd(
                widget.novel.id,
                ref.read(userSettingProvider).defaultPrivateLike
                    ? "private"
                    : "public",
              );
              HapticUtil.medium();
              setState(() {
                widget.novel.isBookmarked = true;
              });
              novelBookmarkRevision.value++;
            } catch (e) {}
          } else {
            try {
              await apiClient.postNovelBookmarkDelete(widget.novel.id);
              HapticUtil.light();
              setState(() {
                widget.novel.isBookmarked = false;
              });
              novelBookmarkRevision.value++;
            } catch (e) {}
          }
        },
      ),
    );
  }
}
