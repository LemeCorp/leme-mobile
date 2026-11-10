import 'package:flutter/material.dart';

import '../../../budget/presentation/controllers/safe_notifier.dart';

enum OpenFinanceLoginStatus { initial, loading, success }

/// Login do Open Finance com dados mockados: espera [latency] e sempre entra.
class OpenFinanceLoginController extends ChangeNotifier with SafeNotifier {
  final Duration latency;

  OpenFinanceLoginStatus _status = OpenFinanceLoginStatus.initial;

  OpenFinanceLoginController({
    this.latency = const Duration(milliseconds: 800),
  });

  OpenFinanceLoginStatus get status => _status;

  Future<void> login({
    required String clientId,
    required String clientSecret,
  }) async {
    _status = OpenFinanceLoginStatus.loading;
    notifyListeners();

    await Future<void>.delayed(latency);

    _status = OpenFinanceLoginStatus.success;
    notifyListeners();
  }
}
