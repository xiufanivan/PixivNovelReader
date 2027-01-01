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

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pixez/core/constants.dart';
import 'package:pixez/data/models/tags.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tag_history_store.freezed.dart';
part 'tag_history_store.g.dart';
@freezed
abstract class TagHistoryState with _$TagHistoryState {
  const factory TagHistoryState({
    @Default([]) List<TagsPersist> tags,
  }) = _TagHistoryState;
}

@Riverpod(keepAlive: true)
class TagHistoryStore extends _$TagHistoryStore {
  TagsPersistProvider tagsPersistProvider = TagsPersistProvider();
  static const EXPORT_TYPE = "history_tags";

  @override
  TagHistoryState build() {
    return const TagHistoryState();
  }

  Future<void> fetch() async {
    await tagsPersistProvider.open();
    var result = await tagsPersistProvider.getAllAccount();
    state = TagHistoryState(tags: result);
  }

  Future<void> insert(TagsPersist tagsPersist) async {
    await tagsPersistProvider.open();
    for (int i = 0; i < state.tags.length; i++) {
      if (state.tags[i].name == tagsPersist.name &&
          state.tags[i].type == Constants.type) {
        await tagsPersistProvider.delete(state.tags[i].id!);
      }
    }
    tagsPersist.type = Constants.type;
    await tagsPersistProvider.insert(tagsPersist);
    await fetch();
  }

  Future<void> delete(int id) async {
    await tagsPersistProvider.open();
    await tagsPersistProvider.delete(id);
    await fetch();
  }

  Future<void> deleteAll() async {
    await tagsPersistProvider.open();
    await tagsPersistProvider.deleteAll(type: Constants.type);
    await fetch();
  }
}
