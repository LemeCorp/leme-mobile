import 'dart:math';

final Random _secure = Random.secure();

/// Id aleatório de 32 caracteres hexadecimais (128 bits), para instalação,
/// sessão e evento. O backend aceita de 8 a 64 letras, números e hífen.
String newTelemetryId([Random? random]) {
  final source = random ?? _secure;
  final buffer = StringBuffer();
  for (var i = 0; i < 4; i++) {
    buffer.write(source.nextInt(0x100000000).toRadixString(16).padLeft(8, '0'));
  }
  return buffer.toString();
}
