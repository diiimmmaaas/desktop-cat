import 'package:flutter/widgets.dart';

const bubbleMargin = 8.0;

Offset placeBubble({required Rect anchor, required Size bubble, required Size area}) {
  final maxLeft = area.width - bubbleMargin - bubble.width;
  final left = (anchor.center.dx - bubble.width / 2).clamp(
    bubbleMargin,
    maxLeft < bubbleMargin ? bubbleMargin : maxLeft,
  );
  final top = anchor.top - bubbleMargin - bubble.height;
  return Offset(left, top < bubbleMargin ? bubbleMargin : top);
}

class SpeechBubble extends StatelessWidget {
  const SpeechBubble({super.key, required this.text});

  final String text;

  static const _ink = Color(0xFF2B2320);
  static const _paper = Color(0xFFFFFFFF);
  static const _tail = 8.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _paper,
              border: Border.all(color: _ink, width: 2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w600, height: 1.2),
              ),
            ),
          ),
        ),
        const CustomPaint(
          size: Size(_tail * 2, _tail),
          painter: _TailPainter(fill: _paper, stroke: _ink),
        ),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  const _TailPainter({required this.fill, required this.stroke});

  final Color fill;
  final Color stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, -2)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, -2);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawLine(
      Offset(1, -1),
      Offset(size.width - 1, -1),
      Paint()
        ..color = fill
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_TailPainter old) => false;
}
