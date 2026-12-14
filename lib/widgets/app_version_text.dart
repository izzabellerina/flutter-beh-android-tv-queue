import 'package:flutter/material.dart';
import 'package:flutter_android_tv_queue/provider/common_provider.dart';
import 'package:flutter_android_tv_queue/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "v1.0.1" ตัวเล็กสีจาง — ให้คนติดตั้งเช็คว่าทีวีลงแอปตัวไหน
/// ยังโหลดไม่เสร็จ / อ่านไม่ได้ → ไม่แสดง
class AppVersionText extends ConsumerWidget {
  const AppVersionText({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider).value ?? '';
    if (version.isEmpty) return const SizedBox.shrink();

    return Text(
      'v$version',
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: TvColors.of(context).mutedText),
    );
  }
}
