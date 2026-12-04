import 'package:finance_app_mobile/features/auth/domain/entities/user.dart';
import 'package:finance_app_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/sync_user_avatar_usecase.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _FakeRepository implements AuthRepository {
  int calls = 0;
  Either<String, User> response = const Right(
    User(id: '1', name: 'Ana', lastName: 'Silva', email: 'ana@leme.com'),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  /// Roda no meio da busca, antes da resposta chegar.
  Future<void> Function()? whileFetching;

  @override
  Future<Either<String, User>> getUser(String id) async {
    calls++;
    await whileFetching?.call();
    return response;
  }
}

User _user({String? avatar}) => User(
  id: '1',
  name: 'Ana',
  lastName: 'Silva',
  email: 'ana@leme.com',
  avatar: avatar,
);

void main() {
  const storage = FlutterSecureStorage();
  late _FakeRepository repository;
  late SyncUserAvatarUseCase useCase;

  setUp(() {
    repository = _FakeRepository();
    useCase = SyncUserAvatarUseCase(repository, storage);
  });

  test('sem cópia no aparelho, busca na API e guarda', () async {
    FlutterSecureStorage.setMockInitialValues({'user_id': '1'});
    repository.response = Right(_user(avatar: 'avatar:polvo'));

    expect(await useCase.execute(), 'avatar:polvo');
    expect(await storage.read(key: 'user_avatar'), 'avatar:polvo');

    // Da segunda vez em diante usa a cópia.
    expect(await useCase.execute(), 'avatar:polvo');
    expect(repository.calls, 1);
  });

  test(
    'a API sem avatar fica guardada como vazio e não busca de novo',
    () async {
      FlutterSecureStorage.setMockInitialValues({'user_id': '1'});
      repository.response = Right(_user());

      expect(await useCase.execute(), isNull);
      expect(await storage.read(key: 'user_avatar'), '');
      expect(await useCase.execute(), isNull);
      expect(repository.calls, 1);
    },
  );

  test('com cópia no aparelho, não chama a API', () async {
    FlutterSecureStorage.setMockInitialValues({
      'user_id': '1',
      'user_avatar': 'avatar:navio',
    });

    expect(await useCase.execute(), 'avatar:navio');
    expect(repository.calls, 0);
  });

  test('se a API falhar, devolve nulo e tenta de novo depois', () async {
    FlutterSecureStorage.setMockInitialValues({'user_id': '1'});
    repository.response = const Left('offline');

    expect(await useCase.execute(), isNull);
    expect(await storage.read(key: 'user_avatar'), isNull);

    repository.response = Right(_user(avatar: 'avatar:farol'));
    expect(await useCase.execute(), 'avatar:farol');
    expect(repository.calls, 2);
  });

  test(
    'a resposta da API não apaga um avatar salvo no Perfil durante a busca',
    () async {
      FlutterSecureStorage.setMockInitialValues({'user_id': '1'});
      repository.response = Right(_user());
      repository.whileFetching = () =>
          storage.write(key: 'user_avatar', value: 'avatar:polvo');

      expect(await useCase.execute(), 'avatar:polvo');
      expect(await storage.read(key: 'user_avatar'), 'avatar:polvo');
    },
  );
}
