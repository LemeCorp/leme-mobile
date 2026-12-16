import 'package:finance_app_mobile/core/session/session_events.dart';
import 'package:finance_app_mobile/core/storage/secure_storage_wipe.dart';
import 'package:finance_app_mobile/features/auth/domain/entities/login_result.dart';
import 'package:finance_app_mobile/features/auth/domain/entities/user.dart';
import 'package:finance_app_mobile/features/auth/domain/services/auth_session_store.dart';
import 'package:finance_app_mobile/features/plans/data/services/secure_iap_rejected_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

LoginResult _login(String id) => LoginResult(
  token: 'token-$id',
  user: User(id: id, name: 'Ana', lastName: 'Silva', email: '$id@leme.app'),
);

void main() {
  late FlutterSecureStorage storage;
  late AuthSessionStore store;
  final started = <String?>[];
  var ended = 0;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    storage = const FlutterSecureStorage();
    store = AuthSessionStore(storage);
    started.clear();
    ended = 0;
    SessionEvents.listen(
      'teste',
      onStarted: (id) async => started.add(id),
      onEnded: () async => ended++,
    );
  });

  tearDown(SessionEvents.clearListeners);

  group('avisos de sessão', () {
    test('login grava a sessão e avisa quem entrou', () async {
      await store.saveSession(_login('u1'), login: 'a', password: 'b');

      expect(started, ['u1']);
      expect(ended, 0);
    });

    test('apagar a sessão (sair da conta) avisa o fim', () async {
      await store.saveSession(_login('u1'), login: 'a', password: 'b');
      await store.clear();

      expect(ended, 1);
      expect(await storage.read(key: 'user_id'), isNull);
    });

    test('wipeSecureStorage avisa o fim (logout das configurações)', () async {
      await wipeSecureStorage(storage);

      expect(ended, 1);
    });

    test('app aberto já logado avisa o usuário guardado', () async {
      await storage.write(key: 'user_id', value: 'u7');
      await store.announceRestored();

      expect(started, ['u7']);
    });

    test('app aberto sem usuário guardado avisa com id nulo', () async {
      await store.announceRestored();

      expect(started, [null]);
    });

    test('outro usuário entra depois: dois avisos, nunca misturados', () async {
      await store.saveSession(_login('u1'), login: 'a', password: 'b');
      await store.clear();
      await store.saveSession(_login('u2'), login: 'c', password: 'd');

      expect(started, ['u1', 'u2']);
      expect(ended, 1);
    });

    test('ouvinte com defeito não derruba o login', () async {
      SessionEvents.listen(
        'quebrado',
        onStarted: (_) => throw StateError('falhou'),
        onEnded: () async => throw StateError('falhou'),
      );

      await store.saveSession(_login('u1'), login: 'a', password: 'b');
      await store.clear();

      expect(started, ['u1']);
      expect(ended, 1);
    });

    test('mesma chave substitui o ouvinte anterior', () async {
      var segundo = 0;
      SessionEvents.listen('teste', onEnded: () async => segundo++);
      await store.clear();

      expect(ended, 0);
      expect(segundo, 1);
    });
  });

  group('SecureIapRejectedStore', () {
    test('guarda, lista e limpa', () async {
      final rejected = SecureIapRejectedStore(storage);
      expect(await rejected.load(), isEmpty);

      await rejected.add('1');
      await rejected.add('2');
      await rejected.add('1');
      expect(await rejected.load(), {'1', '2'});

      await rejected.clear();
      expect(await rejected.load(), isEmpty);
    });

    test('guarda só os 50 mais recentes', () async {
      final rejected = SecureIapRejectedStore(storage);
      for (var i = 0; i < 60; i++) {
        await rejected.add('t$i');
      }
      final ids = await rejected.load();

      expect(ids.length, 50);
      expect(ids.contains('t0'), isFalse);
      expect(ids.contains('t59'), isTrue);
    });

    test('sair da conta apaga as recusas junto com a sessão', () async {
      final rejected = SecureIapRejectedStore(storage);
      await rejected.add('9');
      await store.clear();

      expect(await rejected.load(), isEmpty);
    });
  });
}
