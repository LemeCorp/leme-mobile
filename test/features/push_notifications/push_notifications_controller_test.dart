import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/push_notifications/data/datasources/device_remote_datasource.dart';
import 'package:finance_app_mobile/features/push_notifications/data/datasources/push_messaging_datasource.dart';
import 'package:finance_app_mobile/features/push_notifications/data/repositories/device_repository_impl.dart';
import 'package:finance_app_mobile/features/push_notifications/domain/entities/push_notice.dart';
import 'package:finance_app_mobile/features/push_notifications/domain/repositories/device_repository.dart';
import 'package:finance_app_mobile/features/push_notifications/domain/usecases/device_usecases.dart';
import 'package:finance_app_mobile/features/push_notifications/presentation/controllers/push_notifications_controller.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

/// O FCM em memória: o FID chega por onRegistered depois de register().
class _FakeMessaging implements PushMessagingDataSource {
  bool available = true;
  int initializations = 0;
  int registrations = 0;
  int unregistrations = 0;
  final _registered = StreamController<String>.broadcast();
  final _messages = StreamController<PushNotice>.broadcast();

  @override
  String get platform => 'ANDROID';

  @override
  Future<bool> initialize() async {
    initializations++;
    return available;
  }

  @override
  Future<void> register() async {
    registrations++;
    _registered.add('fid-1');
  }

  @override
  Stream<String> get onRegistered => _registered.stream;

  void rotate(String fid) => _registered.add(fid);

  void receive(PushNotice notice) => _messages.add(notice);

  @override
  Stream<PushNotice> get onMessage => _messages.stream;

  @override
  Future<void> unregister() async => unregistrations++;
}

class _FakeDevices implements DeviceRepository {
  final registered = <(String, String)>[];
  final unregistered = <String>[];
  bool fail = false;

  @override
  Future<Either<ApiFailure, Unit>> register(
    String token,
    String platform,
  ) async {
    if (fail) return const Left(ApiFailure('Sem conexão.'));
    registered.add((token, platform));
    return const Right(unit);
  }

  @override
  Future<Either<ApiFailure, Unit>> unregister(String token) async {
    unregistered.add(token);
    return const Right(unit);
  }
}

/// API do Leme em memória para as rotas de aparelhos.
class _FakeApi implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(null),
      204,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeMessaging messaging;
  late _FakeDevices devices;
  late PushNotificationsController controller;

  setUp(() {
    messaging = _FakeMessaging();
    devices = _FakeDevices();
    controller = PushNotificationsController(
      messaging,
      RegisterDeviceUseCase(devices),
      UnregisterDeviceUseCase(devices),
    );
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('ao abrir, registra o aparelho na API com o FID do FCM', () async {
    await controller.start();
    await settle();

    expect(devices.registered, [('fid-1', 'ANDROID')]);
  });

  test('abrir de novo não registra outra vez', () async {
    await controller.start();
    await settle();
    await controller.start();
    await settle();

    expect(messaging.initializations, 1);
    expect(messaging.registrations, 1);
    expect(devices.registered, hasLength(1));
  });

  test('se a API não guardou, a próxima abertura manda o mesmo FID', () async {
    devices.fail = true;
    await controller.start();
    await settle();
    expect(devices.registered, isEmpty);

    devices.fail = false;
    await controller.start();

    expect(devices.registered, [('fid-1', 'ANDROID')]);
    expect(messaging.registrations, 1);
  });

  test('FID novo do FCM vai para a API', () async {
    await controller.start();
    await settle();

    messaging.rotate('fid-2');
    await settle();

    expect(devices.registered.map((r) => r.$1), ['fid-1', 'fid-2']);
  });

  test('sem Firebase configurado (ou sem permissão), fica desligado', () async {
    messaging.available = false;

    await controller.start();

    expect(messaging.registrations, 0);
    expect(devices.registered, isEmpty);
  });

  test('repassa o push que chega com o app aberto', () async {
    final notices = <PushNotice>[];
    controller.notices.listen(notices.add);
    await controller.start();

    messaging.receive(
      const PushNotice(type: PushNotice.openFinanceExpenses, count: 2),
    );
    await settle();

    expect(notices.single.isOpenFinanceExpenses, isTrue);
    expect(notices.single.count, 2);
  });

  test('ao sair, tira o aparelho da API e do FCM', () async {
    await controller.start();
    await settle();

    await controller.stop();

    expect(devices.unregistered, ['fid-1']);
    expect(messaging.unregistrations, 1);
  });

  test('o aparelho vai para /users/{id}/devices', () async {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'user-1'});
    final api = _FakeApi();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = api;
    final repository = DeviceRepositoryImpl(
      DeviceRemoteDataSource(dio, const FlutterSecureStorage()),
    );

    await repository.register('fid:1/a', 'IOS');
    await repository.unregister('fid:1/a');

    expect(api.requests.first.method, 'POST');
    expect(api.requests.first.path, '/users/user-1/devices');
    expect(api.requests.first.data, {'token': 'fid:1/a', 'platform': 'IOS'});
    expect(api.requests.last.method, 'DELETE');
    expect(
      api.requests.last.uri.path,
      '/api/users/user-1/devices/fid%3A1%2Fa',
    );
  });
}
