/// Motivos pelos quais a voz não funcionou. O chat mostra cada um em
/// português simples e o usuário sempre pode digitar.
enum VoiceInputIssue {
  /// O usuário negou o microfone (ou o reconhecimento de fala): dá para pedir
  /// de novo.
  permissionDenied,

  /// Negado de vez: o sistema não pergunta mais, só as configurações resolvem.
  permissionPermanentlyDenied,

  /// O aparelho não tem reconhecimento de voz (ou não no idioma e no modo
  /// "só no aparelho" que o Leme exige).
  unavailable,

  /// A escuta terminou sem nenhuma fala reconhecida.
  noSpeech,

  /// Qualquer outra falha do reconhecimento.
  failed,
}

/// Reconhecimento de voz **no aparelho**: o áudio nunca vai para o servidor do
/// Leme. Só o texto reconhecido vira mensagem, e o usuário o revisa antes de
/// enviar.
///
/// Uma escuta por vez. Quem chama [start] recebe o texto aos poucos em
/// `onWords` (sempre a frase inteira até agora, não só o trecho novo) e um
/// único `onDone` quando a escuta termina sozinha (silêncio, tempo máximo ou
/// erro) ou depois de [stop].
abstract interface class VoiceInputService {
  /// O aparelho/plataforma tem reconhecimento de voz de modo geral. Falso
  /// esconde o microfone.
  bool get isSupported;

  /// Pede as permissões (na primeira vez) e começa a ouvir. Devolve `null` se
  /// começou, ou o motivo de não ter começado (e então `onDone` não é
  /// chamado).
  Future<VoiceInputIssue?> start({
    required void Function(String words) onWords,
    required void Function(VoiceInputIssue? issue) onDone,
  });

  /// Para de ouvir e entrega o que já foi reconhecido (ainda pode chegar um
  /// último `onWords`, seguido de `onDone`).
  Future<void> stop();

  /// Para e descarta: nenhum `onWords`/`onDone` chega depois. Libera o
  /// microfone.
  Future<void> cancel();

  /// Abre as configurações do app no sistema (para liberar o microfone).
  Future<void> openSettings();
}
