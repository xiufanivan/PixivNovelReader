import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:pixez/core/widgets/selectable_html.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/data/models/user_detail.dart';
import 'package:pixez/features/user/follow_list.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher_string.dart';

class UserDetailPage extends StatefulWidget {
  final UserDetail? userDetail;
  final bool isNewNested;
  final bool? isNovel;

  UserDetailPage({
    Key? key,
    required this.userDetail,
    this.isNewNested = false,
    this.isNovel,
  }) : super(key: key);

  @override
  _UserDetailPageState createState() => _UserDetailPageState();
}

class _UserDetailPageState extends State<UserDetailPage> {
  bool _isNovel = false;

  @override
  void initState() {
    _isNovel = widget.isNovel ?? false;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final detail = widget.userDetail;
    final profile = widget.userDetail?.profile;
    final publicity = widget.userDetail?.profile_publicity;
    return SafeArea(
      top: false,
      bottom: false,
      child: ListView(
        key: const PageStorageKey<String>('user_detail'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.divider),
            ),
            child: SelectionArea(
              child: detail?.user.comment != null &&
                      detail!.user.comment!.isNotEmpty
                  ? SelectableHtml(data: detail.user.comment!)
                  : Text(
                      '~',
                      style: TextStyle(fontSize: 13, color: p.textSecondary),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.divider),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _row(context, I18n.of(context).nickname, detail?.user.name ?? ''),
                _divider(p),
                _row(
                  context,
                  I18n.of(context).painter_id,
                  detail?.user.id.toString() ?? '',
                  onTap: () {
                    try {
                      Clipboard.setData(
                        ClipboardData(text: detail!.user.id.toString()),
                      );
                    } catch (e) {}
                  },
                ),
                _divider(p),
                _row(
                  context,
                  I18n.of(context).total_follow_users,
                  detail?.profile.total_follow_users.toString() ?? '',
                  onTap: detail == null
                      ? null
                      : () => _openFollow(context, detail.user.id),
                ),
                _divider(p),
                _row(
                  context,
                  I18n.of(context).total_mypixiv_users,
                  detail?.profile.total_mypixiv_users.toString() ?? '',
                  onTap: detail == null
                      ? null
                      : () => _openFollow(
                          context,
                          detail.user.id,
                          followMe: true,
                        ),
                ),
                _divider(p),
                _row(
                  context,
                  I18n.of(context).twitter_account,
                  profile?.twitter_account ?? '',
                  onTap: () async {
                    final url = profile?.twitter_url;
                    if (url == null) return;
                    try {
                      if (Platform.isIOS) {
                        await launchUrlString(
                          url,
                          mode: LaunchMode.externalApplication,
                        );
                      } else {
                        await launchUrlString(url);
                      }
                    } catch (e) {
                      SharePlus.instance.share(ShareParams(text: url));
                    }
                  },
                ),
                _divider(p),
                _row(context, I18n.of(context).gender, detail?.profile.gender ?? ''),
                _divider(p),
                _row(context, I18n.of(context).job, detail?.profile.job ?? ''),
                _divider(p),
                _row(
                  context,
                  'Pawoo',
                  publicity?.pawoo != null ? 'Link' : 'none',
                  onTap: () async {
                    if (publicity?.pawoo == null || !publicity!.pawoo) return;
                    final url = detail?.profile.pawoo_url;
                    if (url == null) return;
                    try {
                      await launchUrlString(url);
                    } catch (e) {}
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(NovelPalette p) {
    return Divider(height: 1, thickness: 1, color: p.divider);
  }

  Widget _row(
    BuildContext context,
    String label,
    String value, {
    VoidCallback? onTap,
  }) {
    final p = context.novelPalette;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: p.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          if (onTap != null)
            Icon(Icons.chevron_right_rounded,
                size: 18, color: p.textSecondary),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }

  void _openFollow(BuildContext context, int id, {bool followMe = false}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (BuildContext context) {
          return Scaffold(
            appBar: AppBar(title: Text(I18n.of(context).followed)),
            body: FollowList(
              id: id,
              isNovel: _isNovel,
              isFollowMe: followMe,
            ),
          );
        },
      ),
    );
  }
}
