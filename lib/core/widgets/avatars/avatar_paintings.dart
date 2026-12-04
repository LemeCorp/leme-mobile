import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Desenhos dos avatares do Leme, na grade 1024×1024 dos desenhos da marca.
///
/// Formas chapadas e cheias, sem traços finos: o menor tamanho em uso é o
/// avatar de 44 px do cabeçalho da Home. O fundo de cada avatar é pintado
/// pelo próprio [LemeAvatar], com a cor do catálogo.

const _ink = Color(0xFF1A1C22);
const _bone = Color(0xFFF2EEE3);
const _boneShade = Color(0xFFD9D2C1);
const _skin = Color(0xFFE9B48A);
const _skinShade = Color(0xFFD39A70);
const _blush = Color(0x55E0705F);
const _red = Color(0xFFC8423A);
const _redDark = Color(0xFF9E2F28);
const _brass = Color(0xFFD6AE62);
const _brassDark = Color(0xFFB8893E);
const _sea = Color(0xFF2F6FA8);
const _foam = Color(0xFFBFDDF5);
const _wood = Color(0xFF6B3F24);
const _woodDark = Color(0xFF4A2C1E);
const _light = Color(0xFFF3C77A);

Paint _fill(Color color) => Paint()..color = color;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Rect _oval(double cx, double cy, double width, double height) =>
    Rect.fromCenter(center: Offset(cx, cy), width: width, height: height);

/// Faixa de ondas que cobre a grade de [top] até a borda de baixo.
void _waves(Canvas canvas, {required double top, required Color color}) {
  const step = 128.0;
  const amplitude = 34.0;
  final path = Path()..moveTo(0, top);
  for (var x = 0.0; x < 1024; x += step) {
    path.quadraticBezierTo(x + step / 2, top - amplitude, x + step, top);
  }
  path
    ..lineTo(1024, 1024)
    ..lineTo(0, 1024)
    ..close();
  canvas.drawPath(path, _fill(color));
}

/// Ombros, pescoço, orelhas e rosto, centrados em x = 512.
void _head(
  Canvas canvas, {
  required double faceY,
  required double radius,
  required Color shirt,
}) {
  canvas.drawOval(_oval(512, 1070, 780, 440), _fill(shirt));
  canvas.drawRect(
    Rect.fromLTRB(452, faceY + radius * 0.6, 572, 880),
    _fill(_skinShade),
  );
  canvas.drawCircle(Offset(512 - radius, faceY + 20), 50, _fill(_skinShade));
  canvas.drawCircle(Offset(512 + radius, faceY + 20), 50, _fill(_skinShade));
  canvas.drawCircle(Offset(512, faceY), radius, _fill(_skin));
}

/// Capitão pirata: chapéu de três pontas, tapa-olho e barba.
void paintCapitao(Canvas canvas) {
  _head(canvas, faceY: 560, radius: 230, shirt: const Color(0xFF8E2F2B));
  // Camisa branca no decote do casaco.
  canvas.drawPath(
    Path()
      ..moveTo(430, 870)
      ..lineTo(594, 870)
      ..lineTo(512, 1000)
      ..close(),
    _fill(_bone),
  );

  // Barba e bigode.
  const beard = Color(0xFF4A2C1E);
  canvas.drawPath(
    Path()
      ..moveTo(285, 570)
      ..cubicTo(285, 770, 400, 870, 512, 880)
      ..cubicTo(624, 870, 739, 770, 739, 570)
      ..cubicTo(700, 660, 620, 700, 512, 700)
      ..cubicTo(404, 700, 324, 660, 285, 570)
      ..close(),
    _fill(beard),
  );
  canvas.drawOval(_oval(512, 760, 84, 44), _fill(const Color(0xFF2A1410)));
  canvas.drawOval(_oval(455, 705, 140, 62), _fill(beard));
  canvas.drawOval(_oval(569, 705, 140, 62), _fill(beard));

  // Nariz, olho, sobrancelha e tapa-olho.
  canvas.drawOval(_oval(512, 625, 64, 80), _fill(_skinShade));
  canvas.drawCircle(const Offset(600, 560), 28, _fill(_ink));
  canvas.drawLine(
    const Offset(558, 496),
    const Offset(646, 486),
    _stroke(beard, 28),
  );
  canvas.drawLine(
    const Offset(300, 610),
    const Offset(730, 420),
    _stroke(_ink, 22),
  );
  canvas.drawOval(_oval(424, 562, 120, 104), _fill(_ink));

  // Chapéu de três pontas com debrum de latão e caveirinha.
  final brim = Path()
    ..moveTo(854, 440)
    ..cubicTo(760, 390, 640, 370, 512, 405)
    ..cubicTo(384, 370, 264, 390, 170, 440);
  final hat = Path()
    ..moveTo(170, 440)
    ..cubicTo(220, 300, 330, 180, 512, 165)
    ..cubicTo(694, 180, 804, 300, 854, 440)
    ..cubicTo(760, 390, 640, 370, 512, 405)
    ..cubicTo(384, 370, 264, 390, 170, 440)
    ..close();
  canvas.drawPath(hat, _fill(_ink));
  canvas.drawPath(brim, _stroke(_brass, 26));
  canvas.drawCircle(const Offset(512, 290), 46, _fill(_bone));
  canvas.drawRect(const Rect.fromLTRB(486, 300, 538, 350), _fill(_bone));
  canvas.drawCircle(const Offset(494, 288), 12, _fill(_ink));
  canvas.drawCircle(const Offset(530, 288), 12, _fill(_ink));
}

