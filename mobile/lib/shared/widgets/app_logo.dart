import 'package:flutter/material.dart';

import '../../core/config/app_theme.dart';
import '../../core/constants/app_constants.dart';

/// Logo de STOODENT : une bulle (la question posée) qui porte un plus (la
/// réponse qui débloque), sur une pastille noire, suivie du nom de la marque.
/// Même dessin que le logo du site.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 56, this.showName = true});

  /// Côté de la pastille, en pixels logiques.
  final double size;

  /// Affiche le nom de la marque sous la pastille.
  final bool showName;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Padding(
            padding: EdgeInsets.all(size * 0.2),
            child: const CustomPaint(painter: _MarkPainter(AppColors.surface)),
          ),
        ),
        if (showName) ...[
          const SizedBox(height: 10),
          Text(
            AppConstants.appName,
            style: AppTheme.display(size: size * 0.42, weight: FontWeight.w700),
          ),
        ],
      ],
    );
  }
}

/// Dessine la marque dans un repère de 24 unités, comme le SVG du site.
class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double k = size.shortestSide / 24;
    canvas.translate(
      (size.width - 24 * k) / 2,
      (size.height - 24 * k) / 2,
    );
    canvas.scale(k);
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Path bubble = Path()
      ..moveTo(4, 5.5)
      ..arcToPoint(const Offset(6.5, 3), radius: const Radius.circular(2.5))
      ..lineTo(17.5, 3)
      ..arcToPoint(const Offset(20, 5.5), radius: const Radius.circular(2.5))
      ..lineTo(20, 13.5)
      ..arcToPoint(const Offset(17.5, 16), radius: const Radius.circular(2.5))
      ..lineTo(10, 16)
      ..lineTo(5.5, 20)
      ..lineTo(5.5, 16)
      ..arcToPoint(const Offset(4, 14.5), radius: const Radius.circular(1.5))
      ..close();
    canvas.drawPath(bubble, stroke);
    canvas.drawLine(const Offset(12, 6.5), const Offset(12, 12.5), stroke);
    canvas.drawLine(const Offset(9, 9.5), const Offset(15, 9.5), stroke);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.color != color;
}
