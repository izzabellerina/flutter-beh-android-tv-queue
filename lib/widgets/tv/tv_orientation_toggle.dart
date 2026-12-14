import 'package:flutter/material.dart';
import 'package:flutter_android_tv_queue/enum/display_rotation.dart';
import 'package:flutter_android_tv_queue/helper/shared_preference_helper.dart';
import 'package:flutter_android_tv_queue/provider/common_provider.dart';
import 'package:flutter_android_tv_queue/theme/app_theme.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_button.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_focus_frame.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// ปุ่มแนวจอ — กดสลับ แนวนอน ↔ แนวตั้ง (หมุนซ้าย)
/// ทั้งแอปหมุนทันที, บันทึกไว้ใช้ตอนเปิดแอปครั้งถัดไป
class TvOrientationToggle extends ConsumerWidget {
  final FocusNode? focusNode;

  /// ไอคอนอย่างเดียว — หน้าที่แถวบนเต็ม (หน้าเลือกคิว, ปุ่มลอยบนจอคิว)
  final bool compact;

  const TvOrientationToggle({super.key, this.focusNode, this.compact = false});

  static Future<void> toggle(WidgetRef ref) async {
    final notifier = ref.read(displayRotationProvider.notifier);
    final next = notifier.state.next;
    notifier.state = next;
    await SharedPreferenceHelper.setDisplayRotation(next);
  }

  static IconData iconOf(DisplayRotation rotation) => rotation.isPortrait
      ? Icons.stay_current_portrait
      : Icons.stay_current_landscape;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rotation = ref.watch(displayRotationProvider);
    final icon = iconOf(rotation);
    final label = rotation.label;

    if (compact) {
      return TvFocusFrame(
        child: IconButton(
          focusNode: focusNode,
          tooltip: label,
          onPressed: () => toggle(ref),
          icon: Icon(icon, size: 26),
          color: Theme.of(context).colorScheme.onSurface,
          style: IconButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
          ),
        ),
      );
    }

    return TvTextButton(
      focusNode: focusNode,
      icon: icon,
      text: label,
      onPressed: () => toggle(ref),
    );
  }
}
