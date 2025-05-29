
import 'package:collection/collection.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_3/GroupTimerProvider.dart';
import 'package:provider/provider.dart';

enum DrawingTool {
  freehand,
  eraser, // أضف هذا إذا كنت تستخدم فئة EraserContent
}

class DrawingGuessingGame extends StatefulWidget {
  final String groupId; // groupCode من SessionPage

  const DrawingGuessingGame({super.key, required this.groupId});

  @override
  State<DrawingGuessingGame> createState() => _DrawingGuessingGameState();
}

class _DrawingGuessingGameState extends State<DrawingGuessingGame> {
  final String _currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final String _currentUserName =
      FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous User';
  final String username =
      FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous User';

  Future<void> _chooseRandomWord(String drawerUid) async {
    final newWord = (_words..shuffle()).first; // اختيار كلمة عشوائية جديدة
    await _gameRef.update({
      'currentWord': newWord,
      'drawnContent': {}, // مسح كل محتوى الرسم السابق
      'guesses': {}, // مسح كل التخمينات السابقة
      'currentDrawerUid': drawerUid, // تعيين الرسام الجديد
      'timestamp': ServerValue.timestamp,
    });
  }

  late DatabaseReference _gameRef; // مرجع لقاعدة بيانات Realtime Database للعبة

  String _currentWord = '';
  String _currentDrawerUid = '';
  List<PaintContent> _drawnContent = [];
  List<Map<String, dynamic>> _guesses = [];

  String _gameMessage = 'Waiting for game to start...';
  final TextEditingController _guessController = TextEditingController();
  DrawingTool _selectedTool = DrawingTool.freehand; // الأداة الافتراضية للرسام
  PaintContent? _activeDrawingShape; // الشكل الذي يتم رسمه حالياً (مؤقت)

  Color _currentColor = Colors.black;
  double _currentStrokeWidth = 5.0;

  final List<String> _words = [
    'apple',
    'tree',
    'car',
    'house',
    'sun',
    'moon',
    'cat',
    'dog',
    'book',
    'chair',
    'flower',
    'mountain',
    'river',
    'star',
    'cloud',
    'bicycle',
    'bird',
    'fish',
    'computer',
    'phone',
    'pizza',
    'robot',
    'guitar',
    'ocean',
    'rainbow',
    'castle',
    'dragon',
    'rocket',
    'camera',
    'coffee',
  ];

  @override
  void initState() {
    super.initState();
    _gameRef = FirebaseDatabase.instance.ref("drawing_games/${widget.groupId}");
    _initializeGameListener();
  }

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  // (داخل كلاس _DrawingGuessingGameState في ملف game.dart)

void _initializeGameListener() {
  _gameRef.onValue.listen(
    (event) {
      final data = event.snapshot.value;
      if (data != null && data is Map<dynamic, dynamic>) {
        setState(() {
          _currentWord = data['currentWord'] ?? '';
          _currentDrawerUid = data['currentDrawerUid'] ?? '';
          
          final rawGuesses = data['guesses'] as Map<dynamic, dynamic>?;
          _guesses = [];
          if (rawGuesses != null) {
            // فرز التخمينات بناءً على الـ timestamp المخزن مع كل تخمين
            final sortedGuessEntries = rawGuesses.entries.toList()
              ..sort((e1, e2) {
                final ts1 = (e1.value as Map<dynamic, dynamic>)['timestamp'] as int?;
                final ts2 = (e2.value as Map<dynamic, dynamic>)['timestamp'] as int?;
                if (ts1 != null && ts2 != null) {
                  return ts1.compareTo(ts2);
                }
                return 0; // لا تغيير في الترتيب إذا كان timestamp مفقودًا
              });
            _guesses = sortedGuessEntries
                .map((e) => Map<String, dynamic>.from(e.value as Map))
                .toList();
          }

          final rawDrawnContent = data['drawnContent'] as Map<dynamic, dynamic>?;
          _drawnContent = [];
          if (rawDrawnContent != null) {
            // استخراج المفاتيح (push keys) وفرزها
            List<MapEntry<dynamic, dynamic>> sortedEntries = rawDrawnContent.entries.toList()
              ..sort((e1, e2) => (e1.key as String).compareTo(e2.key as String));
            
            for (var entry in sortedEntries) {
              try {
                final shape = PaintContent.fromJson(
                  Map<String, dynamic>.from(entry.value as Map), // استخدام entry.value
                );
                _drawnContent.add(shape);
              } catch (e) {
                print('Error parsing drawn content for key ${entry.key}: $e'); // استخدام entry.key
              }
            }
          }

          _updateGameMessage();
        });
      } else {
        _createGameSession();
      }
    },
    onError: (error) {
      print("Error listening to game data: $error");
      _showErrorDialog(
        'Realtime Database Error',
        'Failed to load game data: $error',
      );
    },
  );
}
  void _updateGameMessage() {
    if (_currentDrawerUid == _currentUserId) {
      _gameMessage = 'You are drawing: $_currentWord';
    } else if (_currentWord.isNotEmpty) {
      final participants =
          Provider.of<GroupTimerProvider>(context, listen: false).participants;
      final drawer = participants.firstWhereOrNull((p) => p.userId == _currentDrawerUid);
      final drawerName = username;
      _gameMessage = '$drawerName is drawing. Guess the word!';
    } else {
      _gameMessage = 'Waiting for the drawer to start...';
    }
  }

