import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_android_tv_queue/controller/queue_board_controller.dart';
import 'package:flutter_android_tv_queue/controller/queue_voice_announcer.dart';
import 'package:flutter_android_tv_queue/enum/queue_mode.dart';
import 'package:flutter_android_tv_queue/helper/queue_date.dart';
import 'package:flutter_android_tv_queue/helper/screen_helper.dart';
import 'package:flutter_android_tv_queue/helper/queue_voice_helper.dart';
import 'package:flutter_android_tv_queue/helper/session_helper.dart';
import 'package:flutter_android_tv_queue/models/queue_config_model.dart';
import 'package:flutter_android_tv_queue/models/queue_slot_selection.dart';
import 'package:flutter_android_tv_queue/models/response_model.dart';
import 'package:flutter_android_tv_queue/models/station_board_model.dart';
import 'package:flutter_android_tv_queue/provider/common_provider.dart';
import 'package:flutter_android_tv_queue/service/customer_service.dart';
import 'package:flutter_android_tv_queue/service/general_service.dart';
import 'package:flutter_android_tv_queue/service/queue_socket_service.dart';
import 'package:flutter_android_tv_queue/theme/app_theme.dart';
import 'package:flutter_android_tv_queue/widgets/queue_board/queue_board_view.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_orientation_toggle.dart';
import 'package:flutter_android_tv_queue/widgets/tv/tv_theme_toggle.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// หน้าจอคิว — คิวเดี่ยว (ทีวีแนวตั้ง หมุนภาพในแอป) / คิวคู่ (แนวนอน ซ้าย–ขวา)
/// Back บนรีโมท = กลับหน้าตั้งค่าคิว
class QueueDisplayPage extends ConsumerStatefulWidget {
  const QueueDisplayPage({super.key});

  @override
  ConsumerState<QueueDisplayPage> createState() => _QueueDisplayPageState();
}

