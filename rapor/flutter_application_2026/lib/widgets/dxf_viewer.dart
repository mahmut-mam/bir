import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';

class DxfEntity {
  final String type;
  final Map<int, dynamic> values = {};

  DxfEntity(this.type);

  DxfEntity clone() {
    final copy = DxfEntity(type);
    values.forEach((key, val) {
      if (val is List<double>) {
        copy.values[key] = List<double>.from(val);
      } else {
        copy.values[key] = val;
      }
    });
    return copy;
  }
}

class DxfModel {
  final List<DxfEntity> entities;
  final String headerText;
  final String footerText;
  Rect boundingBox = Rect.zero;

  DxfModel(this.entities, {this.headerText = '', this.footerText = ''}) {
    _calculateBoundingBox();
  }

  void _calculateBoundingBox() {
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = -double.infinity;
    double maxY = -double.infinity;

    void update(double x, double y) {
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x > maxX) maxX = x;
      if (y > maxY) maxY = y;
    }

    for (final entity in entities) {
      if (entity.type == 'LINE') {
        final x1 = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final y1 = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        final x2 = (entity.values[11] as num?)?.toDouble() ?? 0.0;
        final y2 = (entity.values[21] as num?)?.toDouble() ?? 0.0;
        update(x1, y1);
        update(x2, y2);
      } else if (entity.type == 'CIRCLE' || entity.type == 'ARC') {
        final cx = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final cy = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        final r = (entity.values[40] as num?)?.toDouble() ?? 0.0;
        update(cx - r, cy - r);
        update(cx + r, cy + r);
      } else if (entity.type == 'LWPOLYLINE') {
        final xs = entity.values[10] as List? ?? [];
        final ys = entity.values[20] as List? ?? [];
        final count = math.min(xs.length, ys.length);
        for (int i = 0; i < count; i++) {
          final double px = (xs[i] as num).toDouble();
          final double py = (ys[i] as num).toDouble();
          update(px, py);
        }
      } else if (entity.type == 'TEXT' || entity.type == 'MTEXT') {
        final x = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final y = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        update(x, y);
      }
    }