/// Marujo navegante: gorro branco de marinheiro e lenço vermelho.
void paintMarujo(Canvas canvas) {
  _head(canvas, faceY: 580, radius: 220, shirt: const Color(0xFF1D3557));
  // Gola de marinheiro e lenço.
  canvas.drawPath(
    Path()
      ..moveTo(370, 860)
      ..lineTo(512, 990)
      ..lineTo(654, 860),
    _stroke(_bone, 30),
  );
  canvas.drawPath(
    Path()
      ..moveTo(450, 900)
      ..lineTo(574, 900)
      ..lineTo(512, 1000)
      ..close(),
    _fill(_red),
  );

  // Cabelo aparecendo embaixo do gorro.
  canvas.drawPath(
    Path()
      ..moveTo(296, 540)
      ..cubicTo(300, 400, 410, 350, 512, 350)
      ..cubicTo(614, 350, 724, 400, 728, 540)
      ..cubicTo(660, 470, 590, 455, 512, 460)
      ..cubicTo(434, 455, 364, 470, 296, 540)
      ..close(),
    _fill(const Color(0xFF5A3825)),
  );

  // Rosto.
  canvas.drawCircle(const Offset(436, 590), 26, _fill(_ink));
  canvas.drawCircle(const Offset(588, 590), 26, _fill(_ink));
  canvas.drawCircle(const Offset(392, 666), 36, _fill(_blush));
  canvas.drawCircle(const Offset(632, 666), 36, _fill(_blush));
  canvas.drawOval(_oval(512, 640, 50, 40), _fill(_skinShade));
  canvas.drawPath(
    Path()
      ..moveTo(450, 700)
      ..quadraticBezierTo(512, 756, 574, 700),
    _stroke(const Color(0xFF7A3B2E), 22),
  );

  // Gorro de marinheiro.
  canvas.drawPath(
    Path()
      ..moveTo(330, 400)
      ..cubicTo(330, 210, 694, 210, 694, 400)
      ..close(),
    _fill(_bone),
  );
  canvas.drawRRect(
    RRect.fromLTRBR(290, 360, 734, 440, const Radius.circular(40)),
    _fill(_boneShade),
  );
}

