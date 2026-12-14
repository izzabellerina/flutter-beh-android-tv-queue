import 'package:flutter/widgets.dart';

/// การเลื่อน focus ด้วยลูกศรรีโมท ตามตำแหน่งบนจออย่างเดียว
///
/// policy ปกติของ Flutter "จำทางเดิม" — ลงจาก A ไป B แล้วกดขึ้นจะกระโดดกลับ A
/// แม้ระหว่างนั้น focus ถูกย้ายด้วยโค้ด (เช่น กดถัดไปบนคีย์บอร์ด) ทำให้รีโมทไปผิดช่อง
class TvTraversalPolicy extends ReadingOrderTraversalPolicy {
  /// render object ของภาพก่อนหมุน (ลูกของ RotatedBox) — null = แอปไม่ได้หมุน
  ///
  /// แอปหมุนแนวตั้ง: `FocusNode.rect` ของ Flutter แปลงแค่ 2 มุม ได้สี่เหลี่ยมกลับด้าน
  /// การหา widget ถัดไปของ Flutter จึงเพี้ยน — ต้องหาเองจากตำแหน่งในภาพที่คนดูเห็น
  final RenderObject? Function()? rotatedFrame;

  TvTraversalPolicy({super.requestFocusCallback, this.rotatedFrame});

  @override
  bool inDirection(FocusNode currentNode, TraversalDirection direction) {
    final scope = currentNode.nearestScope;
    if (scope != null) invalidateScopeData(scope);

    final frame = rotatedFrame?.call();
    if (frame == null || !frame.attached || scope == null) {
      return super.inDirection(currentNode, direction);
    }

    final focused = scope.focusedChild;
    final candidates = [
      for (final node in scope.traversalDescendants)
        if (node != focused && node.canRequestFocus && !node.skipTraversal)
          if (_rectIn(frame, node) case final rect?) (node: node, rect: rect),
    ];
    final from = focused == null ? null : _rectIn(frame, focused);

    // ยังไม่มีอะไรถูก focus ใน scope → ตัวแรกตามที่อ่าน (บนสุด แล้วซ้ายสุด)
    final target = from == null
        ? _first(candidates)
        : _closest(direction, from, candidates);
    if (target == null) return false;

    requestFocusCallback(
      target,
      alignmentPolicy: switch (direction) {
        TraversalDirection.down || TraversalDirection.right =>
          ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        _ => ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      },
    );
    return true;
  }

  /// ตำแหน่ง [node] ในภาพก่อนหมุน (แปลงครบ 4 มุม)
  static Rect? _rectIn(RenderObject frame, FocusNode node) {
    final object = node.context?.findRenderObject();
    if (object == null || !object.attached) return null;
    final rect = MatrixUtils.transformRect(
      object.getTransformTo(frame),
      object.semanticBounds,
    );
    return rect.isEmpty ? null : rect;
  }

  static FocusNode? _first(List<({FocusNode node, Rect rect})> candidates) {
    if (candidates.isEmpty) return null;
    final sorted = [...candidates]
      ..sort((a, b) {
        final byTop = a.rect.top.compareTo(b.rect.top);
        return byTop != 0 ? byTop : a.rect.left.compareTo(b.rect.left);
      });
    return sorted.first.node;
  }

  /// แบบเดียวกับ Flutter: อยู่ไปทางนั้นจริง → เลือกตัวที่ซ้อนแนวเดียวกัน (band) ก่อน
  /// แล้วเอาตัวที่ใกล้ที่สุด; ไม่มีตัวในแนว → เอาตัวที่จุดกลางใกล้ที่สุด
  static FocusNode? _closest(
    TraversalDirection direction,
    Rect from,
    List<({FocusNode node, Rect rect})> candidates,
  ) {
    final vertical =
        direction == TraversalDirection.up ||
        direction == TraversalDirection.down;

    bool ahead(Rect r) => switch (direction) {
      TraversalDirection.down =>
        r.center.dy > from.center.dy && r.top > from.top,
      TraversalDirection.up =>
        r.center.dy < from.center.dy && r.bottom < from.bottom,
      TraversalDirection.right =>
        r.center.dx > from.center.dx && r.left > from.left,
      TraversalDirection.left =>
        r.center.dx < from.center.dx && r.right < from.right,
    };
    bool inBand(Rect r) => vertical
        ? r.left < from.right && r.right > from.left
        : r.top < from.bottom && r.bottom > from.top;
    // ระยะตามทิศ (ขอบถึงขอบ) แล้วค่อยดูความเหลื่อมด้านข้าง
    double gap(Rect r) => switch (direction) {
      TraversalDirection.down => r.top - from.bottom,
      TraversalDirection.up => from.top - r.bottom,
      TraversalDirection.right => r.left - from.right,
      TraversalDirection.left => from.left - r.right,
    };
    double side(Rect r) => vertical
        ? (r.center.dx - from.center.dx).abs()
        : (r.center.dy - from.center.dy).abs();

    final forward = candidates.where((c) => ahead(c.rect)).toList();
    if (forward.isEmpty) return null;

    final band = forward.where((c) => inBand(c.rect)).toList();
    if (band.isNotEmpty) {
      band.sort((a, b) {
        final byGap = gap(a.rect).compareTo(gap(b.rect));
        return byGap != 0 ? byGap : side(a.rect).compareTo(side(b.rect));
      });
      return band.first.node;
    }

    forward.sort(
      (a, b) => (a.rect.center - from.center).distance.compareTo(
        (b.rect.center - from.center).distance,
      ),
    );
    return forward.first.node;
  }
}