  Future<void> _createGameSession() async {
    final snapshot = await _gameRef.get();
    if (!snapshot.exists) {
      // تعيين أول مشارك في المجموعة كرسام مبدئي
      final initialDrawerUid =
          Provider.of<GroupTimerProvider>(
            context,
            listen: false,
          ).participants.firstOrNull?.userId ?? // Change 'uid' to the correct property name
          _currentUserId; // fallback if no participants yet

      await _gameRef.set({
        'currentWord': '',
        'drawnContent': {},
        'guesses': {},
        'currentDrawerUid': initialDrawerUid,
        'timestamp': ServerValue.timestamp,
      });
      _chooseRandomWord(initialDrawerUid); // ابدأ جولة جديدة للرسام الأولي
    }
  }

  // تحديث الرسم في Realtime Database
  Future<void> _updateDrawnContent() async {
    if (_currentDrawerUid != _currentUserId) return; // فقط الرسام يمكنه الرسم

    // تحويل List<PaintContent> إلى Map<String, dynamic> لتناسب Realtime Database
    // استخدام مفاتيح push() لضمان الترتيب الفريد
    final Map<String, dynamic> contentMap = {};
    for (var content in _drawnContent) {
      // استخدام push() لإضافة كل شكل كعقدة فرعية جديدة
      // هذا يضمن أن يتم الحفاظ على ترتيب الأشكال
      contentMap[FirebaseDatabase.instance.ref().push().key!] =
          content.toJson();
    }
    await _gameRef.update({'drawnContent': contentMap});
  }

  // إرسال التخمين إلى Realtime Database
  Future<void> _sendGuess(String guess) async {
    if (guess.trim().isEmpty) return;
    if (_currentDrawerUid == _currentUserId) {
      _showErrorDialog(
        'You are the drawer!',
        'You cannot guess your own drawing.',
      );
      return;
    }

    // إضافة تخمين جديد بمفتاح فريد (تاريخي)
    await _gameRef.child('guesses').push().set({
      'userId': _currentUserId,
      'userName': _currentUserName,
      'guess': guess,
      'timestamp': ServerValue.timestamp,
    });

    _guessController.clear(); // مسح حقل التخمين

    if (guess.toLowerCase() == _currentWord.toLowerCase()) {
      // اللاعب خمن بشكل صحيح!
      _showAlertDialog(
        'Correct Guess!',
        '$_currentUserName guessed the word: $_currentWord!',
        () async {
          // نقل الدور لرسام جديد (مثال: الذي خمن يصبح الرسام)
          await _chooseRandomWord(_currentUserId);
        },
      );
    }
  }

