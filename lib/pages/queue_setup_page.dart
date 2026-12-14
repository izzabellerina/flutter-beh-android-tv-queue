import 'package:flutter/material.dart';
import 'package:flutter_android_tv_queue/enum/queue_mode.dart';
import 'package:flutter_android_tv_queue/controller/queue_voice_announcer.dart';
import 'package:flutter_android_tv_queue/helper/queue_setup_helper.dart';
import 'package:flutter_android_tv_queue/helper/queue_voice_helper.dart';
import 'package:flutter_android_tv_queue/helper/shared_preference_helper.dart';
import 'package:flutter_android_tv_queue/provider/common_provider.dart';
import 'package:flutter_android_tv_queue/routes/app_route_observer.dart';
import 'package:flutter_android_tv_queue/routes/router_path.dart';
import 'package:flutter_android_tv_queue/theme/app_theme.dart';
import 'package:flutter_android_tv_queue/widgets/app_version_text.dart';
import 'package:flutter_android_tv_queue/widgets/queue_slot_form.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_button.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_orientation_toggle.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_theme_toggle.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// หน้าตั้งค่าคิว — คิวเดี่ยว 1 ฟอร์ม (รูป 2), คิวคู่ 2 ฟอร์มซ้าย–ขวา (รูป 3)
class QueueSetupPage extends ConsumerStatefulWidget {
  const QueueSetupPage({super.key});

  @override
  ConsumerState<QueueSetupPage> createState() => _QueueSetupPageState();
}

