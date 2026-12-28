import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The smallest comfortable tap target, in logical pixels.
const double minTapTarget = 44;

/// Gives a small control inside [child] a larger tap area without changing the
/// layout: taps inside [area] act on the control that [target] is on.
///
/// Like Material's own tap padding, but it may cover the empty space of
/// neighbours too, so it has to wrap everything the area reaches into.
class TapTargetRegion extends SingleChildRenderObjectWidget {
  const TapTargetRegion({
    super.key,
    required this.target,
    required this.area,
    required super.child,
  });
  final GlobalKey target;

  /// The tap area for the control's bounds, both in this widget's coordinates.
  /// An area that leaves this widget is moved back inside.
  final Rect Function(Rect target) area;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderTapTargetRegion(target, area);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTapTargetRegion renderObject,
  ) => renderObject
    ..target = target
    ..area = area;
}

class RenderTapTargetRegion extends RenderProxyBox {
  RenderTapTargetRegion(this.target, this.area);
  GlobalKey target;
  Rect Function(Rect target) area;

  Rect? get _targetBounds {
    final box = target.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(this),
      Offset.zero & box.size,
    );
  }

  Rect _inside(Rect rect) => rect.translate(
    math.max(0, -rect.left) - math.max(0, rect.right - size.width),
    math.max(0, -rect.top) - math.max(0, rect.bottom - size.height),
  );

  /// The effective area, for tests.
  Rect? get tapArea {
    final bounds = _targetBounds;
    return bounds == null ? null : _inside(area(bounds));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final bounds = _targetBounds;
    if (bounds == null || !_inside(area(bounds)).contains(position)) {
      return super.hitTest(result, position: position);
    }
    final center = bounds.center;
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(center),
      position: center,
      hitTest: (result, position) => super.hitTest(result, position: center),
    );
  }
}
