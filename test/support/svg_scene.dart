import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Repaints a screen of the app as SVG with separate layers (text, boxes,
/// icons, photos), so Figma receives something that can be edited instead of
/// a picture of the screen. Used by figma_export_test.dart only.
///
/// Left out: blurred shadows and shader effects (the glass).
class SvgScene {
  final _out = StringBuffer();
  final _defs = StringBuffer();
  final _groups = <int>[];
  final images = <(ui.Image, Rect, Rect, int)>[];
  final Map<RenderObject, (String, String)> _svgAssets = {};
  int _ids = 0;

  /// SVG assets by the render object that draws them.
  static Map<RenderObject, (String, String)> assetsUnder(Element root) {
    final result = <RenderObject, (String, String)>{};
    void visit(Element e) {
      if (e.widget case final SvgPicture picture) {
        if (picture.bytesLoader case final SvgAssetLoader loader) {
          final box = e.findRenderObject();
          if (box != null) {
            result[box] = (loader.assetName, '${picture.colorFilter}');
          }
        }
      }
      e.visitChildren(visit);
    }

    visit(root);
    return result;
  }

  String render(RenderBox root, Map<RenderObject, (String, String)> svgAssets) {
    _svgAssets.addAll(svgAssets);
    final context = _Context(this);
    root.paint(context, Offset.zero);
    while (_groups.isNotEmpty) {
      context.canvas.restore();
    }
    final s = root.size;
    return '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
        'width="${n(s.width)}" height="${n(s.height)}" viewBox="0 0 ${n(s.width)} ${n(s.height)}">'
        '<defs>$_defs</defs>$_out</svg>';
  }

  static String n(double v) => v.isFinite
      ? v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '')
      : '0';
  static String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String color(Color c) =>
      '#${(c.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}';

  void open(String attributes) {
    _out.write('<g $attributes>');
    if (_groups.isNotEmpty) _groups.last++;
  }

  void save() => _groups.add(0);
  void restore() {
    if (_groups.isEmpty) return;
    _out.write('</g>' * _groups.removeLast());
  }

  /// `''` when the paint draws nothing that SVG keeps.
  String style(Paint p, [String? fill]) {
    final a = p.color.a;
    if (a == 0 && fill == null || p.shader != null || p.maskFilter != null) {
      return '';
    }
    final paint = fill ?? color(p.color);
    return p.style == PaintingStyle.stroke
        ? 'fill="none" stroke="$paint" stroke-opacity="${n(a)}" stroke-width="${n(p.strokeWidth)}"'
              '${p.strokeCap == StrokeCap.round ? ' stroke-linecap="round"' : ''}'
        : 'fill="$paint" fill-opacity="${n(a)}"';
  }

  void shape(String tag, String geometry, Paint p, [String? fill]) {
    final s = style(p, fill);
    if (s.isNotEmpty) _out.write('<$tag $geometry $s/>');
  }

  static String rect(Rect r, [double radius = 0]) =>
      'x="${n(r.left)}" y="${n(r.top)}" width="${n(math.max(0, r.width))}" height="${n(math.max(0, r.height))}"'
      '${radius > 0 ? ' rx="${n(math.min(radius, r.shortestSide / 2))}"' : ''}';

  /// Same radius everywhere: a rectangle; otherwise a path.
  void rrect(RRect r, Paint p, [String? fill]) {
    final same =
        r.tlRadius == r.trRadius &&
        r.blRadius == r.brRadius &&
        r.tlRadius == r.blRadius;
    if (same) return shape('rect', rect(r.outerRect, r.tlRadiusX), p, fill);
    shape('path', 'd="${path(Path()..addRRect(r))}"', p, fill);
  }

  /// A path has no way to read its commands: it is followed point by point,
  /// keeping only the points that change the line.
  static String path(Path source) {
    final d = StringBuffer();
    for (final metric in source.computeMetrics()) {
      final steps = math.max(1, (metric.length / 1.5).ceil()).clamp(1, 900);
      final points = [
        for (var i = 0; i <= steps; i++)
          metric
              .getTangentForOffset(metric.length * i / steps)
              ?.position
              .takeFinite(),
      ].nonNulls.toList();
      if (points.length < 2) continue;
      final kept = [points.first];
      for (var i = 1; i < points.length - 1; i++) {
        final a = kept.last, b = points[i], c = points[i + 1];
        final cross =
            ((b - a).dx * (c - a).dy - (b - a).dy * (c - a).dx).abs() /
            math.max(.01, (c - a).distance);
        if (cross > .06) kept.add(b);
      }
      kept.add(points.last);
      d.write('M');
      d.write(kept.map((p) => '${n(p.dx)} ${n(p.dy)}').join('L'));
      if (metric.isClosed) d.write('Z');
    }
    return d.toString();
  }

  void clip(String tag, String geometry) {
    final id = 'c${_ids++}';
    _defs.write('<clipPath id="$id"><$tag $geometry/></clipPath>');
    open('clip-path="url(#$id)"');
  }

  String? gradient(Gradient g, Rect r) {
    final id = 'g${_ids++}';
    final stops =
        g.stops ??
        [
          for (var i = 0; i < g.colors.length; i++)
            i / math.max(1, g.colors.length - 1),
        ];
    final marks = [
      for (final (i, c) in g.colors.indexed)
        '<stop offset="${n(stops[i])}" stop-color="${color(c)}" stop-opacity="${n(c.a)}"/>',
    ].join();
    switch (g) {
      case LinearGradient():
        final a = g.begin.resolve(TextDirection.ltr).withinRect(r);
        final b = g.end.resolve(TextDirection.ltr).withinRect(r);
        _defs.write(
          '<linearGradient id="$id" gradientUnits="userSpaceOnUse" x1="${n(a.dx)}" y1="${n(a.dy)}" '
          'x2="${n(b.dx)}" y2="${n(b.dy)}">$marks</linearGradient>',
        );
      case RadialGradient():
        final c = g.center.resolve(TextDirection.ltr).withinRect(r);
        _defs.write(
          '<radialGradient id="$id" gradientUnits="userSpaceOnUse" cx="${n(c.dx)}" cy="${n(c.dy)}" '
          'r="${n(g.radius * r.shortestSide)}">$marks</radialGradient>',
        );
      default:
        return null;
    }
    return 'url(#$id)';
  }

  void image(ui.Image image, Rect src, Rect dst) {
    final id = images.length;
    images.add((image, src, dst, id));
    _out.write(
      '<image ${rect(dst)} preserveAspectRatio="none" href="@IMAGE$id@"/>',
    );
  }

  void svgAsset((String, String) asset, RenderBox box, Offset offset) {
    final (name, filter) = asset;
    _out.write(
      '<svg-asset name="${esc(name)}" filter="${esc(filter)}" x="${n(offset.dx)}" y="${n(offset.dy)}" '
      'width="${n(box.size.width)}" height="${n(box.size.height)}"/>',
    );
  }

  /// One text layer per line and style; Inter keeps the same share of its
  /// height above the baseline at any size.
  void paragraph(RenderParagraph p, Offset offset) {
    final text = p.text.toPlainText();
    var start = 0;
    void visit(InlineSpan span, TextStyle inherited) {
      if (span is WidgetSpan) {
        start++;
        return;
      }
      if (span is! TextSpan) return;
      final s = inherited.merge(span.style);
      final own = span.text;
      if (own != null) {
        _run(p, offset, text, start, start + own.length, s);
        start += own.length;
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, s);
      }
    }

    visit(p.text, const TextStyle(fontSize: 14, color: Colors.black));
  }

  void _run(
    RenderParagraph p,
    Offset offset,
    String text,
    int from,
    int to,
    TextStyle s,
  ) {
    final size = p.textScaler.scale(s.fontSize ?? 14);
    final c = s.foreground?.color ?? s.color ?? Colors.black;
    if (c.a == 0) return;
    final icon = s.fontFamily?.contains('Icons') ?? false;
    final words = RegExp(r'\S+\s*').allMatches(text.substring(from, to));
    String? line;
    Rect? first;
    var end = 0.0;
    void flush() {
      final box = first;
      final content = line?.trimRight() ?? '';
      if (box == null || content.isEmpty) return;
      final x = offset.dx + box.left;
      if (icon) {
        _out.write(
          '<icon cp="${content.runes.first}" font="${esc(s.fontFamily!)}" x="${n(x)}" '
          'y="${n(offset.dy + box.top)}" size="${n(size)}" $_fillOf="${color(c)}" fill-opacity="${n(c.a)}"/>',
        );
      } else {
        final y = offset.dy + box.top + box.height * .8006;
        final bold = (s.fontWeight ?? FontWeight.w400).value >= 600;
        _out.write(
          '<text x="${n(x)}" y="${n(y)}" font-family="Inter" font-size="${n(size)}" '
          'font-weight="${bold ? 700 : 400}" ${(s.letterSpacing ?? 0) != 0 ? 'letter-spacing="${n(s.letterSpacing!)}" ' : ''}'
          '${s.decoration == TextDecoration.lineThrough ? 'text-decoration="line-through" ' : ''}'
          '$_fillOf="${color(c)}" fill-opacity="${n(c.a)}">${esc(content)}</text>',
        );
      }
    }

    for (final word in words) {
      final boxes = p.getBoxesForSelection(
        TextSelection(
          baseOffset: from + word.start,
          extentOffset: from + word.start + word[0]!.trimRight().length,
        ),
      );
      if (boxes.isEmpty) continue;
      final box = boxes.first.toRect();
      if (first == null || (box.top - first.top).abs() > 2) {
        flush();
        first = box;
        line = word[0];
      } else {
        line = '$line${word[0]}';
      }
      end = box.right;
    }
    assert(end >= 0);
    flush();
  }

  static const _fillOf = 'fill';
}

