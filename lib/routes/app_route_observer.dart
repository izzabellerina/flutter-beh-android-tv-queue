import 'package:flutter/widgets.dart';

/// แจ้งหน้าที่ถูกเปิดทับแล้วปิดกลับมา (RouteAware.didPopNext) — เช่น Back จากหน้าคิว
/// เฉพาะ PageRoute: dropdown (showGeneralDialog) เปิด/ปิดไม่นับ
final routeObserver = RouteObserver<PageRoute<dynamic>>();
