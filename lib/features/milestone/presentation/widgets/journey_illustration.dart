import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/milestone_journey_data.dart';

/// Ilustrasi kemampuan anak, digambar dengan `CustomPaint` — tanpa aset gambar.
///
/// Satu pose per kemampuan utama: bayi tengkurap, duduk, merangkak, berdiri,
/// berjalan, menendang bola, naik tangga, sepeda roda tiga, berdiri satu kaki,
/// menggambar, melompat, dan melompat satu kaki.
class JourneyIllustration extends StatefulWidget {
  final JourneyPose pose;

  /// Tinggi kotak ilustrasi. Lebar mengikuti rasio 140:92.
  final double height;

  /// `true` untuk usia yang belum dilalui (tampil pudar).
  final bool dimmed;

  /// Jumlah siklus gerakan. Nilai 0 berarti gambar diam.
  final int playCount;

  const JourneyIllustration({
    super.key,
    required this.pose,
    this.height = 120,
    this.dimmed = false,
    this.playCount = 0,
  });

  @override
  State<JourneyIllustration> createState() => _JourneyIllustrationState();

  static String poseLabel(JourneyPose pose) {
    switch (pose) {
      case JourneyPose.newborn:
        return 'bayi baru lahir';
      case JourneyPose.prone:
        return 'bayi tengkurap mengangkat kepala';
      case JourneyPose.sit:
        return 'bayi duduk';
      case JourneyPose.crawl:
        return 'bayi merangkak';
      case JourneyPose.stand:
        return 'anak berdiri';
      case JourneyPose.walk:
        return 'anak berjalan';
      case JourneyPose.kick:
        return 'anak menendang bola';
      case JourneyPose.stairs:
        return 'anak naik tangga';
      case JourneyPose.trike:
        return 'anak mengayuh sepeda roda tiga';
      case JourneyPose.onefoot:
        return 'anak berdiri satu kaki';
      case JourneyPose.draw:
        return 'anak menggambar lingkaran';
      case JourneyPose.jump:
        return 'anak melompat';
      case JourneyPose.hop:
        return 'anak melompat satu kaki';
    }
  }
}

class _JourneyIllustrationState extends State<JourneyIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    if (widget.playCount > 0) {
      _controller.repeat(count: widget.playCount);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant JourneyIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playCount != oldWidget.playCount) {
      _controller.stop();
      _controller.value = 0;
      if (widget.playCount > 0 &&
          !MediaQuery.of(context).disableAnimations) {
        _controller.repeat(count: widget.playCount);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Gerak kecil: naik-turun dan sedikit oleng, selesai setelah 3 siklus.
        final phase = math.sin(_controller.value * math.pi * 2);
        return Transform.translate(
          offset: Offset(0, -phase * 3),
          child: Transform.rotate(
            angle: phase * 0.018,
            child: child,
          ),
        );
      },
      child: CustomPaint(
        size: Size(widget.height * 140 / 92, widget.height),
        painter: _JourneyIllustrationPainter(pose: widget.pose),
      ),
    );

    return Semantics(
      label: 'Ilustrasi anak: ${JourneyIllustration.poseLabel(widget.pose)}',
      child: widget.dimmed ? Opacity(opacity: 0.45, child: art) : art,
    );
  }

}

const Color _skin = Color(0xFFF2D2BD);
const Color _body = AppTheme.coral;
const Color _ink = AppTheme.ink;
const Color _ground = Color(0x2E22231F); // ink 18%

class _JourneyIllustrationPainter extends CustomPainter {
  final JourneyPose pose;

  _JourneyIllustrationPainter({required this.pose});

  static const double _w = 140;
  static const double _h = 92;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / _w, size.height / _h);
    canvas.save();
    canvas.translate(
      (size.width - _w * scale) / 2,
      (size.height - _h * scale) / 2,
    );
    canvas.scale(scale);

    _Painter(canvas).paintPose(pose);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_JourneyIllustrationPainter oldDelegate) =>
      oldDelegate.pose != pose;
}