/// Caveira pirata de bandana, sobre ossos cruzados.
void paintCaveira(Canvas canvas) {
  // Ossos cruzados atrás do crânio.
  final bone = _stroke(_bone, 72);
  for (final (start, end) in const [
    (Offset(250, 560), Offset(774, 890)),
    (Offset(774, 560), Offset(250, 890)),
  ]) {
    canvas.drawLine(start, end, bone);
    final direction = (end - start) / (end - start).distance;
    final normal = Offset(-direction.dy, direction.dx) * 40;
    for (final tip in [start - direction * 20, end + direction * 20]) {
      canvas.drawCircle(tip + normal, 46, _fill(_bone));
      canvas.drawCircle(tip - normal, 46, _fill(_bone));
    }
  }

  // Crânio e mandíbula.
  canvas.drawCircle(const Offset(512, 450), 232, _fill(_bone));
  canvas.drawRRect(
    RRect.fromLTRBR(390, 560, 634, 770, const Radius.circular(64)),
    _fill(_bone),
  );
  canvas.drawOval(_oval(428, 490, 128, 138), _fill(_ink));
  canvas.drawOval(_oval(596, 490, 128, 138), _fill(_ink));
  canvas.drawPath(
    Path()
      ..moveTo(512, 570)
      ..lineTo(476, 636)
      ..lineTo(548, 636)
      ..close(),
    _fill(_ink),
  );
  final teeth = _stroke(_ink, 18);
  for (final x in [452.0, 492.0, 532.0, 572.0]) {
    canvas.drawLine(Offset(x, 690), Offset(x, 760), teeth);
  }

  // Bandana com bolinhas e nó do lado.
  const bandana = Color(0xFF1F1F27);
  canvas.drawPath(
    Path()
      ..moveTo(720, 370)
      ..lineTo(880, 320)
      ..lineTo(850, 440)
      ..close(),
    _fill(bandana),
  );
  canvas.drawPath(
    Path()
      ..moveTo(720, 400)
      ..lineTo(890, 480)
      ..lineTo(800, 540)
      ..close(),
    _fill(bandana),
  );
  canvas.drawPath(
    Path()
      ..moveTo(282, 430)
      ..cubicTo(296, 190, 728, 190, 742, 430)
      ..cubicTo(640, 385, 384, 385, 282, 430)
      ..close(),
    _fill(bandana),
  );
  for (final dot in const [
    Offset(400, 330),
    Offset(512, 280),
    Offset(624, 330),
    Offset(512, 370),
  ]) {
    canvas.drawCircle(dot, 18, _fill(_bone));
  }
}

/// Papagaio vermelho no poleiro.
void paintPapagaio(Canvas canvas) {
  const red = Color(0xFFD8402F);
  const blue = Color(0xFF2F6FB0);
  const yellow = Color(0xFFF2C14E);

  // Cauda.
  canvas.drawPath(
    Path()
      ..moveTo(400, 820)
      ..lineTo(300, 1024)
      ..lineTo(470, 1024)
      ..close(),
    _fill(blue),
  );
  canvas.drawPath(
    Path()
      ..moveTo(440, 820)
      ..lineTo(420, 1024)
      ..lineTo(540, 1024)
      ..close(),
    _fill(red),
  );

  // Poleiro.
  canvas.drawRRect(
    RRect.fromLTRBR(150, 880, 874, 940, const Radius.circular(30)),
    _fill(_wood),
  );

  // Corpo, cabeça e asa.
  canvas.drawOval(_oval(500, 660, 360, 480), _fill(red));
  canvas.drawCircle(const Offset(540, 400), 175, _fill(red));
  // Asa: faixa amarela em cima, penas azuis embaixo.
  canvas.save();
  canvas.translate(430, 680);
  canvas.rotate(-0.3);
  final wing = _oval(0, 0, 230, 400);
  canvas.drawOval(wing, _fill(blue));
  canvas.clipPath(Path()..addOval(wing));
  canvas.drawRect(const Rect.fromLTRB(-150, -220, 150, -70), _fill(yellow));
  canvas.drawLine(
    const Offset(-40, 60),
    const Offset(-30, 220),
    _stroke(const Color(0xFF235690), 18),
  );
  canvas.drawLine(
    const Offset(30, 50),
    const Offset(40, 220),
    _stroke(const Color(0xFF235690), 18),
  );
  canvas.restore();

  // Pés no poleiro.
  canvas.drawOval(_oval(450, 880, 70, 50), _fill(const Color(0xFF3B3D44)));
  canvas.drawOval(_oval(560, 880, 70, 50), _fill(const Color(0xFF3B3D44)));

  // Olho e bico.
  canvas.drawOval(_oval(592, 380, 128, 108), _fill(_bone));
  canvas.drawCircle(const Offset(604, 380), 28, _fill(_ink));
  canvas.drawCircle(const Offset(614, 370), 9, _fill(_bone));
  canvas.drawPath(
    Path()
      ..moveTo(670, 350)
      ..cubicTo(780, 330, 820, 450, 760, 520)
      ..cubicTo(750, 470, 715, 455, 670, 460)
      ..close(),
    _fill(_boneShade),
  );
  canvas.drawPath(
    Path()
      ..moveTo(670, 460)
      ..quadraticBezierTo(722, 470, 712, 520)
      ..lineTo(664, 500)
      ..close(),
    _fill(_ink),
  );
}

