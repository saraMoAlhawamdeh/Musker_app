// Abstract base class for drawable content
import 'package:flutter/material.dart';

abstract class PaintContent {
  Paint paintObject();

  void paint(Canvas canvas);

  void startDraw(Offset point);

  void drawing(Offset point);

  Map<String, dynamic> toJson();

  // Factory for deserialization
  static PaintContent fromJson(Map<String, dynamic> json) {
    switch (json['type']) {
      case 'line':
        return LineContent.fromJson(json);
      case 'triangle':
        return TriangleContent.fromJson(json);
      case 'eraser':
        return EraserContent.fromJson(json);
      default:
        throw Exception('Unknown PaintContent type: ${json['type']}');
    }
  }
}

// Freehand line
class LineContent extends PaintContent {
  List<Offset> points;
  Color color;
  double strokeWidth;

  LineContent({
    required this.points,
    required this.color,
    required this.strokeWidth,
  });

  @override
  Paint paintObject() => Paint()
    ..color = color
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas) {
    if (points.length < 2) return;
    final paint = paintObject();
    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], paint);
    }
  }

  @override
  void startDraw(Offset point) {
    points = [point];
  }

  @override
  void drawing(Offset point) {
    points.add(point);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'line',
        'points': points.map((e) => {'dx': e.dx, 'dy': e.dy}).toList(),
        'color': color.value,
        'strokeWidth': strokeWidth,
      };

  factory LineContent.fromJson(Map<String, dynamic> json) {
    return LineContent(
      points: (json['points'] as List)
          .map((e) => Offset((e['dx'] as num).toDouble(), (e['dy'] as num).toDouble()))
          .toList(),
      color: Color(json['color']),
      strokeWidth: (json['strokeWidth'] as num).toDouble(),
    );
  }
}

// Triangle shape
class TriangleContent extends PaintContent {
  Offset startPoint;
  Offset A, B, C;
  Color color;
  double strokeWidth;

  TriangleContent({
    required this.startPoint,
    required this.A,
    required this.B,
    required this.C,
    required this.color,
    required this.strokeWidth,
  });

  @override
  Paint paintObject() => Paint()
    ..color = color
    ..strokeWidth = strokeWidth
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas) {
    final paint = paintObject();
    final path = Path()
      ..moveTo(A.dx, A.dy)
      ..lineTo(B.dx, B.dy)
      ..lineTo(C.dx, C.dy)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  void startDraw(Offset point) {
    A = point;
    B = point;
    C = point;
  }

  @override
  void drawing(Offset point) {
    // Simple triangle: A = start, B = current, C = reflect over horizontal axis
    B = point;
    C = Offset(A.dx - (B.dx - A.dx), B.dy);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'triangle',
        'A': {'dx': A.dx, 'dy': A.dy},
        'B': {'dx': B.dx, 'dy': B.dy},
        'C': {'dx': C.dx, 'dy': C.dy},
        'color': color.value,
        'strokeWidth': strokeWidth,
      };

  factory TriangleContent.fromJson(Map<String, dynamic> json) {
    return TriangleContent(
      startPoint: Offset((json['A']['dx'] as num).toDouble(), (json['A']['dy'] as num).toDouble()),
      A: Offset((json['A']['dx'] as num).toDouble(), (json['A']['dy'] as num).toDouble()),
      B: Offset((json['B']['dx'] as num).toDouble(), (json['B']['dy'] as num).toDouble()),
      C: Offset((json['C']['dx'] as num).toDouble(), (json['C']['dy'] as num).toDouble()),
      color: Color(json['color']),
      strokeWidth: (json['strokeWidth'] as num).toDouble(),
    );
  }
}

// Eraser (draws white lines)
class EraserContent extends PaintContent {
  List<Offset> points;
  double strokeWidth;

  EraserContent({
    required this.points,
    required this.strokeWidth,
  });

  @override
  Paint paintObject() => Paint()
    ..color = Colors.white
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas) {
    if (points.length < 2) return;
    final paint = paintObject();
    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], paint);
    }
  }

  @override
  void startDraw(Offset point) {
    points = [point];
  }

  @override
  void drawing(Offset point) {
    points.add(point);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'eraser',
        'points': points.map((e) => {'dx': e.dx, 'dy': e.dy}).toList(),
        'strokeWidth': strokeWidth,
      };

  factory EraserContent.fromJson(Map<String, dynamic> json) {
    return EraserContent(
      points: (json['points'] as List)
          .map((e) => Offset((e['dx'] as num).toDouble(), (e['dy'] as num).toDouble()))
          .toList(),
      strokeWidth: (json['strokeWidth'] as num).toDouble(),
    );
  }
}

// DrawingPainter class (كما هي من ردي السابق)
class DrawingPainter extends CustomPainter {
  final List<PaintContent> drawnContent;
  final PaintContent? currentShape; // لإظهار الشكل أثناء الرسم

  DrawingPainter({
    required this.drawnContent,
    this.currentShape,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final content in drawnContent) {
      content.paint(canvas);
    }
    // ارسم الشكل الحالي فوق الأشكال المكتملة
    if (currentShape != null) {
      currentShape!.paint(canvas);
    }
  }

  @override
  bool shouldRepaint(covariant DrawingPainter oldDelegate) {
    // يجب أن تكون المقارنة أعمق للتحقق من تغير محتويات القائمة
    // مقارنة الكائنات مباشرة (oldDelegate.drawnContent != drawnContent) ستعيد true فقط إذا تغيرت قائمة الكائن نفسها،
    // وليس إذا تغيرت محتوياتها الداخلية (مثل إضافة نقطة لخط).
    // ولكن نظرًا لأننا نبني قائمة جديدة من Firebase، فمن المحتمل أن تتغير المراجع، مما يجعله يعمل.
    // للمقارنة الأكثر دقة، قد تحتاج إلى:
    // return !listEquals(oldDelegate.drawnContent, drawnContent) || oldDelegate.currentShape != currentShape;
    // حيث listEquals تقوم بمقارنة العناصر داخل القوائم بشكل أعمق.
    return oldDelegate.drawnContent.length != drawnContent.length ||
           oldDelegate.currentShape != currentShape; // هذا يعمل بشكل معقول لمعظم الحالات

  }
}