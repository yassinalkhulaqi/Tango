enum DeviceKind { phone, tablet, laptop, desktop, browser }

class DeviceSession {
  const DeviceSession({
    required this.id,
    required this.name,
    required this.kind,
    required this.lastActive,
    this.current = false,
    this.location,
  });

  final String id;
  final String name;
  final DeviceKind kind;
  final String lastActive;
  final bool current;
  final String? location;

  DeviceSession copyWith({
    String? name,
    String? lastActive,
    bool? current,
    String? location,
  }) {
    return DeviceSession(
      id: id,
      name: name ?? this.name,
      kind: kind,
      lastActive: lastActive ?? this.lastActive,
      current: current ?? this.current,
      location: location ?? this.location,
    );
  }
}
