/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 *
 */

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pixez/core/services/prefer.dart';
import 'package:pixez/data/models/account.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'account_store.freezed.dart';
part 'account_store.g.dart';
@freezed
abstract class AccountState with _$AccountState {
  const factory AccountState({
    AccountPersist? now,
    @Default(0) int index,
    @Default([]) List<AccountPersist> accounts,
    @Default(false) bool fetching,
  }) = _AccountState;
}

@Riverpod(keepAlive: true)
class AccountStore extends _$AccountStore {
  AccountProvider accountProvider = new AccountProvider();

  @override
  AccountState build() {
    return const AccountState();
  }

  Future<void> deleteAll() async {
    await accountProvider.open();
    await accountProvider.deleteAll();
    await Prefer.init();
    await Prefer.remove('account_select_num');
    state = const AccountState();
  }

  Future<void> updateSingle(AccountPersist accountPersist) async {
    await accountProvider.open();
    await accountProvider.update(accountPersist);
    await fetch();
  }

  /// 单账号模式：登录时替换本机原有登录信息。
  Future<void> saveSingle(AccountPersist accountPersist) async {
    await accountProvider.open();
    await accountProvider.deleteAll();
    await accountProvider.insert(accountPersist);
    await Prefer.init();
    await Prefer.remove('account_select_num');
    await fetch();
  }

  Future<void> fetch() async {
    state = state.copyWith(fetching: true);
    try {
      await accountProvider.open();
      final list = await accountProvider.getAllAccount();
      if (list.isEmpty) {
        state = state.copyWith(
          accounts: const [],
          index: 0,
          now: null,
          fetching: false,
        );
        return;
      }
      await Prefer.init();
      final savedIndex = Prefer.getInt('account_select_num') ?? 0;
      final selected = list[savedIndex.clamp(0, list.length - 1)];
      // 从旧版本的多账号数据迁移到单账号：只保留当前选中的账号。
      for (final account in list) {
        if (account.id != null && account.id != selected.id) {
          await accountProvider.delete(account.id!);
        }
      }
      state = state.copyWith(
        accounts: [selected],
        index: 0,
        now: selected,
        fetching: false,
      );
    } catch (e) {
      state = state.copyWith(fetching: false);
    }
  }
}
