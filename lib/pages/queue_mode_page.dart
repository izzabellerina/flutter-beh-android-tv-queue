import 'package:flutter/material.dart';
import 'package:flutter_android_tv_queue/enum/queue_mode.dart';
import 'package:flutter_android_tv_queue/helper/queue_setup_helper.dart';
import 'package:flutter_android_tv_queue/helper/session_helper.dart';
import 'package:flutter_android_tv_queue/helper/shared_preference_helper.dart';
import 'package:flutter_android_tv_queue/models/queue_slot_selection.dart';
import 'package:flutter_android_tv_queue/provider/common_provider.dart';
import 'package:flutter_android_tv_queue/routes/router_path.dart';
import 'package:flutter_android_tv_queue/theme/app_theme.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_button.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_orientation_toggle.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_theme_toggle.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_focus_frame.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// หน้าเลือกระบบคิว (รูป 1) — Back / Go Back = ออกจากระบบ
class QueueModePage extends ConsumerStatefulWidget {
  const QueueModePage({super.key});

  @override
  ConsumerState<QueueModePage> createState() => _QueueModePageState();
}

class _QueueModePageState extends ConsumerState<QueueModePage> {
  /// สลับแนวจอ = หัวข้อจัดใหม่ — GlobalKey ย้าย state/focus ของปุ่มไปด้วย (กดซ้ำต่อได้เลย)
  final _orientationKey = GlobalKey(debugLabel: 'orientation-toggle');

  final _modeFocus = {
    for (final mode in QueueMode.values)
      mode: FocusNode(debugLabel: 'mode-${mode.name}'),
  };

  @override
  void initState() {
    super.initState();
    _loadSavedSetup();
  }

  @override
  void dispose() {
    for (final node in _modeFocus.values) {
      node.dispose();
    }
    super.dispose();
  }

  /// ใช้ค่าที่เคยบันทึก (เสียง) + focus โหมดเดิม — ชุดคิวถูกล้างตอนเลือกโหมด
  Future<void> _loadSavedSetup() async {
    final saved = await SharedPreferenceHelper.getQueueSetup();
    if (!mounted) return;

    if (saved != null) QueueSetupHelper.apply(ref, saved);
    _modeFocus[ref.read(queueModeProvider)]!.requestFocus();
  }

  void _select(QueueMode mode) {
    ref.read(queueModeProvider.notifier).state = mode;

    // เข้าหน้าเลือกคิวด้วยฟอร์มว่างเสมอ — ค่าที่บันทึกไว้ (เปิดจอคิวอัตโนมัติ) ไม่ถูกลบ
    ref.read(queueSlotsProvider.notifier).state = [
      for (var i = 0; i < mode.slotCount; i++) const QueueSlotSelection(),
    ];

    context.push(RouterPath.queueSetup);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;

    final title = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('เลือกระบบคิว', style: theme.textTheme.headlineMedium),
        Text(
          'เลือกรูปแบบการแสดงคิวบนจอนี้',
          style: theme.textTheme.titleMedium?.copyWith(
            color: TvColors.of(context).mutedText,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
    final toggles = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const TvThemeToggle(),
        TvOrientationToggle(key: _orientationKey, compact: true),
      ],
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) SessionHelper.logout(context, ref);
      },
      child: Scaffold(
        body: Padding(
          padding: AppTheme.overscanOf(context),
          child: Column(
            children: [
              // ปุ่มสลับอยู่แถวเดียวกับหัวข้อ — เหลือที่ให้การ์ดตอนขยาย (focus) ไม่ทับหัวข้อ
              // แนวตั้งจอแคบ: ปุ่มขึ้นบรรทัดบนแยก ไม่ทับหัวข้อ
              if (portrait) ...[
                Align(alignment: Alignment.centerRight, child: toggles),
                title,
              ] else
                Stack(
                  alignment: Alignment.center,
                  children: [
                    title,
                    Align(alignment: Alignment.topRight, child: toggles),
                  ],
                ),
              Expanded(
                child: Center(
                  // แนวตั้ง: การ์ดซ้อนบน-ล่าง
                  child: Flex(
                    direction: portrait ? Axis.vertical : Axis.horizontal,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final mode in QueueMode.values) ...[
                        if (mode != QueueMode.values.first)
                          const SizedBox(width: 40, height: 32),
                        _ModeCard(
                          mode: mode,
                          portrait: portrait,
                          focusNode: _modeFocus[mode]!,
                          onPressed: () => _select(mode),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Align(
                alignment: Alignment.centerLeft,
                child: TvBackButton(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final QueueMode mode;

  /// แนวจอของแอป — รูปตัวอย่างจอวาดตามแนวนี้
  final bool portrait;
  final FocusNode focusNode;
  final VoidCallback onPressed;

  const _ModeCard({
    required this.mode,
    required this.portrait,
    required this.focusNode,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TvFocusFrame(
      scale: 1.06,
      borderRadius: BorderRadius.circular(26),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          focusNode: focusNode,
          onTap: onPressed,
          child: SizedBox(
            width: 300,
            // แนวตั้ง 2 การ์ดซ้อนกัน — เตี้ยลงให้พอดีจอ
            height: portrait ? 250 : 280,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ScreenPreview(mode: mode, portrait: portrait),
                const SizedBox(height: 16),
                Text(mode.label, style: theme.textTheme.headlineSmall),
                Text(
                  mode.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: TvColors.of(context).mutedText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ภาพจอทีวีจำลองตามแนวจอของโหมด แบ่งเป็น 1 หรือ 2 ช่อง
class _ScreenPreview extends StatelessWidget {
  static const _long = 130.0;
  static const _short = 76.0;

  final QueueMode mode;
  final bool portrait;

  const _ScreenPreview({required this.mode, required this.portrait});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // สูงเท่ากันทั้ง 2 การ์ด — ข้อความใต้ภาพจะได้อยู่แนวเดียวกัน
    return SizedBox(
      height: _long,
      child: Center(
        child: Container(
          width: portrait ? _short : _long,
          height: portrait ? _long : _short,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outline, width: 3),
            borderRadius: BorderRadius.circular(8),
          ),
          // คิวคู่: แนวนอน = ซ้าย-ขวา, แนวตั้ง = บน-ล่าง (ตรงกับจอคิว)
          child: Flex(
            direction: portrait ? Axis.vertical : Axis.horizontal,
            children: [
              for (var i = 0; i < mode.slotCount; i++) ...[
                if (i > 0) const SizedBox(width: 6, height: 6),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
