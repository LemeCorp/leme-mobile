import 'package:finance_app_mobile/features/assistant/domain/services/assistant_entry_preference.dart';
import 'package:finance_app_mobile/features/assistant/presentation/widgets/assistant_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../auth/auth_session_fakes.dart';

void main() {
  test('primeira vez: sem escolha salva', () async {
    final preference = AssistantEntryPreference(MemoryStorage());

    expect(await preference.read(), isNull);
  });

  test('lembra a última escolha, nos dois sentidos', () async {
    final storage = MemoryStorage();
    final preference = AssistantEntryPreference(storage);

    await preference.save(AssistantEntryMode.assistant);
    expect(await preference.read(), AssistantEntryMode.assistant);

    await preference.save(AssistantEntryMode.manual);
    expect(await preference.read(), AssistantEntryMode.manual);
    expect(storage.data[AssistantEntryPreference.storageKey], 'manual');
  });

  test('valor desconhecido no aparelho é ignorado', () async {
    final preference = AssistantEntryPreference(
      MemoryStorage({AssistantEntryPreference.storageKey: 'outro'}),
    );

    expect(await preference.read(), isNull);
  });
}