/// Polvo coral sorridente.
void paintPolvo(Canvas canvas) {
  const coral = Color(0xFFE8735A);
  const coralLight = Color(0xFFF4A08A);
  final arm = _stroke(coral, 70);

  // Tentáculos: início, dois controles, fim e o enrolado da ponta.
  const tentacles = [
    [
      Offset(360, 600),
      Offset(330, 740),
      Offset(220, 760),
      Offset(210, 860),
      Offset(205, 940),
      Offset(280, 920),
    ],
    [
      Offset(440, 640),
      Offset(430, 770),
      Offset(350, 820),
      Offset(380, 910),
      Offset(400, 970),
      Offset(450, 940),
    ],
    [
      Offset(584, 640),
      Offset(594, 770),
      Offset(674, 820),
      Offset(644, 910),
      Offset(624, 970),
      Offset(574, 940),
    ],
    [
      Offset(664, 600),
      Offset(694, 740),
      Offset(804, 760),
      Offset(814, 860),
      Offset(819, 940),
      Offset(744, 920),
    ],
  ];
  for (final t in tentacles) {
    canvas.drawPath(
      Path()
        ..moveTo(t[0].dx, t[0].dy)
        ..cubicTo(t[1].dx, t[1].dy, t[2].dx, t[2].dy, t[3].dx, t[3].dy)
        ..quadraticBezierTo(t[4].dx, t[4].dy, t[5].dx, t[5].dy),
      arm,
    );
  }

  // Cabeça com pintas.
  canvas.drawOval(_oval(512, 440, 460, 500), _fill(coral));
  canvas.drawCircle(const Offset(410, 300), 30, _fill(coralLight));
  canvas.drawCircle(const Offset(600, 280), 24, _fill(coralLight));
  canvas.drawCircle(const Offset(512, 240), 18, _fill(coralLight));

  // Olhos e sorriso.
  for (final x in [430.0, 594.0]) {
    canvas.drawCircle(Offset(x, 490), 66, _fill(_bone));
    canvas.drawCircle(Offset(x + 10, 500), 34, _fill(_ink));
    canvas.drawCircle(Offset(x + 22, 486), 11, _fill(_bone));
  }
  canvas.drawPath(
    Path()
      ..moveTo(470, 600)
      ..quadraticBezierTo(512, 640, 554, 600),
    _stroke(_ink, 20),
  );
}

/// Baleia soltando um esguicho, meio dentro d'água.
void paintBaleia(Canvas canvas) {
  const body = Color(0xFF6FA3D8);
  const belly = Color(0xFFCFE3F3);

  // Esguicho.
  final spout = _stroke(_foam, 30);
  canvas.drawLine(const Offset(430, 520), const Offset(430, 330), spout);
  canvas.drawPath(
    Path()
      ..moveTo(430, 360)
      ..quadraticBezierTo(400, 300, 350, 310),
    spout,
  );
  canvas.drawPath(
    Path()
      ..moveTo(430, 360)
      ..quadraticBezierTo(460, 300, 510, 310),
    spout,
  );
  canvas.drawCircle(const Offset(340, 300), 30, _fill(_foam));
  canvas.drawCircle(const Offset(430, 262), 34, _fill(_foam));
  canvas.drawCircle(const Offset(520, 300), 30, _fill(_foam));

  // Cauda erguida.
  canvas.drawPath(
    Path()
      ..moveTo(700, 720)
      ..cubicTo(790, 690, 840, 600, 820, 470)
      ..cubicTo(870, 450, 920, 420, 950, 370)
      ..cubicTo(890, 370, 840, 385, 805, 420)
      ..cubicTo(790, 380, 760, 345, 715, 330)
      ..cubicTo(740, 380, 770, 430, 775, 480)
      ..cubicTo(780, 580, 730, 640, 660, 660)
      ..close(),
    _fill(body),
  );

  // Corpo com barriga clara.
  final bodyRect = _oval(470, 690, 640, 400);
  canvas.drawOval(bodyRect, _fill(body));
  canvas.save();
  canvas.clipPath(Path()..addOval(bodyRect));
  canvas.drawOval(_oval(440, 830, 560, 260), _fill(belly));
  canvas.restore();

  // Olho e sorriso.
  canvas.drawCircle(const Offset(300, 650), 26, _fill(_ink));
  canvas.drawCircle(const Offset(309, 641), 8, _fill(_bone));
  canvas.drawPath(
    Path()
      ..moveTo(220, 720)
      ..quadraticBezierTo(290, 760, 360, 730),
    _stroke(_ink, 18),
  );

  _waves(canvas, top: 850, color: _sea);
}

