import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:finance_app_mobile/features/auth/data/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  Map<String, dynamic> responseBody = {
    'id': '1',
    'name': 'Ana',
    'lastName': 'Silva',
    'email': 'ana@leme.com',
    'avatar': 'avatar:capitao',
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(responseBody),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;
  late AuthRemoteDataSource datasource;

  setUp(() {
    adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = adapter;
    datasource = AuthRemoteDataSource(dio);
  });

  Map<String, dynamic> sentBody() =>
      adapter.requests.single.data as Map<String, dynamic>;

  test('UserModel lê o avatar (e aceita a ausência dele)', () {
    final withAvatar = UserModel.fromJson(adapter.responseBody);
    final without = UserModel.fromJson({
      'id': '1',
      'name': 'Ana',
      'lastName': 'Silva',
      'email': 'ana@leme.com',
    });

    expect(withAvatar.toEntity().avatar, 'avatar:capitao');
    expect(without.toEntity().avatar, isNull);
  });

  test('updateUser manda o avatar escolhido', () async {
    final user = await datasource.updateUser(id: '1', avatar: 'avatar:capitao');

    expect(sentBody(), {'avatar': 'avatar:capitao'});
    expect(user.avatar, 'avatar:capitao');
  });

  test('clearAvatar manda avatar nulo explícito', () async {
    await datasource.updateUser(id: '1', name: 'Ana', clearAvatar: true);

    expect(sentBody(), containsPair('avatar', null));
  });

  test(
    'sem avatar, updateUser não manda a chave (a API mantém o atual)',
    () async {
      await datasource.updateUser(id: '1', name: 'Ana');

      expect(sentBody().containsKey('avatar'), isFalse);
    },
  );

  test('getUser busca GET /users/{id}', () async {
    final user = await datasource.getUser('1');

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/api/users/1');
    expect(user.avatar, 'avatar:capitao');
  });
}
