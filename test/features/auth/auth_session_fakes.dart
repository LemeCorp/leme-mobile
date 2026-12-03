import 'dart:convert';

import 'package:finance_app_mobile/core/security/biometric_service.dart';
import 'package:finance_app_mobile/features/auth/domain/entities/login_result.dart';
import 'package:finance_app_mobile/features/auth/domain/entities/user.dart';
import 'package:finance_app_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fpdart/fpdart.dart';

/// Armazenamento seguro em memória.
class MemoryStorage implements FlutterSecureStorage {
  MemoryStorage([Map<String, String>? initial]) : data = {...?initial};

  final Map<String, String> data;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => data[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      data.remove(key);
    } else {
      data[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => data.remove(key);

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => data.clear();
}

class FakeBiometrics implements BiometricService {
  FakeBiometrics({this.available = true, this.confirms = true});

  final bool available;
  final bool confirms;
  int prompts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    prompts++;
    return confirms;
  }
}

/// Repositório de login que aceita uma única senha e conta as chamadas.
class FakeLoginRepository implements AuthRepository {
  FakeLoginRepository({this.validPassword = '123456', this.token = 'new-jwt'});

  final String validPassword;
  final String token;
  final calls = <({String login, String password})>[];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Either<String, LoginResult>> login({
    required String login,
    required String password,
  }) async {
    calls.add((login: login, password: password));
    if (password != validPassword) return const Left('Credenciais inválidas');
    return Right(
      LoginResult(
        token: token,
        user: const User(
          id: '1',
          name: 'Ana',
          lastName: 'Silva',
          email: 'a@b.com',
        ),
      ),
    );
  }
}

/// JWT sem assinatura válida, só com `exp` (basta para o CheckAuthUseCase).
String fakeJwt({required Duration expiresIn}) {
  String encode(Map<String, Object?> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final exp = DateTime.now().add(expiresIn).millisecondsSinceEpoch ~/ 1000;
  return '${encode({'alg': 'none'})}.${encode({'exp': exp})}.sig';
}
