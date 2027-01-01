import 'package:material_ui/material_ui.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/features/novel/reader/novel_reader_blocks.dart';
import 'package:pixez/features/novel/reader/novel_reader_theme.dart';

class ReaderDirectorySheet extends StatefulWidget {
  const ReaderDirectorySheet({
    super.key,
    required this.palette,
    required this.seriesChapters,
    required this.currentId,
    required this.blocks,
    required this.currentBlockIndex,
    required this.onSelectSeries,
    required this.onJumpProgress,
  });

  final NovelReaderPalette palette;
  final List<Novel> seriesChapters;
  final int currentId;
  final List<ReaderBlock> blocks;
  final int currentBlockIndex;
  final ValueChanged<Novel> onSelectSeries;
  final ValueChanged<double> onJumpProgress;

  @override
  State<ReaderDirectorySheet> createState() => _ReaderDirectorySheetState();
}

class _DirectoryEntry {
  final bool header;
  final String title;
  final String? subtitle;
  final String? leading;
  final bool current;
  final bool showVolumeIcon;
  final double height;
  final VoidCallback? onTap;

  const _DirectoryEntry.header({required this.title, required this.subtitle})
    : header = true,
      leading = null,
      current = false,
      showVolumeIcon = false,
      height = 52,
      onTap = null;

  const _DirectoryEntry.chapter({
    required this.title,
    required this.leading,
    required this.current,
    required this.onTap,
    this.showVolumeIcon = false,
    this.height = 64,
  }) : header = false,
       subtitle = null;

  const _DirectoryEntry.empty()
    : header = false,
      title = '这篇小说没有分章目录',
      subtitle = null,
      leading = null,
      current = false,
      showVolumeIcon = false,
      height = 88,
      onTap = null;
}

class _ReaderDirectorySheetState extends State<ReaderDirectorySheet> {
  late final List<_DirectoryEntry> _entries;
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _entries = _buildEntries();
    var offset = 0.0;
    for (final entry in _entries) {
      if (entry.current) break;
      offset += entry.height;
    }
    _controller = ScrollController(
      initialScrollOffset: offset > 100 ? offset - 100 : 0,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<_DirectoryEntry> _buildEntries() {
    final entries = <_DirectoryEntry>[];
    final seriesChapters = widget.seriesChapters;
    if (seriesChapters.isNotEmpty) {
      entries.add(
        _DirectoryEntry.header(
          title: '目录',
          subtitle: '共 ${seriesChapters.length} 章',
        ),
      );
      for (var i = 0; i < seriesChapters.length; i++) {
        final novel = seriesChapters[i];
        final current = novel.id == widget.currentId;
        entries.add(
          _DirectoryEntry.chapter(
            title: novel.title.trim().isEmpty ? '第 ${i + 1} 章' : novel.title,
            leading: '${i + 1}',
            current: current,
            showVolumeIcon: current,
            onTap: () {
              Navigator.of(context).pop();
              if (!current) widget.onSelectSeries(novel);
            },
          ),
        );
      }
      return entries;
    }

    final chapters = <MapEntry<int, String>>[];
    for (var i = 0; i < widget.blocks.length; i++) {
      if (widget.blocks[i].type == ReaderBlockType.chapterTitle) {
        chapters.add(MapEntry(i, widget.blocks[i].text));
      }
    }
    if (chapters.isEmpty) {
      entries.add(const _DirectoryEntry.empty());
      return entries;
    }
    entries.add(
      _DirectoryEntry.header(title: '章节目录', subtitle: '共 ${chapters.length} 节'),
    );
    for (var i = 0; i < chapters.length; i++) {
      final entry = chapters[i];
      final current =
          widget.currentBlockIndex >= entry.key &&
          (i + 1 >= chapters.length ||
              widget.currentBlockIndex < chapters[i + 1].key);
      entries.add(
        _DirectoryEntry.chapter(
          title: entry.value,
          leading: '${i + 1}',
          current: current,
          height: 48,
          onTap: () {
            Navigator.of(context).pop();
            final target = widget.blocks.isEmpty
                ? 0.0
                : entry.key / widget.blocks.length;
            widget.onJumpProgress(target);
          },
        ),
      );
    }
    return entries;
  }

  Widget _buildEntry(_DirectoryEntry entry) {
    final pal = widget.palette;
    if (entry.header) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
        child: Row(
          children: [
            Text(
              entry.title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: pal.text,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              entry.subtitle ?? '',
              style: TextStyle(fontSize: 12, color: pal.secondary),
            ),
          ],
        ),
      );
    }
    if (entry.onTap == null) {
      return Center(
        child: Text(
          entry.title,
          style: TextStyle(fontSize: 13, color: pal.secondary),
        ),
      );
    }
    return InkWell(
      onTap: entry.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                entry.leading ?? '',
                style: TextStyle(
                  color: entry.current ? pal.accent : pal.secondary,
                  fontSize: 13,
                ),
              ),
            ),
            Expanded(
              child: Text(
                entry.title,
                maxLines: entry.height >= 64 ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: entry.current ? FontWeight.w700 : FontWeight.w400,
                  color: entry.current ? pal.accent : pal.text,
                ),
              ),
            ),
            if (entry.showVolumeIcon)
              Icon(Icons.volume_up_rounded, size: 16, color: pal.accent),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        child: ListView.builder(
          controller: _controller,
          padding: const EdgeInsets.only(bottom: 8),
          itemCount: _entries.length,
          itemBuilder: (context, index) {
            final entry = _entries[index];
            return SizedBox(height: entry.height, child: _buildEntry(entry));
          },
        ),
      ),
    );
  }
}
