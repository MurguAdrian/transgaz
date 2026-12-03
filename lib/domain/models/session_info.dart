/// Datele generale ale unei sesiuni.
class SessionInfo {
  const SessionInfo({
    required this.id,
    required this.zoneId,
    required this.zoneName,
    required this.status,
    required this.startedBy,
    this.startedAt,
    this.closedAt,
    this.closedBy,
  });

  final String id;
  final String zoneId;
  final String zoneName;

  /// 'active' sau 'closed'
  final String status;
  final String startedBy;
  final DateTime? startedAt;
  final DateTime? closedAt;
  final String? closedBy;

  bool get isActive => status == 'active';
}