extension on Offset {
  Offset? takeFinite() => dx.isFinite && dy.isFinite ? this : null;
}

class _Canvas implements Canvas {
  final SvgScene scene;
  _Canvas(this.scene);
  @override
  int getSaveCount() => scene._groups.length + 1;
  @override
  void save() => scene.save();
  @override
  void saveLayer(Rect? bounds, Paint paint) {
    scene.save();
    if (paint.color.a < 1) {
      scene.open('opacity="${SvgScene.n(paint.color.a)}"');
    }
  }

  @override
  void restore() => scene.restore();
  @override
  void restoreToCount(int count) {
    while (getSaveCount() > count) {
      restore();
    }
  }

  void _matrix(String value) {
    if (scene._groups.isEmpty) scene.save();
    scene.open('transform="$value"');
  }

  @override
  void translate(double dx, double dy) =>
      _matrix('translate(${SvgScene.n(dx)} ${SvgScene.n(dy)})');
  @override
  void scale(double sx, [double? sy]) => _matrix(
    'scale(${sx.toStringAsFixed(4)} ${(sy ?? sx).toStringAsFixed(4)})',
  );
  @override
  void rotate(double radians) =>
      _matrix('rotate(${SvgScene.n(radians * 180 / math.pi)})');
  @override
  void transform(Float64List m) => _matrix(
    'matrix(${[m[0], m[1], m[4], m[5], m[12], m[13]].map((v) => v.toStringAsFixed(4)).join(' ')})',
  );

