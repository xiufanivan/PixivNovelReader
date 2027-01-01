import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez/core/widgets/user_avatar.dart';
import 'package:pixez/core/widgets/pixiv_image.dart';
import 'package:pixez/data/models/user_preview.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/author/novel_users_page.dart';
import 'package:pixez/features/user/user_follow_button.dart';
import 'package:pixez/features/user/user_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';
class PainterCard extends ConsumerStatefulWidget {
  final UserPreviews user;
  final bool isNovel;
  const PainterCard({Key? key, required this.user, this.isNovel = false})
    : super(key: key);

  @override
  ConsumerState<PainterCard> createState() => _PainterCardState();
}

class _PainterCardState extends ConsumerState<PainterCard> {
  late UserPreviews _user = widget.user;

  @override
  void didUpdateWidget(covariant PainterCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _user = widget.user;
  }

  void _openUser() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (BuildContext context) {
          return NovelUsersPage(id: _user.user.id);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final userState = ref.watch(userStoreProvider(_user.user.id, _user.user));
    return NovelFlatCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: EdgeInsets.zero,
      onTap: _openUser,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_user.novels.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
              child: SizedBox(
                height: 78,
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Expanded(
                        child: i < _user.novels.length
                            ? PixivImage(
                                _user.novels[i].imageUrls.squareMedium,
                                fit: BoxFit.cover,
                              )
                            : Container(color: p.chipBg),
                      ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
            child: Row(
              children: [
                PainterAvatar(
                  url: _user.user.profileImageUrls.medium,
                  id: _user.user.id,
                  size: const Size(34, 34),
                  onTap: _openUser,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    _user.user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (_user.user.isFollowed != null)
                  UserFollowButton(
                    id: _user.user.id,
                    followed: userState.isFollow,
                    onPressed: () async {
                      await ref
                          .read(
                            userStoreProvider(
                              _user.user.id,
                              _user.user,
                            ).notifier,
                          )
                          .follow(needPrivate: false);
                    },
                    onConfirm: (follow, restrict) {
                      ref
                          .read(
                            userStoreProvider(
                              _user.user.id,
                              _user.user,
                            ).notifier,
                          )
                          .followWithRestrict(follow, restrict);
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
