class AdminReport {
  const AdminReport({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.status,
    this.details,
    this.resolution,
    this.reporterName = '',
    this.createdAt,
  });

  final String id;
  final String targetType;
  final String targetId;
  final String reason;
  final String status;
  final String? details;
  final String? resolution;
  final String reporterName;
  final DateTime? createdAt;

  bool get isOpen => status == 'OPEN';

  factory AdminReport.fromJson(Map<String, dynamic> json) {
    final reporter = json['reporter'];
    return AdminReport(
      id: '${json['id'] ?? ''}',
      targetType: '${json['targetType'] ?? ''}',
      targetId: '${json['targetId'] ?? ''}',
      reason: '${json['reason'] ?? ''}',
      status: '${json['status'] ?? 'OPEN'}',
      details: json['details']?.toString(),
      resolution: json['resolution']?.toString(),
      reporterName: reporter is Map ? '${reporter['displayName'] ?? ''}' : '',
      createdAt: DateTime.tryParse('${json['createdAt']}'),
    );
  }
}

class AdminUserRow {
  const AdminUserRow({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    this.suspendedAt,
    this.suspendedUntil,
    this.suspensionReason,
  });

  final String id;
  final String email;
  final String displayName;
  final String role;
  final DateTime? suspendedAt;
  final DateTime? suspendedUntil;
  final String? suspensionReason;

  bool get isSuspended => suspendedAt != null;

  factory AdminUserRow.fromJson(Map<String, dynamic> json) {
    return AdminUserRow(
      id: '${json['id'] ?? ''}',
      email: '${json['email'] ?? ''}',
      displayName: '${json['displayName'] ?? ''}',
      role: '${json['role'] ?? 'USER'}',
      suspendedAt: DateTime.tryParse('${json['suspendedAt']}'),
      suspendedUntil: DateTime.tryParse('${json['suspendedUntil']}'),
      suspensionReason: json['suspensionReason']?.toString(),
    );
  }
}

class AdminAuditEntry {
  const AdminAuditEntry({
    required this.id,
    required this.action,
    this.actorId,
    this.targetType,
    this.targetId,
    this.createdAt,
  });

  final String id;
  final String action;
  final String? actorId;
  final String? targetType;
  final String? targetId;
  final DateTime? createdAt;

  factory AdminAuditEntry.fromJson(Map<String, dynamic> json) {
    return AdminAuditEntry(
      id: '${json['id'] ?? ''}',
      action: '${json['action'] ?? ''}',
      actorId: json['actorId']?.toString(),
      targetType: json['targetType']?.toString(),
      targetId: json['targetId']?.toString(),
      createdAt: DateTime.tryParse('${json['createdAt']}'),
    );
  }
}
