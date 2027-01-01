import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/user/follow_detail_alert.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';
class UserFollowButton extends StatefulWidget {
  final int id;
  final bool followed;
  final Future<Null> Function() onPressed;
  final Function(bool follow, String restrict) onConfirm;
  const UserFollowButton({
    super.key,
    required this.id,
    required this.followed,
    required this.onPressed,
    required this.onConfirm,
  });

  @override
  State<UserFollowButton> createState() => _UserFollowButtonState();
}

class _UserFollowButtonState extends State<UserFollowButton> {
  late bool _followed;
  late Future<Null> Function() _onPressed;
  bool _loading = false;
  @override
  void initState() {
    _followed = widget.followed;
    _onPressed = widget.onPressed;
    super.initState();
  }

  @override
  void didUpdateWidget(covariant UserFollowButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_followed != widget.followed) {
      setState(() {
        _followed = widget.followed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    if (_loading) {
      return Container(
        height: 30,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.divider),
        ),
        child: SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(strokeWidth: 1.5, color: p.primary),
        ),
      );
    }
    if (_followed) {
      return GestureDetector(
        onTap: () async {
          HapticUtil.light();
          setState(() {
            _loading = true;
            _onPressed().then((value) {
              _loading = false;
            });
          });
        },
        onLongPress: () {
          _longPressAction();
        },
        child: Container(
          height: 30,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: p.primarySoft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: p.divider),
          ),
          child: Text(
            I18n.of(context).followed,
            style: TextStyle(
              color: p.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: () {
        HapticUtil.medium();
        _onPressed();
      },
      onLongPress: () {
        _longPressAction();
      },
      child: Container(
        height: 30,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: p.primary,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          I18n.of(context).follow,
          style: TextStyle(
            color: p.onAccent,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  _longPressAction() {
    HapticUtil.heavy();
    showDialog(
      context: context,
      builder: (context) {
        return FollowDetailAlert(
          id: widget.id,
          onConfirm: (follow, restrict) {
            widget.onConfirm(follow, restrict);
          },
        );
      },
    );
  }
}
