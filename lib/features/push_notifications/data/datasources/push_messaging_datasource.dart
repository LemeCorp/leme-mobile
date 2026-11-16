import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../domain/entities/push_notice.dart';

/// O push do aparelho: permissão, registro no FCM e mensagens que chegam com
/// o app aberto. O aparelho é identificado pelo Firebase Installation ID
/// (FID), que chega por [onRegistered] depois de [register].
abstract class PushMessagingDataSource {
  /// `ANDROID` ou `IOS`, como a API guarda.
  String get platform;

  /// Liga o push. Falso quando não dá: plataforma sem push, Firebase sem
  /// configuração no `.env` ou permissão negada.
  Future<bool> initialize();

  Future<void> register();

  /// O FID do aparelho, a cada registro (e quando ele muda).
  Stream<String> get onRegistered;

  Stream<PushNotice> get onMessage;

  Future<void> unregister();
}

/// Firebase Cloud Messaging. A configuração do projeto do Firebase vem do
/// `.env` (FIREBASE_*); sem ela, o push fica desligado e o resto do app
/// funciona igual.
class FirebasePushMessagingDataSource implements PushMessagingDataSource {
  static bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  String get platform => _isIos ? 'IOS' : 'ANDROID';

  static String? _env(String key) {
    final value = dotenv.maybeGet(key)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  /// O app Android e o iOS do Firebase têm chave e id próprios.
  static FirebaseOptions? _options() {
    final suffix = _isIos ? 'IOS' : 'ANDROID';
    final apiKey = _env('FIREBASE_API_KEY_$suffix');
    final appId = _env('FIREBASE_APP_ID_$suffix');
    final senderId = _env('FIREBASE_MESSAGING_SENDER_ID');
    final projectId = _env('FIREBASE_PROJECT_ID');
    if (apiKey == null ||
        appId == null ||
        senderId == null ||
        projectId == null) {
      return null;
    }
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: senderId,
      projectId: projectId,
      iosBundleId: _isIos ? _env('FIREBASE_IOS_BUNDLE_ID') : null,
    );
  }

  @override
  Future<bool> initialize() async {
    if (!_supported) return false;
    final options = _options();
    if (options == null) return false;
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);

    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return false;
    }
    // No iOS, mostra o push também com o app aberto.
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    return true;
  }

  @override
  Future<void> register() => FirebaseMessaging.instance.register();

  @override
  Stream<String> get onRegistered => FirebaseMessaging.instance.onRegistered;

  @override
  Stream<PushNotice> get onMessage => FirebaseMessaging.onMessage.map(
    (message) => PushNotice(
      type: message.data['type'] as String?,
      title: message.notification?.title,
      body: message.notification?.body,
      count: int.tryParse('${message.data['count'] ?? ''}') ?? 0,
    ),
  );

  @override
  Future<void> unregister() => FirebaseMessaging.instance.unregister();
}