/// Kumpulan perintah gambar untuk kanvas 140 × 92.
class _Painter {
  final Canvas c;

  _Painter(this.c);

  Paint _stroke([double width = 5, Color color = _ink]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  Paint _fill(Color color) => Paint()..color = color;

  void line(double x1, double y1, double x2, double y2) =>
      c.drawLine(Offset(x1, y1), Offset(x2, y2), _stroke());

  /// Garis patah-patah: [points] = [x1, y1, x2, y2, ...].
  void poly(List<double> points, {double width = 5, Color color = _ink}) {
    final path = Path()..moveTo(points[0], points[1]);
    for (var i = 2; i + 1 < points.length; i += 2) {
      path.lineTo(points[i], points[i + 1]);
    }
    c.drawPath(path, _stroke(width, color));
  }

  void circle(double x, double y, double r, Color color, {double? border}) {
    c.drawCircle(Offset(x, y), r, _fill(color));
    if (border != null) {
      c.drawCircle(Offset(x, y), r, _stroke(border));
    }
  }

  void rect(
    double x,
    double y,
    double w,
    double h,
    Color color, {
    double radius = 0,
    double rotation = 0,
    double? border,
  }) {
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, w, h),
      Radius.circular(radius == 0 ? 0 : radius),
    );
    final paint = _fill(color);
    if (rotation == 0) {
      c.drawRRect(box, paint);
      if (border != null) c.drawRRect(box, _stroke(border));
      return;
    }
    final pivot = Offset(x + w / 2, y + h / 2);
    c.save();
    c.translate(pivot.dx, pivot.dy);
    c.rotate(rotation * math.pi / 180);
    c.translate(-pivot.dx, -pivot.dy);
    c.drawRRect(box, paint);
    if (border != null) c.drawRRect(box, _stroke(border));
    c.restore();
  }

  void floor() => poly([8, 82, 132, 82], width: 3, color: _ground);

  void paintPose(JourneyPose pose) {
    switch (pose) {
      case JourneyPose.newborn:
        floor();
        c.drawOval(
          Rect.fromCenter(center: const Offset(70, 72), width: 68, height: 18),
          _fill(AppTheme.cyan),
        );
        rect(48, 58, 36, 14, _body, radius: 7);
        circle(94, 62, 10, _skin, border: 3);
        poly([54, 62, 48, 64, 44, 70]);
        poly([64, 63, 58, 66, 56, 71]);
        break;

      case JourneyPose.prone:
        floor();
        rect(36, 58, 52, 16, _body, radius: 8, rotation: -5);
        circle(99, 47, 12, _skin, border: 3);
        line(90, 54, 96, 58);
        poly([82, 64, 88, 80]);
        poly([70, 64, 76, 80]);
        poly([40, 66, 26, 76]);
        poly([50, 70, 38, 80]);
        break;

      case JourneyPose.sit:
        floor();
        rect(60, 32, 20, 30, _body, radius: 10);
        circle(70, 23, 13, _skin, border: 3);
        poly([74, 60, 82, 65, 90, 69, 100, 74]);
        poly([66, 62, 74, 68, 84, 73, 94, 78]);
        poly([62, 42, 56, 51, 52, 60, 54, 78]);
        poly([78, 42, 84, 51, 90, 60, 92, 70]);
        break;

      case JourneyPose.crawl:
        floor();
        rect(40, 44, 48, 18, _body, radius: 9, rotation: -6);
        circle(98, 40, 13, _skin, border: 3);
        poly([84, 58, 86, 80]);
        poly([48, 60, 40, 72, 58, 80]);
        break;

      case JourneyPose.stand:
        floor();
        rect(61, 32, 18, 30, _body, radius: 9);
        circle(70, 22, 13, _skin, border: 3);
        line(66, 62, 66, 80);
        line(74, 62, 74, 80);
        poly([62, 38, 52, 54]);
        poly([78, 38, 88, 54]);
        break;

      case JourneyPose.walk:
        floor();
        rect(61, 30, 18, 30, _body, radius: 9, rotation: 6);
        circle(72, 20, 13, _skin, border: 3);
        poly([66, 60, 56, 80]);
        poly([74, 60, 84, 80]);
        poly([63, 38, 54, 52]);
        poly([79, 38, 90, 48]);
        break;

      case JourneyPose.kick:
        floor();
        rect(56, 30, 18, 30, _body, radius: 9, rotation: -4);
        circle(64, 20, 13, _skin, border: 3);
        poly([62, 60, 58, 80]);
        poly([70, 60, 80, 66, 88, 70]);
        circle(100, 74, 7, AppTheme.cyan, border: 3);
        poly([58, 38, 46, 50]);
        poly([74, 38, 84, 46]);
        break;

      case JourneyPose.stairs:
        poly(
          [10, 82, 40, 82, 40, 70, 68, 70, 68, 58, 96, 58, 96, 46, 128, 46],
          width: 4,
          color: _ground,
        );
        rect(58, 22, 18, 26, _body, radius: 9);
        circle(67, 14, 9, _skin, border: 3);
        poly([62, 48, 56, 58, 52, 70]);
        poly([72, 48, 84, 54, 86, 58]);
        poly([60, 28, 48, 40]);
        poly([76, 28, 90, 34]);
        break;

      case JourneyPose.trike:
        floor();
        circle(34, 74, 8, Colors.transparent, border: 4);
        circle(48, 78, 8, Colors.transparent, border: 4);
        circle(106, 68, 14, Colors.transparent, border: 4);
        poly([40, 74, 62, 60, 106, 68], width: 4);
        poly([96, 44, 108, 44], width: 4);
        poly([104, 46, 106, 68], width: 4);
        rect(54, 54, 20, 5, _ink, radius: 2);
        rect(54, 26, 18, 26, _body, radius: 9);
        circle(63, 18, 10, _skin, border: 3);
        poly([58, 50, 74, 60, 84, 66]);
        poly([66, 50, 80, 60]);
        poly([76, 32, 96, 44]);
        break;

      case JourneyPose.onefoot:
        floor();
        rect(61, 28, 18, 30, _body, radius: 9);
        circle(70, 18, 13, _skin, border: 3);
        line(68, 58, 68, 80);
        poly([74, 58, 86, 64, 84, 74]);
        poly([62, 34, 46, 40]);
        poly([78, 34, 94, 40]);
        break;

      case JourneyPose.draw:
        floor();
        rect(64, 40, 54, 40, Colors.white, radius: 4, border: 3);
        c.drawCircle(Offset(91, 60), 11, _stroke(3, AppTheme.coral));
        rect(30, 34, 18, 30, _body, radius: 9);
        circle(39, 23, 13, _skin, border: 3);
        poly([45, 42, 66, 52]);
        poly([66, 52, 74, 44]);
        line(35, 64, 35, 80);
        line(43, 64, 43, 80);
        break;

      case JourneyPose.jump:
        rect(44, 78, 52, 5, AppTheme.cyan, radius: 2, border: 2);
        rect(61, 18, 18, 28, _body, radius: 9);
        circle(70, 11, 9, _skin, border: 3);
        poly([65, 46, 58, 54, 64, 62]);
        poly([75, 46, 82, 54, 76, 62]);
        poly([62, 24, 48, 14]);
        poly([78, 24, 92, 14]);
        poly([100, 70, 108, 60, 104, 50]);
        break;

      case JourneyPose.hop:
        floor();
        rect(61, 20, 18, 30, _body, radius: 9, rotation: -6);
        circle(68, 11, 9, _skin, border: 3);
        line(70, 50, 72, 68);
        poly([76, 48, 88, 52, 86, 62]);
        poly([62, 26, 50, 36]);
        poly([78, 26, 92, 20]);
        poly([60, 74, 84, 74]);
        break;
    }
  }
}
