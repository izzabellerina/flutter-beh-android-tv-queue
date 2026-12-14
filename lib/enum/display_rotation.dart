/// การวางจอของทั้งแอป — กล่อง Android TV ส่งภาพแนวนอนเสมอ
/// ทีวีที่ติดตั้งแนวตั้งต้องหมุนภาพในแอป (หมุนซ้าย/ทวนเข็มอย่างเดียว)
enum DisplayRotation {
  landscape(quarterTurns: 0, label: 'แนวนอน'),
  portraitLeft(quarterTurns: 3, label: 'แนวตั้ง');

  final int quarterTurns;
  final String label;

  const DisplayRotation({required this.quarterTurns, required this.label});

  bool get isPortrait => this != landscape;

  /// ปุ่มกดสลับ แนวนอน ↔ แนวตั้ง
  DisplayRotation get next => isPortrait ? landscape : portraitLeft;

  /// อ่านค่าที่บันทึกไว้ — ค่าเก่า "portraitRight" (เลิกใช้แล้ว) = แนวตั้ง
  static DisplayRotation? fromName(String? name) => switch (name) {
    'portraitRight' => portraitLeft,
    _ => values.asNameMap()[name],
  };
}
