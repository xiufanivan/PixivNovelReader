import 'package:flutter/foundation.dart';

/// 本地阅读进度变化通知：保存进度、删除进度或恢复备份后自增。
final ValueNotifier<int> novelProgressRevision = ValueNotifier<int>(0);

void notifyNovelProgressChanged() {
  novelProgressRevision.value = novelProgressRevision.value + 1;
}
