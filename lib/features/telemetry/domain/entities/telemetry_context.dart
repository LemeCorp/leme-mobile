import 'package:equatable/equatable.dart';

/// O que vale para todos os eventos desta instalação.
class TelemetryContext extends Equatable {
  const TelemetryContext({
    required this.anonymousId,
    required this.platform,
    required this.appVersion,
  });

  /// Identifica a instalação, antes e depois do login.
  final String anonymousId;

  /// `ANDROID` ou `IOS`.
  final String platform;

  /// Versão e build, como `1.0.0+4`.
  final String appVersion;

  @override
  List<Object?> get props => [anonymousId, platform, appVersion];
}