  @override
  void clipRect(
    Rect rect, {
    ui.ClipOp clipOp = ui.ClipOp.intersect,
    bool doAntiAlias = true,
  }) {
    if (clipOp == ui.ClipOp.intersect) {
      scene.clip('rect', SvgScene.rect(rect));
    }
  }

  @override
  void clipRRect(RRect r, {bool doAntiAlias = true}) =>
      scene.clip('rect', SvgScene.rect(r.outerRect, r.tlRadiusX));
  @override
  void clipRSuperellipse(ui.RSuperellipse r, {bool doAntiAlias = true}) =>
      scene.clip('rect', SvgScene.rect(r.outerRect, r.tlRadiusX));
  @override
  void clipPath(Path path, {bool doAntiAlias = true}) =>
      scene.clip('path', 'd="${SvgScene.path(path)}"');

  @override
  void drawRect(Rect r, Paint p) => scene.shape('rect', SvgScene.rect(r), p);
  @override
  void drawRRect(RRect r, Paint p) => scene.rrect(r, p);
  @override
  void drawRSuperellipse(ui.RSuperellipse r, Paint p) => scene.rrect(
    RRect.fromRectAndCorners(
      r.outerRect,
      topLeft: r.tlRadius,
      topRight: r.trRadius,
      bottomLeft: r.blRadius,
      bottomRight: r.brRadius,
    ),
    p,
  );
  @override
  void drawDRRect(RRect outer, RRect inner, Paint p) => scene.rrect(
    outer.deflate((outer.width - inner.width) / 4),
    Paint()
      ..color = p.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (outer.width - inner.width) / 2,
  );
  @override
  void drawCircle(Offset c, double r, Paint p) => scene.shape(
    'circle',
    'cx="${SvgScene.n(c.dx)}" cy="${SvgScene.n(c.dy)}" r="${SvgScene.n(r)}"',
    p,
  );
  @override
  void drawOval(Rect r, Paint p) =>
      scene.shape('path', 'd="${SvgScene.path(Path()..addOval(r))}"', p);
  @override
  void drawLine(Offset a, Offset b, Paint p) => scene.shape(
    'path',
    'd="M${SvgScene.n(a.dx)} ${SvgScene.n(a.dy)}L${SvgScene.n(b.dx)} ${SvgScene.n(b.dy)}"',
    Paint()
      ..color = p.color
      ..strokeWidth = p.strokeWidth
      ..strokeCap = p.strokeCap
      ..style = PaintingStyle.stroke,
  );
  @override
  void drawPath(Path path, Paint p) =>
      scene.shape('path', 'd="${SvgScene.path(path)}"', p);
  @override
  void drawArc(Rect r, double start, double sweep, bool center, Paint p) {
    if (sweep.abs() >= 2 * math.pi - .001) return drawOval(r, p);
    final path = Path();
    if (center) path.moveTo(r.center.dx, r.center.dy);
    path.arcTo(r, start, sweep, !center);
    if (center) path.close();
    drawPath(path, p);
  }

