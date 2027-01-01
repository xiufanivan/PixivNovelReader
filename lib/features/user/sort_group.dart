import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';
class SortGroup extends StatefulWidget {
  final List<String> children;
  final Function onChange;
  final int initIndex;

  const SortGroup({
    Key? key,
    required this.children,
    required this.onChange,
    this.initIndex = 0,
  }) : super(key: key);

  @override
  _SortGroupState createState() => _SortGroupState();
}

class _SortGroupState extends State<SortGroup> {
  int index = 0;

  @override
  void initState() {
    index = widget.initIndex;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < widget.children.length; i++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticUtil.selectionClick();
                setState(() => index = i);
                widget.onChange(i);
              },
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: index == i ? p.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  widget.children[i],
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: index == i ? FontWeight.w700 : FontWeight.w600,
                    color: index == i ? p.primary : p.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