    if (minX == double.infinity || minY == double.infinity) {
      boundingBox = const Rect.fromLTRB(-100, -100, 100, 100);
    } else {
      final w = maxX - minX;
      final h = maxY - minY;
      boundingBox = Rect.fromLTRB(
        minX - w * 0.1 - 10,
        minY - h * 0.1 - 10,
        maxX + w * 0.1 + 10,
        maxY + h * 0.1 + 10,
      );
    }
  }

  static DxfModel parse(String dxfText) {
    final List<DxfEntity> entities = [];
    final lines = dxfText.split(RegExp(r'\r?\n'));
    
    final StringBuffer header = StringBuffer();
    final StringBuffer footer = StringBuffer();
    
    int i = 0;
    String state = 'HEADER'; // 'HEADER', 'ENTITIES', 'FOOTER'
    DxfEntity? currentEntity;

    while (i < lines.length - 1) {
      final codeStr = lines[i].trim();
      final valStr = lines[i + 1].trim();
      
      final code = int.tryParse(codeStr);
      if (code == null) {
        i += 2;
        continue;
      }

      if (code == 0) {
        if (valStr == 'SECTION') {
          // Check if the next group code is 2 and value is ENTITIES
          if (i + 3 < lines.length && lines[i + 2].trim() == '2' && lines[i + 3].trim() == 'ENTITIES') {
            state = 'ENTITIES';
            i += 4;
            continue;
          }
        }
        
        if (state == 'ENTITIES' && valStr == 'ENDSEC') {
          state = 'FOOTER';
          if (currentEntity != null) {
            entities.add(currentEntity);
            currentEntity = null;
          }
          i += 2;
          continue;
        }
      }

      if (state == 'HEADER') {
        header.writeln(codeStr);
        header.writeln(valStr);
        i += 2;
      } else if (state == 'FOOTER') {
        footer.writeln(codeStr);
        footer.writeln(valStr);
        i += 2;
      } else { // ENTITIES state
        i += 2;
        if (code == 0) {
          if (currentEntity != null) {
            entities.add(currentEntity);
          }
          if (['LINE', 'CIRCLE', 'ARC', 'LWPOLYLINE', 'TEXT', 'MTEXT'].contains(valStr)) {
            currentEntity = DxfEntity(valStr);
          } else {
            currentEntity = null;
          }
        } else {
          if (currentEntity != null) {
            final doubleVal = double.tryParse(valStr);
            final intVal = int.tryParse(valStr);
            final dynamic val = doubleVal ?? intVal ?? valStr;

            if (currentEntity.type == 'LWPOLYLINE' && (code == 10 || code == 20)) {
              currentEntity.values.putIfAbsent(code, () => <double>[]);
              if (val is num) {
                (currentEntity.values[code] as List<double>).add(val.toDouble());
              }
            } else {
              currentEntity.values[code] = val;
            }
          }
        }
      }
    }

    if (currentEntity != null) {
      entities.add(currentEntity);
    }

    String hText = header.toString();
    if (hText.trim().isEmpty) {
      hText = "  0\nSECTION\n  2\nHEADER\n  0\nENDSEC\n";
    }
    String fText = footer.toString();
    if (fText.trim().isEmpty) {
      fText = "  0\nEOF\n";
    }

    return DxfModel(entities, headerText: hText, footerText: fText);
  }

  String toDxfString() {
    final sb = StringBuffer();
    sb.write(headerText);
    
    sb.writeln('  0');
    sb.writeln('SECTION');
    sb.writeln('  2');
    sb.writeln('ENTITIES');
    
    for (final entity in entities) {
      sb.writeln('  0');
      sb.writeln(entity.type);
      
      sb.writeln('  8');
      sb.writeln(entity.values[8]?.toString() ?? '0');
      
      if (entity.type == 'LINE') {
        _writeDouble(sb, 10, entity.values[10]);
        _writeDouble(sb, 20, entity.values[20]);
        _writeDouble(sb, 30, entity.values[30] ?? 0.0);
        _writeDouble(sb, 11, entity.values[11]);
        _writeDouble(sb, 21, entity.values[21]);
        _writeDouble(sb, 31, entity.values[31] ?? 0.0);
      } else if (entity.type == 'CIRCLE') {
        _writeDouble(sb, 10, entity.values[10]);
        _writeDouble(sb, 20, entity.values[20]);
        _writeDouble(sb, 30, entity.values[30] ?? 0.0);
        _writeDouble(sb, 40, entity.values[40]);
      } else if (entity.type == 'ARC') {
        _writeDouble(sb, 10, entity.values[10]);
        _writeDouble(sb, 20, entity.values[20]);
        _writeDouble(sb, 30, entity.values[30] ?? 0.0);
        _writeDouble(sb, 40, entity.values[40]);
        _writeDouble(sb, 50, entity.values[50]);
        _writeDouble(sb, 51, entity.values[51]);
      } else if (entity.type == 'LWPOLYLINE') {
        final xs = entity.values[10] as List? ?? [];
        final ys = entity.values[20] as List? ?? [];
        final count = math.min(xs.length, ys.length);
        
        sb.writeln(' 90');
        sb.writeln('$count');
        
        final isClosed = entity.values[70] as int? ?? 0;
        sb.writeln(' 70');
        sb.writeln('$isClosed');
        
        for (int j = 0; j < count; j++) {
          _writeDouble(sb, 10, xs[j]);
          _writeDouble(sb, 20, ys[j]);
        }
      } else if (entity.type == 'TEXT' || entity.type == 'MTEXT') {
        sb.writeln('  1');
        sb.writeln(entity.values[1]?.toString() ?? '');
        _writeDouble(sb, 10, entity.values[10]);
        _writeDouble(sb, 20, entity.values[20]);
        _writeDouble(sb, 30, entity.values[30] ?? 0.0);
        _writeDouble(sb, 40, entity.values[40] ?? 10.0);
      }
    }
    
    sb.writeln('  0');
    sb.writeln('ENDSEC');
    sb.write(footerText);
    
    return sb.toString();
  }

  void _writeDouble(StringBuffer sb, int code, dynamic value) {
    sb.writeln(code.toString().padLeft(3, ' '));
    final numVal = (value as num?)?.toDouble() ?? 0.0;
    sb.writeln(numVal.toStringAsFixed(6));
  }
}

class CadCoords {
  final Rect bbox;
  final Size size;
  late double scale;
  late double offsetX;
  late double offsetY;

