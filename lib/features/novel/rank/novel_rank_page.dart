import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_list.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez/app/theme/novel_theme.dart';

class NovelRankPage extends ConsumerStatefulWidget {
  const NovelRankPage({super.key});

  @override
  _NovelRankPageState createState() => _NovelRankPageState();
}

class _NovelRankPageState extends ConsumerState<NovelRankPage>
    with AutomaticKeepAliveClientMixin {
  static const _modes = <(String, String)>[
    ('day', '日榜'),
    ('week', '周榜'),
    ('day_male', '男性向'),
    ('day_female', '女性向'),
    ('week_ai', 'AI 周榜'),
  ];

  String _mode = 'day';
  String? _queryDate;
  DateTime _pickedDate = DateTime.now();

  String _toRequestDate(DateTime dateTime) {
    final m = dateTime.month.toString().padLeft(2, '0');
    final d = dateTime.day.toString().padLeft(2, '0');
    return "${dateTime.year}-$m-$d";
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _pickedDate.isAfter(now) ? now : _pickedDate,
      locale: ref.read(userSettingProvider).locale,
      firstDate: DateTime(2007, 8),
      lastDate: now,
    );
    if (date != null && mounted) {
      setState(() {
        _pickedDate = date;
        _queryDate = _toRequestDate(date);
      });
    }
  }

  String get _dateLabel {
    if (_queryDate == null) return '今日';
    return '${_pickedDate.year}.${_pickedDate.month.toString().padLeft(2, '0')}.${_pickedDate.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = context.novelPalette;
    return Column(
      children: [
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final mode in _modes) ...[
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _mode = mode.$1),
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _mode == mode.$1 ? p.primary : p.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _mode == mode.$1 ? p.primary : p.divider,
                      ),
                    ),
                    child: Text(
                      mode.$2,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _mode == mode.$1 ? p.onAccent : p.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _pickDate,
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.divider),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: p.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _dateLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 1),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 15,
                        color: p.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pixiv 官方小说榜单',
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Builder(
            builder: (context) {
              final cacheTag = 'rank_${_mode}_${_queryDate ?? 'today'}';
              return NovelLightingList(
                key: ValueKey(cacheTag),
                providerTag: cacheTag,
                futureGet: () => apiClient.getNovelRanking(_mode, _queryDate),
                showRank: true,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}