  // عرض مربع حوار التنبيه (عند التخمين الصحيح)
  void _showAlertDialog(String title, String content, VoidCallback onNext) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                onNext();
              },
              child: const Text('Next Round'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop(); // للعودة إلى SessionPage
              },
              child: const Text('Go Back'),
            ),
          ],
        );
      },
    );
  }

  // عرض مربع حوار الخطأ
  void _showErrorDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  // بناء منتقي الألوان
  Widget _buildColorPicker(Color color) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _currentColor = color;
        });
      },
      child: Container(
        width: 30,
        height: 30,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color:
                _currentColor == color ? Colors.blueAccent : Colors.transparent,
            width: 3,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        //title: const Text('Drawing & Guessing Game'),
        backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      ),
      body: Container(
        color: Colors.white,
        height: double.infinity,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                _gameMessage,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            if (_currentDrawerUid == _currentUserId)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                child: Column(
                  children: [
                    Wrap(
                      // استخدام Wrap لأزرار الأدوات
                      spacing: 8.0,
                      children: [
                        ChoiceChip(
                          label: const Text('Freehand'),
                          selected: _selectedTool == DrawingTool.freehand,
                          onSelected: (selected) {
                            setState(() {
                              _selectedTool = DrawingTool.freehand;
                            });
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Eraser'),
                          selected: _selectedTool == DrawingTool.eraser,
                          onSelected: (selected) {
                            setState(() {
                              _selectedTool = DrawingTool.eraser;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildColorPicker(Colors.black),
                        _buildColorPicker(Colors.blue),
                        _buildColorPicker(Colors.red),
                        _buildColorPicker(Colors.green),
                        _buildColorPicker(Colors.yellow),
                      ],
                    ),
                    Slider(
                      value: _currentStrokeWidth,
                      min: 1.0,
                      max: 20.0,
                      divisions: 19,
                      label: _currentStrokeWidth.round().toString(),
                      onChanged: (double value) {
                        setState(() {
                          _currentStrokeWidth = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
            Expanded(
              child: GestureDetector(
                onPanStart:
                    _currentDrawerUid == _currentUserId
                        ? (details) {
                          final startPoint = details.localPosition;
                          PaintContent newShape;
                          switch (_selectedTool) {
                            case DrawingTool.freehand:
                              newShape = LineContent(
                                points: [],
                                color: _currentColor,
                                strokeWidth: _currentStrokeWidth,
                              );
                              break;
                            case DrawingTool.eraser:
                              newShape = EraserContent(
                                points: [],
                                strokeWidth: _currentStrokeWidth,
                              );
                              break;
                          }
                          newShape.startDraw(startPoint);
                          setState(() {
                            _activeDrawingShape = newShape;
                            _drawnContent.add(
                              newShape,
                            ); // أضف الشكل الجديد إلى القائمة
                          });
                          // لا نرسل التحديث إلى DB هنا، فقط عند انتهاء السحب
                        }
                        : null,
                onPanUpdate:
                    _currentDrawerUid == _currentUserId
                        ? (details) {
                          if (_activeDrawingShape == null) return;
                          final nowPoint = details.localPosition;
                          setState(() {
                            _activeDrawingShape!.drawing(nowPoint);
                          });
                          // لا نرسل التحديث إلى DB هنا، فقط عند انتهاء السحب
                        }
                        : null,
                onPanEnd:
                    _currentDrawerUid == _currentUserId
                        ? (details) {
                          setState(() {
                            if (_activeDrawingShape != null) {
                              _updateDrawnContent(); // تحديث Firebase عند انتهاء الرسم
                              _activeDrawingShape = null; // مسح الشكل المؤقت
                            }
                          });
                        }
                        : null,
                child: CustomPaint(
                  painter: DrawingPainter(
                    drawnContent: _drawnContent,
                    currentShape:
                        _activeDrawingShape, // تمرير الشكل النشط للرسام
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _guessController,
                      decoration: InputDecoration(
                        labelText: 'Your Guess',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.send),
                          onPressed: () => _sendGuess(_guessController.text),
                        ),
                      ),
                      onSubmitted: (value) => _sendGuess(value),
                    ),
                  ),
                  if (_currentDrawerUid ==
                      _currentUserId) // الأزرار تظهر فقط للرسام
                    Row(
                      children: [
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            await _gameRef
                                .child('drawnContent')
                                .remove(); // مسح محتوى الرسم فقط
                          },
                          child: const Text('Clear'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => _chooseRandomWord(_currentUserId),
                          child: const Text('New Word'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5), // خلفية ناعمة تشبه ورقة
                  border: Border.all(
                    color: Colors.grey.shade400,
                  ), // حدود رمادية
                  borderRadius: BorderRadius.circular(12), // زوايا دائرية
                ),
                child: ListView.builder(
                  itemCount: _guesses.length,
                  itemBuilder: (context, index) {
                    final guessData = _guesses[index];
                    final isCorrect =
                        guessData['guess'].toLowerCase() ==
                        _currentWord.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isCorrect ? Colors.green.shade100 : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color:
                                isCorrect ? Colors.green : Colors.grey.shade300,
                          ),
                        ),
                        child: Text(
                          '${guessData['userName']}: ${guessData['guess']}',
                          style: TextStyle(
                            color:
                                isCorrect
                                    ? Colors.green.shade800
                                    : Colors.black87,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Abstract base class for drawable content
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
  Paint paintObject() =>
      Paint()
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
      points:
          (json['points'] as List)
              .map(
                (e) => Offset(
                  (e['dx'] as num).toDouble(),
                  (e['dy'] as num).toDouble(),
                ),
              )
              .toList(),
      color: Color(json['color']),
      strokeWidth: (json['strokeWidth'] as num).toDouble(),
    );
  }
}

// Eraser (draws white lines)
class EraserContent extends PaintContent {
  List<Offset> points;
  double strokeWidth;

  EraserContent({required this.points, required this.strokeWidth});

  @override
  Paint paintObject() =>
      Paint()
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
      points:
          (json['points'] as List)
              .map(
                (e) => Offset(
                  (e['dx'] as num).toDouble(),
                  (e['dy'] as num).toDouble(),
                ),
              )
              .toList(),
      strokeWidth: (json['strokeWidth'] as num).toDouble(),
    );
  }
}

// DrawingPainter class (كما هي من ردي السابق)
class DrawingPainter extends CustomPainter {
  final List<PaintContent> drawnContent;
  final PaintContent? currentShape; // لإظهار الشكل أثناء الرسم

  DrawingPainter({required this.drawnContent, this.currentShape});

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
        oldDelegate.currentShape !=
            currentShape; // هذا يعمل بشكل معقول لمعظم الحالات
  }
}