class _QueueSetupPageState extends ConsumerState<QueueSetupPage>
    with QueueVoiceMixin, RouteAware {
  final _startFocus = FocusNode(debugLabel: 'start');

  /// สลับแนวจอ = ปุ่มย้ายจากแถวไปอยู่ใน Wrap — GlobalKey ย้ายทั้ง state/focus ไปด้วย
  /// (กดซ้ำต่อได้เลยจนภาพตั้งตรง)
  final _orientationKey = GlobalKey(debugLabel: 'orientation-toggle');

  /// เพิ่มทุกครั้งที่ Back กลับมาจากหน้าคิว → ฟอร์มโหลดรายชื่อใหม่
  int _refreshToken = 0;
  String? _errorText;

  /// ข้อความสถานะทั่วไป (ไม่ใช่ error) เช่น ผลทดสอบเสียง
  String? _statusText;
  QueueVoiceAnnouncer? _testAnnouncer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) routeObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _startFocus.dispose();
    _testAnnouncer?.dispose();
    super.dispose();
  }

  /// Back จากหน้าคิว — เว็บอาจเปลี่ยนหมอใน station ไปแล้ว
  @override
  void didPopNext() => setState(() => _refreshToken++);

  void _toggleVoice() {
    final notifier = ref.read(voiceEnabledProvider.notifier);
    notifier.state = !notifier.state;
  }

  /// เรียก get-voice จริงด้วยคิวตัวอย่าง — ให้คนติดตั้งเช็คลำโพง/ระดับเสียงหน้างาน
  static const _voiceLoading = 'กำลังโหลดเสียงทดสอบ…';
  static const _voicePlaying = 'กำลังเล่นเสียงทดสอบ…';

  void _testVoice() {
    final announcer = _testAnnouncer ??= _createTestAnnouncer();
    setState(() => _statusText = _voiceLoading);
    announcer.announce(
      VoiceAnnouncement(
        // ไม่ให้กันซ้ำเมื่อกดทดสอบติดกัน
        bookNo: 'test-${DateTime.now().microsecondsSinceEpoch}',
        publicQueue: 'A001',
        nameTh: 'ช่อง 1',
        nameEn: 'Channel 1',
      ),
    );
  }

  /// สถานะตามจริง: โหลด → เล่น → เสร็จ / ไม่สำเร็จ
  QueueVoiceAnnouncer _createTestAnnouncer() {
    final announcer = createVoiceAnnouncer(prefixes: () => const {});
    announcer.onError = (_) {
      if (mounted) setState(() => _statusText = 'ทดสอบเสียงไม่สำเร็จ');
    };
    announcer.announcing.addListener(() {
      if (!mounted) return;
      if (announcer.announcing.value != null) {
        setState(() => _statusText = _voicePlaying);
      } else if (_statusText == _voicePlaying) {
        setState(() => _statusText = 'เล่นเสียงทดสอบเสร็จแล้ว');
      }
    });
    return announcer;
  }

  Future<void> _start() async {
    final mode = ref.read(queueModeProvider);
    final slots = ref.read(queueSlotsProvider);

    for (var i = 0; i < slots.length; i++) {
      final error = slots[i].validate();
      if (error != null) {
        setState(() {
          _errorText = mode == QueueMode.dual
              ? 'คิวที่ ${i + 1}: $error'
              : error;
        });
        return;
      }
    }

    setState(() => _errorText = null);
    await SharedPreferenceHelper.setQueueSetup(QueueSetupHelper.current(ref));
    if (!mounted) return;
    context.push(RouterPath.queueDisplay);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mode = ref.watch(queueModeProvider);
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;

    return Scaffold(
      body: Padding(
        padding: AppTheme.overscanOf(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ห่อด้วย key คงที่ — แถวบน/ล่างเปลี่ยนชนิดตามแนวจอ แต่ฟอร์มตรงกลางต้องไม่ถูกสร้างใหม่
            // (cache รายการ/ที่เลือกในฟอร์มอยู่ครบ)
            KeyedSubtree(
              key: const ValueKey('top-bar'),
              child: _buildTopBar(theme, mode, portrait),
            ),
            SizedBox(height: portrait ? 8 : 12),
            Expanded(
              child: mode == QueueMode.single
                  ? Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: _FormCard(
                          child: QueueSlotForm(
                            index: 0,
                            autofocus: true,
                            refreshToken: _refreshToken,
                          ),
                        ),
                      ),
                    )
                  // คิวคู่: แนวนอน = ซ้าย-ขวา, แนวตั้ง = บน-ล่าง (ตรงกับจอคิว)
                  : Flex(
                      direction: portrait ? Axis.vertical : Axis.horizontal,
                      crossAxisAlignment: portrait
                          ? CrossAxisAlignment.stretch
                          : CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _FormCard(
                            child: QueueSlotForm(
                              index: 0,
                              title: 'คิวที่ 1',
                              autofocus: true,
                              refreshToken: _refreshToken,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24, height: 12),
                        Expanded(
                          child: _FormCard(
                            child: QueueSlotForm(
                              index: 1,
                              title: 'คิวที่ 2',
                              refreshToken: _refreshToken,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            SizedBox(height: portrait ? 8 : 12),
            KeyedSubtree(
              key: const ValueKey('bottom-bar'),
              child: _buildBottomBar(theme, portrait),
            ),
          ],
        ),
      ),
    );
  }

  /// Go Back อยู่บน (ไม่ใช่ล่างซ้ายตามรูป) — ไม่งั้นกดลงจากคอลัมน์ซ้าย
  /// focus จะไปโดน Go Back แทนปุ่ม "เริ่มแสดงคิว"
  /// แนวตั้งจอแคบ: ปุ่มตั้งค่าขึ้นบรรทัดที่ 2
  Widget _buildTopBar(ThemeData theme, QueueMode mode, bool portrait) {
    final voiceEnabled = ref.watch(voiceEnabledProvider);
    final heading = [
      const TvBackButton(),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          'เลือกคิว · ${mode.label}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.headlineSmall,
        ),
      ),
    ];
    final actions = [
      TvTextButton(
        icon: voiceEnabled ? Icons.volume_up : Icons.volume_off,
        text: voiceEnabled ? 'เสียง: เปิด' : 'เสียง: ปิด',
        onPressed: _toggleVoice,
      ),
      const SizedBox(width: 4),
      TvTextButton(
        icon: Icons.campaign_outlined,
        text: 'ทดสอบเสียง',
        onPressed: _testVoice,
      ),
      const SizedBox(width: 4),
      const TvThemeToggle(compact: true),
      TvOrientationToggle(key: _orientationKey, compact: true),
    ];

    if (!portrait) return Row(children: [...heading, ...actions]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: heading),
        const SizedBox(height: 4),
        // ปุ่มกว้างรวมเกินจอแคบ — ขึ้นบรรทัดใหม่ได้
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final action in actions)
              if (action is! SizedBox) action,
          ],
        ),
      ],
    );
  }

  /// แนวตั้งจอแคบ: ข้อความแยกบรรทัดบนปุ่ม — error ยาว ๆ ไม่ถูกตัด
  Widget _buildBottomBar(ThemeData theme, bool portrait) {
    final message = _buildMessage(theme);
    final start = SizedBox(
      width: 260,
      child: TvButton(
        text: 'เริ่มแสดงคิว',
        focusNode: _startFocus,
        onPressed: _start,
      ),
    );

    if (portrait) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ไม่มีข้อความ = ไม่จองบรรทัด — จอแนวตั้งคิวคู่ที่เหลือให้ฟอร์มน้อย
          if (_errorText != null || (_statusText ?? '').isNotEmpty) ...[
            message,
            const SizedBox(height: 8),
          ],
          Row(children: [const AppVersionText(), const Spacer(), start]),
        ],
      );
    }
    return Row(
      children: [
        const AppVersionText(),
        const SizedBox(width: 16),
        Expanded(child: message),
        const SizedBox(width: 16),
        start,
      ],
    );
  }

  Widget _buildMessage(ThemeData theme) {
    return _errorText == null
        ? Text(
            _statusText ?? '',
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: TvColors.of(context).mutedText,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _errorText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ],
          );
  }
}

class _FormCard extends StatelessWidget {
  final Widget child;

  const _FormCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      // scroll เผื่อจอเล็ก/ตัวใหญ่ — เลื่อน focus แล้ว Flutter เลื่อนให้เห็นเอง
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: child,
      ),
    );
  }
}
