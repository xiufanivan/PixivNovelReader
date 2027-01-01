import 'package:flutter/foundation.dart';

/// 收藏状态变化时递增，让书架里的「收藏」页在返回时自动重新拉取。
final ValueNotifier<int> novelBookmarkRevision = ValueNotifier<int>(0);