/// Navio a vela no pôr do sol.
void paintNavio(Canvas canvas) {
  canvas.drawCircle(
    const Offset(780, 300),
    120,
    _fill(const Color(0xFFF6D08C)),
  );

  // Mastro, velas e flâmula.
  canvas.drawRect(const Rect.fromLTRB(498, 200, 526, 700), _fill(_woodDark));
  canvas.drawPath(
    Path()
      ..moveTo(526, 200)
      ..lineTo(630, 228)
      ..lineTo(526, 256)
      ..close(),
    _fill(_red),
  );
  canvas.drawPath(
    Path()
      ..moveTo(392, 270)
      ..lineTo(632, 270)
      ..quadraticBezierTo(662, 350, 632, 430)
      ..lineTo(392, 430)
      ..quadraticBezierTo(422, 350, 392, 270)
      ..close(),
    _fill(_bone),
  );
  canvas.drawPath(
    Path()
      ..moveTo(330, 455)
      ..lineTo(694, 455)
      ..quadraticBezierTo(734, 550, 694, 645)
      ..lineTo(330, 645)
      ..quadraticBezierTo(370, 550, 330, 455)
      ..close(),
    _fill(_bone),
  );

  // Casco com faixa e escotilhas.
  final hull = Path()
    ..moveTo(180, 660)
    ..lineTo(850, 660)
    ..lineTo(770, 830)
    ..quadraticBezierTo(512, 860, 270, 830)
    ..close();
  canvas.drawPath(hull, _fill(_wood));
  canvas.save();
  canvas.clipPath(hull);
  canvas.drawRect(const Rect.fromLTRB(0, 690, 1024, 724), _fill(_brassDark));
  canvas.restore();
  for (final x in [360.0, 450.0, 540.0, 630.0]) {
    canvas.drawCircle(Offset(x, 775), 20, _fill(_woodDark));
  }

  _waves(canvas, top: 830, color: _sea);
}

