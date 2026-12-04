import 'package:flutter/widgets.dart';

import 'avatar_paintings.dart';

/// Avatar ilustrado que o usuário escolhe no Perfil, no lugar de uma foto.
///
/// Na API o avatar fica no campo `avatar` do usuário como `avatar:<id>`
/// (ex.: `avatar:capitao`). O prefixo separa os avatares do app de uma futura
/// URL de foto; qualquer valor desconhecido cai na inicial do nome.
class LemeAvatarPreset {
  final String id;
  final String label;
  final Color background;
  final void Function(Canvas canvas) paint;

  const LemeAvatarPreset({
    required this.id,
    required this.label,
    required this.background,
    required this.paint,
  });

  static const prefix = 'avatar:';

  /// Valor gravado no campo `avatar` da API.
  String get value => '$prefix$id';
}

/// Os 10 avatares, na ordem do seletor: tema pirata, navegação e mar.
const lemeAvatarPresets = <LemeAvatarPreset>[
  LemeAvatarPreset(
    id: 'capitao',
    label: 'Capitão',
    background: Color(0xFF22506B),
    paint: paintCapitao,
  ),
  LemeAvatarPreset(
    id: 'marujo',
    label: 'Marujo',
    background: Color(0xFF3A7CA5),
    paint: paintMarujo,
  ),
  LemeAvatarPreset(
    id: 'caveira',
    label: 'Caveira',
    background: Color(0xFF7A2E2E),
    paint: paintCaveira,
  ),
  LemeAvatarPreset(
    id: 'papagaio',
    label: 'Papagaio',
    background: Color(0xFF1F6B4F),
    paint: paintPapagaio,
  ),
  LemeAvatarPreset(
    id: 'polvo',
    label: 'Polvo',
    background: Color(0xFF4A3B78),
    paint: paintPolvo,
  ),
  LemeAvatarPreset(
    id: 'baleia',
    label: 'Baleia',
    background: Color(0xFF1D3F73),
    paint: paintBaleia,
  ),
  LemeAvatarPreset(
    id: 'navio',
    label: 'Navio',
    background: Color(0xFFE0A458),
    paint: paintNavio,
  ),
  LemeAvatarPreset(
    id: 'farol',
    label: 'Farol',
    background: Color(0xFF2A3550),
    paint: paintFarol,
  ),
  LemeAvatarPreset(
    id: 'ancora',
    label: 'Âncora',
    background: Color(0xFF2D7D7A),
    paint: paintAncora,
  ),
  LemeAvatarPreset(
    id: 'rosa_dos_ventos',
    label: 'Rosa dos ventos',
    background: Color(0xFF5C4630),
    paint: paintRosaDosVentos,
  ),
];

/// Avatar do catálogo para o valor do campo `avatar`, ou nulo se não for um.
LemeAvatarPreset? lemeAvatarPresetFor(String? value) {
  if (value == null || !value.startsWith(LemeAvatarPreset.prefix)) return null;
  final id = value.substring(LemeAvatarPreset.prefix.length);
  for (final preset in lemeAvatarPresets) {
    if (preset.id == id) return preset;
  }
  return null;
}

/// Desenho do avatar (sem fundo), ocupando um quadrado de [size].
class LemeAvatarArt extends StatelessWidget {
  final LemeAvatarPreset preset;
  final double size;

  const LemeAvatarArt({super.key, required this.preset, required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _AvatarPainter(preset),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  final LemeAvatarPreset preset;

  const _AvatarPainter(this.preset);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 1024);
    preset.paint(canvas);
  }

  @override
  bool shouldRepaint(covariant _AvatarPainter oldDelegate) =>
      oldDelegate.preset.id != preset.id;
}