  CadCoords(this.bbox, this.size) {
    if (bbox.width == 0 || bbox.height == 0) {
      scale = 1.0;
      offsetX = 0.0;
      offsetY = 0.0;
    } else {
      final scaleX = size.width / bbox.width;
      final scaleY = size.height / bbox.height;
      scale = math.min(scaleX, scaleY);

      offsetX = (size.width - bbox.width * scale) / 2 - bbox.left * scale;
      offsetY = (size.height + bbox.height * scale) / 2 + bbox.top * scale;
    }
  }

  Offset localToCad(Offset local) {
    final cx = (local.dx - offsetX) / scale;
    final cy = (offsetY - local.dy) / scale;
    return Offset(cx, cy);
  }

  Offset cadToLocal(Offset cad) {
    final lx = cad.dx * scale + offsetX;
    final ly = offsetY - cad.dy * scale;
    return Offset(lx, ly);
  }
}

class DxfPainter extends CustomPainter {
  final DxfModel model;
  final bool isDark;
  final DxfEntity? selectedEntity;
  final Offset? firstPoint;
  final List<CadPin> pins;
  final CadPin? selectedPin;

  DxfPainter(
    this.model,
    this.isDark, {
    this.selectedEntity,
    this.firstPoint,
    required this.pins,
    this.selectedPin,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = isDark ? const Color(0xFF131722) : Colors.white;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final bbox = model.boundingBox;
    if (bbox.width == 0 || bbox.height == 0) return;

    final scaleX = size.width / bbox.width;
    final scaleY = size.height / bbox.height;
    final scale = math.min(scaleX, scaleY);

    final offsetX = (size.width - bbox.width * scale) / 2 - bbox.left * scale;
    final offsetY = (size.height + bbox.height * scale) / 2 + bbox.top * scale;

    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.scale(scale, -scale); // Flip Y-axis for CAD coordinates

    final linePaint = Paint()
      ..color = isDark ? Colors.cyan.shade300 : const Color(0xFF1F4E78)
      ..strokeWidth = 1.2 / scale
      ..style = PaintingStyle.stroke;

    final selectedPaint = Paint()
      ..color = Colors.orangeAccent
      ..strokeWidth = 3.0 / scale
      ..style = PaintingStyle.stroke;

    final textPaint = TextPainter(
      textDirection: TextDirection.ltr,
    );

    for (final entity in model.entities) {
      final isSelected = entity == selectedEntity;
      final currentPaint = isSelected ? selectedPaint : linePaint;

      if (entity.type == 'LINE') {
        final x1 = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final y1 = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        final x2 = (entity.values[11] as num?)?.toDouble() ?? 0.0;
        final y2 = (entity.values[21] as num?)?.toDouble() ?? 0.0;
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), currentPaint);
      } else if (entity.type == 'CIRCLE') {
        final cx = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final cy = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        final r = (entity.values[40] as num?)?.toDouble() ?? 0.0;
        canvas.drawCircle(Offset(cx, cy), r, currentPaint);
      } else if (entity.type == 'ARC') {
        final cx = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final cy = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        final r = (entity.values[40] as num?)?.toDouble() ?? 0.0;
        final startAngleDeg = (entity.values[50] as num?)?.toDouble() ?? 0.0;
        final endAngleDeg = (entity.values[51] as num?)?.toDouble() ?? 0.0;

        final startAngleRad = startAngleDeg * math.pi / 180.0;
        double endAngleRad = endAngleDeg * math.pi / 180.0;
        if (endAngleRad < startAngleRad) {
          endAngleRad += 2 * math.pi;
        }
        final sweepAngleRad = endAngleRad - startAngleRad;

        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: r),
          -startAngleRad,
          -sweepAngleRad,
          false,
          currentPaint,
        );
      } else if (entity.type == 'LWPOLYLINE') {
        final xs = entity.values[10] as List? ?? [];
        final ys = entity.values[20] as List? ?? [];
        final count = math.min(xs.length, ys.length);
        if (count < 2) continue;

        final path = Path()..moveTo((xs[0] as num).toDouble(), (ys[0] as num).toDouble());
        for (int j = 1; j < count; j++) {
          path.lineTo((xs[j] as num).toDouble(), (ys[j] as num).toDouble());
        }
        
        final isClosed = (entity.values[70] as int?) == 1;
        if (isClosed) {
          path.close();
        }
        canvas.drawPath(path, currentPaint);
      } else if (entity.type == 'TEXT' || entity.type == 'MTEXT') {
        final text = entity.values[1] as String? ?? '';
        final x = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final y = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        final height = (entity.values[40] as num?)?.toDouble() ?? 10.0;

        textPaint.text = TextSpan(
          text: text,
          style: TextStyle(
            color: isSelected 
                ? Colors.orangeAccent 
                : (isDark ? Colors.white70 : Colors.black87),
            fontSize: height,
          ),
        );
        textPaint.layout();
        
        canvas.save();
        canvas.translate(x, y);
        canvas.scale(1, -1);
        textPaint.paint(canvas, Offset(0, -height));
        canvas.restore();
      }
    }

    // Draw CAD Annotation Pins
    for (final pin in pins) {
      final isPinSelected = pin == selectedPin;
      final center = Offset(pin.x, pin.y);
      
      final glowPaint = Paint()
        ..color = isPinSelected 
            ? Colors.orange.withValues(alpha: 0.4) 
            : Colors.redAccent.withValues(alpha: 0.3)
        ..style = PaintingStyle.fill;
        
      final borderPaint = Paint()
        ..color = isPinSelected ? Colors.orange : Colors.redAccent
        ..strokeWidth = 2.0 / scale
        ..style = PaintingStyle.stroke;
        
      final innerPaint = Paint()
        ..color = isPinSelected ? Colors.amber : Colors.red
        ..style = PaintingStyle.fill;
        
      final glowRadius = 14.0 / scale;
      final borderRadius = 8.0 / scale;
      final innerRadius = 4.0 / scale;
      
      canvas.drawCircle(center, glowRadius, glowPaint);
      canvas.drawCircle(center, borderRadius, borderPaint);
      canvas.drawCircle(center, innerRadius, innerPaint);
      
      if (pin.label.isNotEmpty) {
        final labelPainter = TextPainter(
          text: TextSpan(
            text: pin.label,
            style: TextStyle(
              color: isPinSelected ? Colors.orangeAccent : (isDark ? Colors.white : Colors.black87),
              fontSize: 10.0 / scale,
              fontWeight: FontWeight.bold,
              backgroundColor: isDark ? Colors.black54 : Colors.white70,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        labelPainter.layout();
        
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.scale(1, -1);
        labelPainter.paint(
          canvas, 
          Offset(-labelPainter.width / 2, -glowRadius - labelPainter.height - (2.0 / scale))
        );
        canvas.restore();
      }
    }

    if (firstPoint != null) {
      final markerPaint = Paint()
        ..color = Colors.greenAccent
        ..style = PaintingStyle.fill;
      canvas.drawCircle(firstPoint!, 4.0 / scale, markerPaint);
      
      final ringPaint = Paint()
        ..color = Colors.greenAccent
        ..strokeWidth = 1.0 / scale
        ..style = PaintingStyle.stroke;
      canvas.drawCircle(firstPoint!, 8.0 / scale, ringPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

enum ToolMode { view, drawLine, drawCircle, drawText, delete, pin }

class CadViewerPage extends StatefulWidget {
  final String dxfText;
  final String title;
  final List<CadPin> initialPins;
  final List<ProjectTask> projectTasks;
  final Function(String updatedDxfText, List<CadPin> updatedPins)? onSave;

  const CadViewerPage({
    super.key,
    required this.dxfText,
    required this.title,
    required this.initialPins,
    required this.projectTasks,
    this.onSave,
  });

  @override
  State<CadViewerPage> createState() => _CadViewerPageState();
}

class _CadViewerPageState extends State<CadViewerPage> {
  late DxfModel _model;
  bool _isDark = true;
  ToolMode _currentMode = ToolMode.view;
  Offset? _firstPoint;
  DxfEntity? _selectedEntity;
  late List<CadPin> _pins;
  CadPin? _selectedPin;

  // History stack for Undo
  final List<List<DxfEntity>> _history = [];

  @override
  void initState() {
    super.initState();
    _model = DxfModel.parse(widget.dxfText);
    _pins = List<CadPin>.from(widget.initialPins);
  }

  List<DxfEntity> _cloneEntities(List<DxfEntity> list) {
    return list.map((e) => e.clone()).toList();
  }

  void _saveToHistory() {
    _history.add(_cloneEntities(_model.entities));
  }

  void _undo() {
    if (_history.isNotEmpty) {
      setState(() {
        final previous = _history.removeLast();
        _model.entities.clear();
        _model.entities.addAll(previous);
        _model._calculateBoundingBox();
        _selectedEntity = null;
        _firstPoint = null;
      });
    }
  }

  DxfEntity? _findNearestEntity(Offset pt) {
    DxfEntity? nearest;
    double minDist = double.infinity;

    for (final entity in _model.entities) {
      double dist = double.infinity;
      if (entity.type == 'LINE') {
        final x1 = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final y1 = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        final x2 = (entity.values[11] as num?)?.toDouble() ?? 0.0;
        final y2 = (entity.values[21] as num?)?.toDouble() ?? 0.0;
        dist = _distToSegment(pt, Offset(x1, y1), Offset(x2, y2));
      } else if (entity.type == 'CIRCLE') {
        final cx = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final cy = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        final r = (entity.values[40] as num?)?.toDouble() ?? 0.0;
        dist = ((pt - Offset(cx, cy)).distance - r).abs();
      } else if (entity.type == 'ARC') {
        final cx = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final cy = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        final r = (entity.values[40] as num?)?.toDouble() ?? 0.0;
        final startAngleDeg = (entity.values[50] as num?)?.toDouble() ?? 0.0;
        final endAngleDeg = (entity.values[51] as num?)?.toDouble() ?? 0.0;
        dist = _distToArc(pt, Offset(cx, cy), r, startAngleDeg, endAngleDeg);
      } else if (entity.type == 'LWPOLYLINE') {
        final xs = entity.values[10] as List? ?? [];
        final ys = entity.values[20] as List? ?? [];
        final count = math.min(xs.length, ys.length);
        if (count >= 2) {
          for (int j = 0; j < count - 1; j++) {
            final double ax = (xs[j] as num).toDouble();
            final double ay = (ys[j] as num).toDouble();
            final double bx = (xs[j + 1] as num).toDouble();
            final double by = (ys[j + 1] as num).toDouble();
            final d = _distToSegment(pt, Offset(ax, ay), Offset(bx, by));
            if (d < dist) dist = d;
          }
          final isClosed = (entity.values[70] as int?) == 1;
          if (isClosed) {
            final double ax = (xs[count - 1] as num).toDouble();
            final double ay = (ys[count - 1] as num).toDouble();
            final double bx = (xs[0] as num).toDouble();
            final double by = (ys[0] as num).toDouble();
            final d = _distToSegment(pt, Offset(ax, ay), Offset(bx, by));
            if (d < dist) dist = d;
          }
        }
      } else if (entity.type == 'TEXT' || entity.type == 'MTEXT') {
        final x = (entity.values[10] as num?)?.toDouble() ?? 0.0;
        final y = (entity.values[20] as num?)?.toDouble() ?? 0.0;
        dist = (pt - Offset(x, y)).distance;
      }

      if (dist < minDist) {
        minDist = dist;
        nearest = entity;
      }
    }

    final threshold = _model.boundingBox.width * 0.08 + 10.0;
    if (minDist < threshold) {
      return nearest;
    }
    return null;
  }

  double _distToSegment(Offset p, Offset a, Offset b) {
    final l2 = (a - b).dx * (a - b).dx + (a - b).dy * (a - b).dy;
    if (l2 == 0) return (p - a).distance;
    double t = ((p.dx - a.dx) * (b.dx - a.dx) + (p.dy - a.dy) * (b.dy - a.dy)) / l2;
    t = math.max(0.0, math.min(1.0, t));
    final projection = a + (b - a) * t;
    return (p - projection).distance;
  }

  double _distToArc(Offset p, Offset c, double r, double startAngleDeg, double endAngleDeg) {
    final toPt = p - c;
    double angleRad = math.atan2(toPt.dy, toPt.dx);
    if (angleRad < 0) angleRad += 2 * math.pi;
    double angleDeg = angleRad * 180.0 / math.pi;
    
    double s = startAngleDeg % 360;
    double e = endAngleDeg % 360;
    if (e < s) e += 360;
    
    double checkDeg = angleDeg;
    if (checkDeg < s) checkDeg += 360;
    
    if (checkDeg >= s && checkDeg <= e) {
      return (toPt.distance - r).abs();
    }
    
    final startRad = s * math.pi / 180.0;
    final endRad = e * math.pi / 180.0;
    final startPt = c + Offset(r * math.cos(startRad), r * math.sin(startRad));
    final endPt = c + Offset(r * math.cos(endRad), r * math.sin(endRad));
    return math.min((p - startPt).distance, (p - endPt).distance);
  }

  CadPin? _findNearestPin(Offset pt, Size canvasSize) {
    if (_pins.isEmpty) return null;
    CadPin? nearest;
    double minDist = double.infinity;

    for (final pin in _pins) {
      final pinPos = Offset(pin.x, pin.y);
      final dist = (pt - pinPos).distance;
      if (dist < minDist) {
        minDist = dist;
        nearest = pin;
      }
    }

    final bbox = _model.boundingBox;
    final scaleX = canvasSize.width / bbox.width;
    final scaleY = canvasSize.height / bbox.height;
    final scale = math.min(scaleX, scaleY);
    final threshold = 24.0 / scale; // 24 pixels radius touch target

    if (minDist < threshold) {
      return nearest;
    }
    return null;
  }

  void _handleCanvasTap(Offset localPos, Size canvasSize) {
    final coords = CadCoords(_model.boundingBox, canvasSize);
    final cadPos = coords.localToCad(localPos);

    if (_currentMode == ToolMode.view) {
      final pin = _findNearestPin(cadPos, canvasSize);
      if (pin != null) {
        setState(() => _selectedPin = pin);
        _showPinDetailsBottomSheet(pin);
        return;
      } else {
        setState(() => _selectedPin = null);
      }
    } else if (_currentMode == ToolMode.pin) {
      _showAddPinDialog(cadPos);
    } else if (_currentMode == ToolMode.drawLine) {
      if (_firstPoint == null) {
        setState(() => _firstPoint = cadPos);
      } else {
        _saveToHistory();
        final newLine = DxfEntity('LINE');
        newLine.values[10] = _firstPoint!.dx;
        newLine.values[20] = _firstPoint!.dy;
        newLine.values[30] = 0.0;
        newLine.values[11] = cadPos.dx;
        newLine.values[21] = cadPos.dy;
        newLine.values[31] = 0.0;
        newLine.values[8] = '0';
        setState(() {
          _model.entities.add(newLine);
          _model._calculateBoundingBox();
          _firstPoint = null;
        });
      }
    } else if (_currentMode == ToolMode.drawCircle) {
      if (_firstPoint == null) {
        setState(() => _firstPoint = cadPos);
      } else {
        _saveToHistory();
        final r = (cadPos - _firstPoint!).distance;
        final newCircle = DxfEntity('CIRCLE');
        newCircle.values[10] = _firstPoint!.dx;
        newCircle.values[20] = _firstPoint!.dy;
        newCircle.values[30] = 0.0;
        newCircle.values[40] = r;
        newCircle.values[8] = '0';
        setState(() {
          _model.entities.add(newCircle);
          _model._calculateBoundingBox();
          _firstPoint = null;
        });
      }
    } else if (_currentMode == ToolMode.drawText) {
      _showAddTextDialog(cadPos);
    } else if (_currentMode == ToolMode.delete) {
      // First check if they clicked a pin to delete it
      final pin = _findNearestPin(cadPos, canvasSize);
      if (pin != null) {
        _showDeletePinConfirmation(pin);
        return;
      }
      final nearest = _findNearestEntity(cadPos);
      setState(() {
        _selectedEntity = nearest;
      });
    }
  }

  void _showAddPinDialog(Offset cadPos) {
    final labelCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    ProjectTask? selectedTask;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.pin_drop_rounded, color: Colors.redAccent),
                SizedBox(width: 8),
                Text('إضافة دبوس تعليق (Pin)', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: labelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الدبوس / الرمز (مثال: P-01)',
                      labelStyle: TextStyle(fontFamily: 'Tajawal'),
                      border: OutlineInputBorder(),
                    ),
                    autofocus: true,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'الوصف أو الملاحظات الهندسية',
                      labelStyle: TextStyle(fontFamily: 'Tajawal'),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ربط بمهمة (اختياري):',
                    style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<ProjectTask>(
                        isExpanded: true,
                        hint: const Text('اختر مهمة لربطها', style: TextStyle(fontFamily: 'Tajawal', fontSize: 13)),
                        value: selectedTask,
                        items: widget.projectTasks.map((task) {
                          return DropdownMenuItem<ProjectTask>(
                            value: task,
                            child: Text(task.name, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setStateDialog(() {
                            selectedTask = val;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء', style: TextStyle(fontFamily: 'Tajawal', color: Colors.grey)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F4E78)),
                onPressed: () {
                  if (labelCtrl.text.isNotEmpty) {
                    final newPin = CadPin(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      x: cadPos.dx,
                      y: cadPos.dy,
                      label: labelCtrl.text,
                      description: descCtrl.text,
                      associatedTaskName: selectedTask?.name,
                    );
                    setState(() {
                      _pins.add(newPin);
                    });
                  }
                  Navigator.pop(ctx);
                },
                child: const Text('إضافة الدبوس', style: TextStyle(fontFamily: 'Tajawal')),
              ),
            ],
          );
        }
      ),
    );
  }

  void _showPinDetailsBottomSheet(CadPin pin) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: _isDark ? const Color(0xFF1E2433) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.pin_drop_rounded, color: Colors.redAccent, size: 28),
                      const SizedBox(width: 8),
                      Text(
                        pin.label,
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() => _selectedPin = null);
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
              const Divider(height: 24),
              if (pin.description.isNotEmpty) ...[
                const Text(
                  'الملاحظات الهندسية:',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.cyan,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  pin.description,
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 14,
                    color: _isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (pin.associatedTaskName != null && pin.associatedTaskName!.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _isDark ? const Color(0xFF2C354A) : const Color(0xFFF0F4F8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isDark ? Colors.white10 : Colors.black12,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.assignment_rounded, color: _isDark ? Colors.cyan.shade300 : const Color(0xFF1F4E78)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'المهمة المرتبطة:',
                              style: TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 11,
                                color: _isDark ? Colors.white54 : Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              pin.associatedTaskName!,
                              style: TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                'إحداثيات CAD: X: ${pin.x.toStringAsFixed(2)}, Y: ${pin.y.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showDeletePinConfirmation(pin);
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('حذف الدبوس', style: TextStyle(fontFamily: 'Tajawal')),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeletePinConfirmation(CadPin pin) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الدبوس؟', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: Text('هل أنت متأكد من رغبتك في حذف الدبوس "${pin.label}"؟', style: const TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'Tajawal', color: Colors.grey)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() {
                _pins.remove(pin);
                if (_selectedPin == pin) {
                  _selectedPin = null;
                }
              });
              Navigator.pop(ctx);
            },
            child: const Text('حذف', style: TextStyle(fontFamily: 'Tajawal')),
          ),
        ],
      ),
    );
  }

  void _showAddTextDialog(Offset cadPos) {
    final textCtrl = TextEditingController();
    final heightCtrl = TextEditingController(text: '10');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة نص إلى المخطط', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textCtrl,
              decoration: const InputDecoration(labelText: 'محتوى النص'),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: heightCtrl,
              decoration: const InputDecoration(labelText: 'حجم الخط (الارتفاع)'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F4E78)),
            onPressed: () {
              if (textCtrl.text.isNotEmpty) {
                _saveToHistory();
                final newText = DxfEntity('TEXT');
                newText.values[1] = textCtrl.text;
                newText.values[10] = cadPos.dx;
                newText.values[20] = cadPos.dy;
                newText.values[30] = 0.0;
                newText.values[40] = double.tryParse(heightCtrl.text) ?? 10.0;
                newText.values[8] = '0';
                setState(() {
                  _model.entities.add(newText);
                  _model._calculateBoundingBox();
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  Widget _buildToolIcon(ToolMode mode, IconData icon, String tooltip) {
    final isActive = _currentMode == mode;
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon, color: isActive ? Colors.cyan.shade400 : (_isDark ? Colors.white60 : Colors.black54)),
      style: isActive
          ? IconButton.styleFrom(
              backgroundColor: _isDark ? const Color(0xFF2C384E) : const Color(0xFFE5E9F0),
            )
          : null,
      onPressed: () {
        setState(() {
          _currentMode = mode;
          _firstPoint = null;
          _selectedEntity = null;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isViewMode = _currentMode == ToolMode.view;
    return Scaffold(
      backgroundColor: _isDark ? const Color(0xFF131722) : Colors.white,
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1F4E78),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.undo_rounded),
              tooltip: 'تراجع',
              onPressed: _undo,
            ),
          IconButton(
            icon: Icon(_isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            onPressed: () => setState(() => _isDark = !_isDark),
          ),
          if (widget.onSave != null)
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 8),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF16A085),
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  final updatedDxf = _model.toDxfString();
                  widget.onSave!(updatedDxf, _pins);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم حفظ المخطط بنجاح!', style: TextStyle(fontFamily: 'Tajawal')),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                icon: const Icon(Icons.save_rounded, size: 16),
                label: const Text('حفظ', style: TextStyle(fontFamily: 'Tajawal', fontSize: 13)),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Canvas Viewport
            LayoutBuilder(
              builder: (ctx, constraints) {
                final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
                return InteractiveViewer(
                  maxScale: 40.0,
                  minScale: 0.1,
                  panEnabled: isViewMode,
                  scaleEnabled: isViewMode,
                  boundaryMargin: const EdgeInsets.all(500),
                  child: Center(
                    child: GestureDetector(
                      onTapUp: (details) => _handleCanvasTap(details.localPosition, canvasSize),
                      child: Container(
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        color: Colors.transparent,
                        child: CustomPaint(
                          painter: DxfPainter(
                            _model, 
                            _isDark, 
                            selectedEntity: _selectedEntity, 
                            firstPoint: _firstPoint,
                            pins: _pins,
                            selectedPin: _selectedPin,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            // Top Floating Glassmorphic Toolbar
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: _isDark ? const Color(0xFF1C2230).withValues(alpha: 0.9) : Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _isDark ? Colors.white10 : Colors.black12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildToolIcon(ToolMode.view, Icons.open_with_rounded, 'تصفح / تحريك المخطط'),
                      const SizedBox(width: 8),
                      _buildToolIcon(ToolMode.drawLine, Icons.linear_scale_rounded, 'رسم خط مستقيم'),
                      const SizedBox(width: 8),
                      _buildToolIcon(ToolMode.drawCircle, Icons.radio_button_unchecked_rounded, 'رسم دائرة'),
                      const SizedBox(width: 8),
                      _buildToolIcon(ToolMode.drawText, Icons.title_rounded, 'كتابة نص'),
                      const SizedBox(width: 8),
                      _buildToolIcon(ToolMode.pin, Icons.pin_drop_rounded, 'إضافة دبوس تعليق (Pin)'),
                      const SizedBox(width: 8),
                      _buildToolIcon(ToolMode.delete, Icons.delete_sweep_rounded, 'تحديد وحذف عنصر'),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Selected Entity Action Panel
            if (_selectedEntity != null && _currentMode == ToolMode.delete)
              Positioned(
                bottom: 80,
                left: 24,
                right: 24,
                child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.orange.shade800,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'تم تحديد عنصر من نوع ${_selectedEntity!.type}',
                          style: const TextStyle(color: Colors.white, fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          icon: const Icon(Icons.delete_forever_rounded, color: Colors.white),
                          onPressed: () {
                            _saveToHistory();
                            setState(() {
                              _model.entities.remove(_selectedEntity);
                              _model._calculateBoundingBox();
                              _selectedEntity = null;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Bottom Status & Statistics Bar
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: _isDark ? const Color(0xFF1C2230) : Colors.grey.shade100,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.architecture_rounded, color: _isDark ? Colors.cyan.shade300 : const Color(0xFF1F4E78), size: 18),
                        const SizedBox(width: 4),
                        Text(
                          '${context.tr('entities_count')}: ${_model.entities.length}',
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            color: _isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.pin_drop_rounded, color: Colors.redAccent, size: 18),
                        const SizedBox(width: 4),
                        Text(
                          'الدبابيس: ${_pins.length}',
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            color: _isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Text(
                        _currentMode == ToolMode.view 
                            ? 'انقر على الدبوس لعرض التفاصيل أو اسحب للتحريك/التكبير'
                            : (_currentMode == ToolMode.drawLine 
                                ? (_firstPoint == null ? 'انقر لتحديد نقطة البداية' : 'انقر لتحديد نقطة النهاية')
                                : (_currentMode == ToolMode.drawCircle 
                                    ? (_firstPoint == null ? 'انقر لتحديد مركز الدائرة' : 'انقر لتحديد نصف القطر')
                                    : (_currentMode == ToolMode.drawText 
                                        ? 'انقر لوضع النص' 
                                        : (_currentMode == ToolMode.pin
                                            ? 'انقر على أي مكان في المخطط لوضع دبوس تعليق'
                                            : 'انقر فوق أي عنصر أو دبوس لتحديده وحذفه')))),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          color: _currentMode == ToolMode.view 
                              ? (_isDark ? Colors.white54 : Colors.grey.shade600)
                              : Colors.orangeAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
