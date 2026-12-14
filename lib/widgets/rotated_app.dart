import 'package:flutter/widgets.dart';
import 'package:flutter_android_tv_queue/enum/display_rotation.dart';
import 'package:flutter_android_tv_queue/provider/common_provider.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_traversal_policy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// หมุนทั้งแอปตามแนวจอ ([displayRotationProvider]) — ครอบที่ `MaterialApp.builder`
/// (dropdown/sheet อยู่ใต้ Navigator เดียวกัน จึงหมุนตามด้วย)
///
/// - MediaQuery ภายในสลับแกนตาม → หน้าใช้ `MediaQuery.orientationOf` เลือก layout ได้
/// - ลูกศรรีโมทเลื่อน focus ตามภาพที่คนดูเห็น ([TvTraversalPolicy.rotatedFrame])
class RotatedApp extends ConsumerStatefulWidget {
  final Widget? child;

  const RotatedApp({super.key, this.child});

  /// ใช้กับ `MaterialApp.builder`
  static Widget builder(BuildContext context, Widget? child) =>
      RotatedApp(child: child);

  @override
  ConsumerState<RotatedApp> createState() => _RotatedAppState();
}

class _RotatedAppState extends ConsumerState<RotatedApp> {
  /// ภาพก่อนหมุน — policy ใช้คิดตำแหน่ง widget แบบที่คนดูเห็น
  final _frameKey = GlobalKey();

  /// policy ตัวเดียวตลอดอายุแอป — Navigator จำ policy ตัวแรกไว้ครอบทุก route
  /// (ไม่ rebuild ตามแนวจอ) จึงต้องเช็คแนวจอตอนกดลูกศรจริง ไม่ใช่ตอนสร้าง
  late final _policy = TvTraversalPolicy(
    rotatedFrame: () => ref.read(displayRotationProvider).isPortrait
        ? _frameKey.currentContext?.findRenderObject()
        : null,
  );

  @override
  Widget build(BuildContext context) {
    final rotation = ref.watch(displayRotationProvider);

    // ครอบ RotatedBox เสมอ (แม้แนวนอน) — โครง widget ไม่เปลี่ยนตอนสลับ
    // state/focus ของหน้าเดิมจึงอยู่ครบ
    return RotatedBox(
      quarterTurns: rotation.quarterTurns,
      child: SizedBox.expand(
        key: _frameKey,
        child: MediaQuery(
          data: _rotate(MediaQuery.of(context), rotation),
          child: FocusTraversalGroup(
            policy: _policy,
            child: widget.child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }

  static MediaQueryData _rotate(MediaQueryData data, DisplayRotation rotation) {
    if (!rotation.isPortrait) return data;
    return data.copyWith(
      size: data.size.flipped,
      padding: _rotateInsets(data.padding, rotation),
      viewPadding: _rotateInsets(data.viewPadding, rotation),
      viewInsets: _rotateInsets(data.viewInsets, rotation),
    );
  }

  /// ขอบจริงของจอ → ขอบในภาพที่หมุนแล้ว
  static EdgeInsets _rotateInsets(EdgeInsets e, DisplayRotation rotation) {
    return switch (rotation) {
      // หมุนทวนเข็ม: บนของภาพ = ซ้ายของจอจริง
      DisplayRotation.portraitLeft => EdgeInsets.fromLTRB(
        e.bottom,
        e.left,
        e.top,
        e.right,
      ),
      DisplayRotation.landscape => e,
    };
  }
}
