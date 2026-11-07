import 'package:flutter/foundation.dart';

/// Controllers criados por tela são descartados com ela, mesmo com uma
/// requisição em andamento: a resposta que chegar depois é ignorada.
mixin SafeNotifier on ChangeNotifier {
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