class _QueueDisplayPageState extends ConsumerState<QueueDisplayPage>
    with QueueVoiceMixin {
  static const _reloginCooldown = Duration(minutes: 5);

  /// ปุ่มสลับโหมด ซ่อนไว้ (จอคนไข้) — กดรีโมทปุ่มใดก็ได้ถึงโผล่ ไม่กดต่อ 5 วิหายเอง
  static const themeButtonTimeout = Duration(seconds: 5);
  final _themeButtonFocus = FocusNode(debugLabel: 'theme-toggle');
  Timer? _themeButtonTimer;
  bool _showThemeButton = false;

  late final List<QueueSlotSelection> _slots;
  late final List<QueueBoardController> _controllers;
  late final QueueSocketService _socket;

  /// null = ปิดเสียงเรียกคิวในหน้าตั้งค่า
  QueueVoiceAnnouncer? _announcer;
  final _subscriptions = <StreamSubscription>[];
  DateTime? _lastRelogin;

  // ══════════════════════════════════════════════════════════════════════════
  // LIFECYCLE
  // ══════════════════════════════════════════════════════════════════════════

  @override
  void initState() {
    super.initState();
    ScreenHelper.setKeepScreenOn(true);

    _slots = ref.read(queueSlotsProvider);
    _socket = QueueSocketService(
      token: () => ref.read(loginProvider).token,
      connector: ref.read(socketConnectorProvider),
    );
    _controllers = [
      for (final slot in _slots)
        QueueBoardController(
          slot: slot,
          fetchStations: () => _fetchStations(slot),
          fetchBoard: _fetchBoard,
        ),
    ];

    _subscriptions
      ..add(
        _socket.callEvents.listen((event) {
          for (final controller in _controllers) {
            controller.onSocketEvent(event);
          }
          _announcer?.onSocketEvent(event);
        }),
      )
      ..add(
        _socket.reconnected.listen((_) {
          for (final controller in _controllers) {
            controller.refresh();
          }
        }),
      );

    if (ref.read(voiceEnabledProvider)) {
      _announcer = createVoiceAnnouncer(prefixes: _coveredPrefixes)..start();
    }

    _socket.start();
    for (final controller in _controllers) {
      controller.start();
    }
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _themeButtonTimer?.cancel();
    _themeButtonFocus.dispose();
    ScreenHelper.setKeepScreenOn(false);
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _socket.dispose();
    _announcer?.dispose();
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  /// ปุ่มใดก็ได้ (ยกเว้น Back) → โชว์ปุ่มสลับโหมด + นับ 5 วิใหม่ — ไม่กินปุ่ม ให้ OK/ลูกศรทำงานตามปกติ
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.goBack || key == LogicalKeyboardKey.escape) {
      return false;
    }

    _themeButtonTimer?.cancel();
    _themeButtonTimer = Timer(themeButtonTimeout, () {
      if (mounted) setState(() => _showThemeButton = false);
    });
    if (!_showThemeButton) {
      setState(() => _showThemeButton = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _themeButtonFocus.requestFocus();
      });
    }
    return false;
  }

  /// วางปุ่มแนวจอ + สลับโหมดมุมขวาบนของ [child] (แอปหมุนทั้งแอป ทีวีแนวตั้งจะอ่านตรง)
  Widget _withThemeButton(Widget child) {
    return Stack(
      children: [
        Positioned.fill(child: child),
        if (_showThemeButton)
          Positioned(
            top: 12,
            right: 28,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              elevation: 6,
              borderRadius: BorderRadius.circular(AppTheme.radius),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TvThemeToggle(focusNode: _themeButtonFocus),
                    const TvOrientationToggle(compact: true),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// ประกาศเฉพาะคิวที่จะขึ้น "กำลังตรวจ" บนจอนี้: station ที่แสดง
  /// (AUTO ROTATION = ทุก station ของ TYPE — จอจะตัดไปพร้อมเสียง; คิวคู่ = รวม 2 ชุด)
  Set<String> _coveredPrefixes() => {
    for (final controller in _controllers) ...[
      ...controller.stations.map((s) => s.prefix),
      ?controller.board?.queuePrefix,
    ],
  }..removeWhere((prefix) => prefix.isEmpty);

  // ══════════════════════════════════════════════════════════════════════════
  // DATA
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<QueueConfigModel>> _fetchStations(QueueSlotSelection slot) {
    return _withSession(() async {
      if (!mounted) throw StateError('QueueDisplayPage disposed');
      final response = await GeneralService.getAllQueueConfig(
        context,
        queueConfigTypeId: slot.type!.id,
        client: ref.read(httpClientProvider),
      );
      if (response.responseEnum != ResponseEnum.success) {
        throw Exception('getAllQueueConfig failed');
      }
      return response.data;
    });
  }

  /// get-one (ห้อง/กำลังตรวจ/prefix) → CALLING + DENIED ด้วย prefix จาก get-one
  Future<StationBoardModel> _fetchBoard(QueueConfigModel station) {
    return _withSession(() async {
      final client = ref.read(httpClientProvider);
      final date = QueueDate.today();

      if (!mounted) throw StateError('QueueDisplayPage disposed');
      final callQueue =
          await CustomerService.getOneQueueConfigCallQueueByQueueType(
            context,
            queueType: station.queueType,
            date: date,
            client: client,
          );
      if (callQueue.responseEnum != ResponseEnum.success) {
        throw Exception('getOneQueueConfigCallQueueByQueueType failed');
      }

      final prefix = callQueue.data.prefix.isNotEmpty
          ? callQueue.data.prefix
          : station.prefix;

      if (!mounted) throw StateError('QueueDisplayPage disposed');
      final lists = await Future.wait([
        for (final status in const ['CALLING', 'DENIED'])
          CustomerService.getAllAppointmentBookedDateByQueue(
            context,
            bookedDate: date,
            queuePrefix: prefix,
            callQueueStatus: status,
            client: client,
          ),
      ]);
      if (lists.any((r) => r.responseEnum != ResponseEnum.success)) {
        throw Exception('getAllAppointmentBookedDateByQueue failed');
      }

      return StationBoardModel(
        station: station,
        callQueue: callQueue.data,
        waiting: StationBoardModel.oldestFirst(lists[0].data),
        counter: StationBoardModel.oldestFirst(lists[1].data),
      );
    });
  }

  /// token ใกล้หมด → login ใหม่ก่อน; เรียกไม่สำเร็จ → login ใหม่แล้วลองอีกครั้ง
  /// (ไม่เกิน 1 ครั้งทุก 5 นาที — กันยิง login รัว ๆ ตอนเน็ตล่ม)
  Future<T> _withSession<T>(Future<T> Function() request) async {
    if (SessionHelper.tokenExpiringSoon(ref.read(loginProvider))) {
      await _relogin();
    }
    try {
      return await request();
    } catch (_) {
      if (await _relogin()) return request();
      rethrow;
    }
  }

  Future<bool> _relogin() async {
    final now = DateTime.now();
    final last = _lastRelogin;
    if (last != null && now.difference(last) < _reloginCooldown) return false;
    _lastRelogin = now;

    final ok = await SessionHelper.relogin(ref);
    if (ok && mounted) _socket.reconnectNow();
    return ok;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(queueModeProvider);
    // แอปหมุนทั้งแอปแล้ว (RotatedApp) — หน้านี้แค่จัด layout ตามแนวจอ
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;

    final Widget content;
    if (mode == QueueMode.dual) {
      // แนวนอน = ซ้าย-ขวา, แนวตั้ง = บน-ล่าง
      content = _withThemeButton(
        Flex(
          direction: portrait ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < _controllers.length; i++) ...[
              if (i > 0)
                ColoredBox(
                  color: Theme.of(context).colorScheme.outline,
                  child: const SizedBox(width: 2, height: 2),
                ),
              Expanded(
                child: QueueBoardView(
                  controller: _controllers[i],
                  doctor: _slots[i].doctor,
                  announcing: _announcer?.announcing,
                  compact: _slots[i].doctor != null,
                ),
              ),
            ],
          ],
        ),
      );
    } else {
      content = _withThemeButton(
        QueueBoardView(
          controller: _controllers.first,
          doctor: _slots.first.doctor,
          announcing: _announcer?.announcing,
          // แนวตั้งจอสูง — มีที่ให้คิวรอเพิ่ม 1 แถว
          waitingRows: portrait ? 3 : 2,
        ),
      );
    }

    // เต็มจอ ไม่เว้นขอบ overscan — ทีวีต้องตั้งโหมดภาพเป็น Just Scan/พอดีจอ
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: content),
          Positioned(
            top: 12,
            right: 12,
            child: _ConnectionDot(status: _socket.status),
          ),
        ],
      ),
    );
  }
}

/// จุดเล็กมุมจอบอกสถานะ socket — เขียว = realtime, เหลือง = กำลังต่อ, แดง = หลุด (ยัง refresh ทุก 60 วิ)
class _ConnectionDot extends StatelessWidget {
  final ValueNotifier<SocketStatus> status;

  const _ConnectionDot({required this.status});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: status,
      builder: (context, value, _) => Container(
        key: ValueKey('socket-${value.name}'),
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: switch (value) {
            SocketStatus.connected => const Color(0xff2ecc71),
            SocketStatus.connecting => const Color(0xfff5b041),
            SocketStatus.disconnected => const Color(0xffe74c3c),
          },
        ),
      ),
    );
  }
}