/// Farol listrado iluminando a noite.
void paintFarol(Canvas canvas) {
  // Estrelas.
  for (final (center, radius) in const [
    (Offset(170, 190), 12.0),
    (Offset(300, 120), 8.0),
    (Offset(860, 170), 11.0),
    (Offset(880, 340), 7.0),
    (Offset(130, 420), 7.0),
  ]) {
    canvas.drawCircle(center, radius, _fill(const Color(0xCCEEEDE7)));
  }

  // Fachos de luz.
  final beam = _fill(const Color(0x55F3C77A));
  canvas.drawPath(
    Path()
      ..moveTo(512, 310)
      ..lineTo(40, 190)
      ..lineTo(40, 430)
      ..close(),
    beam,
  );
  canvas.drawPath(
    Path()
      ..moveTo(512, 310)
      ..lineTo(984, 190)
      ..lineTo(984, 430)
      ..close(),
    beam,
  );

  // Ilha.
  canvas.drawOval(_oval(512, 960, 820, 240), _fill(const Color(0xFF4A5570)));

  // Torre com listras vermelhas.
  final tower = Path()
    ..moveTo(420, 880)
    ..lineTo(452, 390)
    ..lineTo(572, 390)
    ..lineTo(604, 880)
    ..close();
  canvas.drawPath(tower, _fill(_bone));
  canvas.save();
  canvas.clipPath(tower);
  for (final top in [470.0, 630.0, 790.0]) {
    canvas.drawRect(Rect.fromLTRB(0, top, 1024, top + 80), _fill(_red));
  }
  canvas.restore();
  canvas.drawRRect(
    RRect.fromLTRBR(500, 800, 548, 880, const Radius.circular(24)),
    _fill(_ink),
  );

  // Lanterna, varanda e cúpula.
  canvas.drawRect(const Rect.fromLTRB(458, 262, 566, 370), _fill(_light));
  canvas.drawLine(
    const Offset(512, 262),
    const Offset(512, 370),
    _stroke(_ink, 14),
  );
  canvas.drawRRect(
    RRect.fromLTRBR(416, 360, 608, 404, const Radius.circular(12)),
    _fill(_ink),
  );
  canvas.drawPath(
    Path()
      ..moveTo(436, 268)
      ..lineTo(512, 186)
      ..lineTo(588, 268)
      ..close(),
    _fill(_red),
  );
  canvas.drawCircle(const Offset(512, 182), 18, _fill(_ink));

  _waves(canvas, top: 920, color: _sea);
}

/// Âncora de latão com bolhas.
void paintAncora(Canvas canvas) {
  for (final (center, radius) in const [
    (Offset(780, 300), 30.0),
    (Offset(830, 200), 18.0),
    (Offset(740, 180), 13.0),
  ]) {
    canvas.drawCircle(center, radius, _stroke(const Color(0x99BFDDF5), 12));
  }

  final metal = _fill(_brass);
  canvas.drawCircle(const Offset(512, 210), 62, _stroke(_brass, 42));
  canvas.drawRRect(
    RRect.fromLTRBR(484, 270, 540, 820, const Radius.circular(28)),
    metal,
  );
  canvas.drawRRect(
    RRect.fromLTRBR(360, 330, 664, 384, const Radius.circular(27)),
    metal,
  );

  // Braços em arco com as pontas (patas).
  const center = Offset(512, 590);
  const radius = 240.0;
  canvas.drawArc(
    Rect.fromCircle(center: center, radius: radius),
    math.pi * 0.12,
    math.pi * 0.76,
    false,
    _stroke(_brass, 56),
  );
  for (final side in [-1.0, 1.0]) {
    final angle = side < 0 ? math.pi * 0.88 : math.pi * 0.12;
    final end = center + Offset(math.cos(angle), math.sin(angle)) * radius;
    canvas.drawPath(
      Path()
        ..moveTo(end.dx + side * 80, end.dy - 130)
        ..lineTo(end.dx + side * 60, end.dy + 50)
        ..lineTo(end.dx - side * 100, end.dy + 20)
        ..close(),
      metal,
    );
  }
  canvas.drawCircle(const Offset(512, 830), 40, metal);
}

/// Rosa dos ventos com o norte em vermelho.
void paintRosaDosVentos(Canvas canvas) {
  const center = Offset(512, 512);
  canvas.drawCircle(center, 330, _stroke(_brass, 26));
  canvas.drawCircle(center, 280, _stroke(_brassDark, 10));

  void point(double angle, double length, double width, Color a, Color b) {
    final direction = Offset(math.sin(angle), -math.cos(angle));
    final side = Offset(direction.dy, -direction.dx);
    final tip = center + direction * length;
    final left = center + (direction - side) * width;
    final right = center + (direction + side) * width;
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(center.dx, center.dy)
        ..close(),
      _fill(a),
    );
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(center.dx, center.dy)
        ..lineTo(right.dx, right.dy)
        ..close(),
      _fill(b),
    );
  }

  for (var i = 0; i < 4; i++) {
    point(math.pi / 4 + i * math.pi / 2, 250, 46, _brass, _brassDark);
  }
  point(0, 380, 70, _red, _redDark);
  for (var i = 1; i < 4; i++) {
    point(i * math.pi / 2, 380, 70, _bone, _boneShade);
  }
  canvas.drawCircle(center, 46, _fill(_ink));
  canvas.drawCircle(center, 20, _fill(_brass));
}