  @override
  void drawImage(ui.Image image, Offset o, Paint p) => scene.image(
    image.clone(),
    Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
    o & Size(image.width.toDouble(), image.height.toDouble()),
  );
  @override
  void drawImageRect(ui.Image image, Rect src, Rect dst, Paint p) =>
      scene.image(image.clone(), src, dst);

  /// Text of a chart has no source to read: it goes as a small picture.
  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) {
    final size = Size(paragraph.longestLine + 2, paragraph.height);
    if (size.isEmpty) return;
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(3)
      ..drawParagraph(paragraph, Offset.zero);
    final image = recorder.endRecording().toImageSync(
      (size.width * 3).ceil(),
      (size.height * 3).ceil(),
    );
    scene.image(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      offset & size,
    );
  }

  @override
  Float64List getTransform() => Matrix4.identity().storage;
  @override
  Rect getLocalClipBounds() => Rect.largest;
  @override
  Rect getDestinationClipBounds() => Rect.largest;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Context extends ClipContext implements PaintingContext {
  final SvgScene scene;
  @override
  final Canvas canvas;
  _Context(this.scene) : canvas = _Canvas(scene);
  bool _glass = false;

  @override
  Rect get estimatedBounds => Rect.largest;

  void _grouped(void Function() paint, [void Function()? open]) {
    scene.save();
    open?.call();
    paint();
    scene.restore();
  }

  @override
  void paintChild(RenderObject child, Offset offset) {
    if (child is RenderParagraph) {
      scene.paragraph(child, offset);
      // Inline widgets of the paragraph.
      child.visitChildren((c) {
        if (c.parentData case final TextParentData data
            when data.offset != null) {
          paintChild(c, data.offset! + offset);
        }
      });
      return;
    }
    if (scene._svgAssets[child] case final asset? when child is RenderBox) {
      return scene.svgAsset(asset, child, offset);
    }
    final alpha = switch (child) {
      RenderOpacity(:final opacity) => opacity,
      RenderAnimatedOpacityMixin(:final opacity) => opacity.value,
      _ => 1.0,
    };
    if (alpha == 0) return;
    // The glass is a shader: here, the flat colour it looks like at rest. The
    // wide one is the bar and the round one its "+".
    if (child is RenderBox &&
        !_glass &&
        '${child.runtimeType}'.contains('Glass')) {
      final size = child.size;
      final color = size.width > 200
          ? const Color(0xe6ffffff)
          : size.width > 40 && (size.width - size.height).abs() < 4
          ? const Color(0xffff8a3d)
          : null;
      if (color != null) {
        scene.shape(
          'rect',
          SvgScene.rect(offset & size, size.shortestSide / 2),
          Paint()..color = color,
        );
        _glass = size.width <= 200;
        _grouped(() => child.paint(this, offset));
        _glass = false;
        return;
      }
    }
    if (child is RenderDecoratedBox) {
      if (child.decoration case final BoxDecoration d
          when d.gradient != null && d.image == null) {
        final r = offset & child.size;
        final fill = scene.gradient(d.gradient!, r);
        final radius =
            d.borderRadius?.resolve(TextDirection.ltr) ?? BorderRadius.zero;
        if (fill != null) {
          return _grouped(() {
            final paint = Paint();
            if (d.shape == BoxShape.circle) {
              scene.shape(
                'circle',
                'cx="${SvgScene.n(r.center.dx)}" cy="${SvgScene.n(r.center.dy)}" r="${SvgScene.n(r.shortestSide / 2)}"',
                paint,
                fill,
              );
            } else {
              scene.rrect(radius.toRRect(r), paint, fill);
            }
            d.border?.paint(
              canvas,
              r,
              shape: d.shape,
              borderRadius: d.shape == BoxShape.circle ? null : radius,
            );
            child.child?.let((c) => paintChild(c, offset));
          });
        }
      }
    }
    _grouped(
      () => child.paint(this, offset),
      alpha < 1 ? () => scene.open('opacity="${SvgScene.n(alpha)}"') : null,
    );
  }

  @override
  void pushLayer(
    ContainerLayer childLayer,
    PaintingContextCallback painter,
    Offset offset, {
    Rect? childPaintBounds,
  }) => _grouped(
    () => painter(this, offset),
    childLayer is OpacityLayer && (childLayer.alpha ?? 255) < 255
        ? () => scene.open(
            'opacity="${SvgScene.n((childLayer.alpha ?? 255) / 255)}"',
          )
        : null,
  );

  @override
  ClipRectLayer? pushClipRect(
    bool needsCompositing,
    Offset offset,
    Rect clipRect,
    PaintingContextCallback painter, {
    Clip clipBehavior = Clip.hardEdge,
    ClipRectLayer? oldLayer,
  }) {
    _grouped(() => painter(this, offset), () {
      if (clipBehavior != Clip.none) canvas.clipRect(clipRect.shift(offset));
    });
    return null;
  }

  @override
  ClipRRectLayer? pushClipRRect(
    bool needsCompositing,
    Offset offset,
    Rect bounds,
    RRect clipRRect,
    PaintingContextCallback painter, {
    Clip clipBehavior = Clip.antiAlias,
    ClipRRectLayer? oldLayer,
  }) {
    _grouped(
      () => painter(this, offset),
      () => canvas.clipRRect(clipRRect.shift(offset)),
    );
    return null;
  }

  @override
  ClipRSuperellipseLayer? pushClipRSuperellipse(
    bool needsCompositing,
    Offset offset,
    Rect bounds,
    ui.RSuperellipse clipRSuperellipse,
    PaintingContextCallback painter, {
    Clip clipBehavior = Clip.antiAlias,
    ClipRSuperellipseLayer? oldLayer,
  }) {
    _grouped(
      () => painter(this, offset),
      () => canvas.clipRSuperellipse(clipRSuperellipse.shift(offset)),
    );
    return null;
  }

  @override
  ClipPathLayer? pushClipPath(
    bool needsCompositing,
    Offset offset,
    Rect bounds,
    Path clipPath,
    PaintingContextCallback painter, {
    Clip clipBehavior = Clip.antiAlias,
    ClipPathLayer? oldLayer,
  }) {
    _grouped(
      () => painter(this, offset),
      () => canvas.clipPath(clipPath.shift(offset)),
    );
    return null;
  }

  @override
  TransformLayer? pushTransform(
    bool needsCompositing,
    Offset offset,
    Matrix4 transform,
    PaintingContextCallback painter, {
    TransformLayer? oldLayer,
  }) {
    _grouped(() => painter(this, offset), () {
      canvas
        ..translate(offset.dx, offset.dy)
        ..transform(Float64List.fromList(transform.storage))
        ..translate(-offset.dx, -offset.dy);
    });
    return null;
  }

  @override
  ColorFilterLayer pushColorFilter(
    Offset offset,
    ColorFilter colorFilter,
    PaintingContextCallback painter, {
    ColorFilterLayer? oldLayer,
  }) {
    painter(this, offset);
    return ColorFilterLayer();
  }

  @override
  OpacityLayer pushOpacity(
    Offset offset,
    int alpha,
    PaintingContextCallback painter, {
    OpacityLayer? oldLayer,
  }) {
    _grouped(
      () => painter(this, offset),
      () => scene.open('opacity="${SvgScene.n(alpha / 255)}"'),
    );
    return OpacityLayer();
  }

  @override
  VoidCallback addCompositionCallback(CompositionCallback callback) => () {};
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

extension<T extends Object> on T {
  void let(void Function(T) f) => f(this);
}
