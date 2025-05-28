import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

enum PaintType { line }

class PaintContent {
  final PaintType type;
  final List<Offset> points;
  final Color color;
  final double strokeWidth;

  PaintContent({
    required this.type,
    required this.points,
    required this.color,
    required this.strokeWidth,
  });

  void startDraw(Offset point) {
    points.clear();
    points.add(point);
  }

  void drawing(Offset point) {
    points.add(point);
  }

  void paint(Canvas canvas) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (points.length < 2) return;

    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      canvas.drawLine(p1, p2, paint);
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'points': points.map((p) => {'dx': p.dx, 'dy': p.dy}).toList(),
      'color': color.value,
      'strokeWidth': strokeWidth,
    };
  }

  factory PaintContent.fromJson(Map<String, dynamic> json) {
    return PaintContent(
      type: PaintType.values.firstWhere((e) => e.name == json['type']),
      points: (json['points'] as List)
          .map((p) => Offset(p['dx'] * 1.0, p['dy'] * 1.0))
          .toList(),
      color: Color(json['color']),
      strokeWidth: json['strokeWidth'] * 1.0,
    );
  }
}

class DrawingPainter extends CustomPainter {
  final List<PaintContent> drawnContent;
  final PaintContent? currentShape;

  DrawingPainter({
    required this.drawnContent,
    required this.currentShape,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final content in drawnContent) {
      content.paint(canvas);
    }

    if (currentShape != null) {
      currentShape!.paint(canvas);
    }
  }

  @override
  bool shouldRepaint(DrawingPainter oldDelegate) {
    return oldDelegate.drawnContent != drawnContent ||
        oldDelegate.currentShape != currentShape;
  }
}

class DrawingScreen extends StatefulWidget {
  final String groupId;

  const DrawingScreen({super.key, required this.groupId});

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  final List<PaintContent> _drawnContent = [];
  PaintContent? _currentDrawingShape;
  late final DatabaseReference _dbRef;

  @override
  void initState() {
    super.initState();
    _dbRef = FirebaseDatabase.instance.ref("drawing/${widget.groupId}");

    _dbRef.onValue.listen((event) {
      final data = event.snapshot.value;
      if (data != null && data is Map<dynamic, dynamic>) {
        final newContent = <PaintContent>[];
        data.forEach((key, value) {
          final shape = PaintContent.fromJson(Map<String, dynamic>.from(value));
          newContent.add(shape);
        });
        setState(() {
          _drawnContent
            ..clear()
            ..addAll(newContent);
        });
      } else {
        setState(() {
          _drawnContent.clear();
        });
      }
    });
  }

  void _updateDrawnContent() {
    final contentMap = {
      for (int i = 0; i < _drawnContent.length; i++)
        'shape_$i': _drawnContent[i].toJson(),
    };
    _dbRef.set(contentMap);
  }

  void _clearDrawing() {
    setState(() {
      _drawnContent.clear();
      _currentDrawingShape = null;
    });
    _dbRef.remove();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Collaborative Drawing'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Clear Drawing',
            onPressed: _clearDrawing,
          )
        ],
      ),
      body: GestureDetector(
        onPanStart: (details) {
          final startPoint = details.localPosition;
          final newShape = PaintContent(
            type: PaintType.line,
            points: [startPoint],
            color: const Color.fromARGB(255, 255, 255, 255),
            strokeWidth: 3.0,
          );
          newShape.startDraw(startPoint);
          setState(() {
            _currentDrawingShape = newShape;
          });
        },
        onPanUpdate: (details) {
          final nowPoint = details.localPosition;
          setState(() {
            _currentDrawingShape?.drawing(nowPoint);
          });
        },
        onPanEnd: (details) {
          setState(() {
            if (_currentDrawingShape != null) {
              _drawnContent.add(_currentDrawingShape!);
              _updateDrawnContent();
              _currentDrawingShape = null;
            }
          });
        },
        child: CustomPaint(
          painter: DrawingPainter(
            drawnContent: _drawnContent,
            currentShape: _currentDrawingShape,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}
