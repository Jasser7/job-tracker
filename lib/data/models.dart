/// The application pipeline. Order matters: it is the order of the stepper.
library;

enum AppStatus { applied, responded, interview, offer, rejected }

extension AppStatusX on AppStatus {
  String get label => switch (this) {
        AppStatus.applied => 'اتقدمت',
        AppStatus.responded => 'اتردّ عليّ',
        AppStatus.interview => 'مقابلة',
        AppStatus.offer => 'عرض شغل',
        AppStatus.rejected => 'رفض',
      };

  /// A reply of any kind, which is what the response rate counts.
  bool get isResponse => this != AppStatus.applied;

  /// Still moving forward: no rejection and no final offer.
  bool get isActive => this != AppStatus.rejected && this != AppStatus.offer;

  static AppStatus fromKey(String? key) =>
      AppStatus.values.firstWhere((value) => value.name == key, orElse: () => AppStatus.applied);
}

enum Source { linkedin, wuzzuf, email, referral, other }

extension SourceX on Source {
  String get label => switch (this) {
        Source.linkedin => 'LinkedIn',
        Source.wuzzuf => 'Wuzzuf',
        Source.email => 'إيميل',
        Source.referral => 'ترشيح',
        Source.other => 'مكان تاني',
      };

  static Source fromKey(String? key) =>
      Source.values.firstWhere((value) => value.name == key, orElse: () => Source.other);
}

class JobApplication {
  const JobApplication({
    required this.id,
    required this.company,
    required this.role,
    required this.source,
    required this.appliedAt,
    required this.status,
    required this.followUpAt,
    this.notes = '',
    this.history = const [],
  });

  final String id;
  final String company;
  final String role;
  final Source source;
  final DateTime appliedAt;
  final AppStatus status;

  /// The day the user should chase a reply. Null once the application is
  /// closed (offer or rejection).
  final DateTime? followUpAt;
  final String notes;

  /// Every status change with the day it happened, oldest first.
  final List<StatusChange> history;

  bool get isOpen => status.isActive;

  JobApplication copyWith({
    String? company,
    String? role,
    Source? source,
    DateTime? appliedAt,
    AppStatus? status,
    DateTime? followUpAt,
    bool clearFollowUp = false,
    String? notes,
    List<StatusChange>? history,
  }) =>
      JobApplication(
        id: id,
        company: company ?? this.company,
        role: role ?? this.role,
        source: source ?? this.source,
        appliedAt: appliedAt ?? this.appliedAt,
        status: status ?? this.status,
        followUpAt: clearFollowUp ? null : (followUpAt ?? this.followUpAt),
        notes: notes ?? this.notes,
        history: history ?? this.history,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'company': company,
        'role': role,
        'source': source.name,
        'appliedAt': appliedAt.toIso8601String(),
        'status': status.name,
        'followUpAt': followUpAt?.toIso8601String(),
        'notes': notes,
        'history': history.map((item) => item.toJson()).toList(),
      };

  static JobApplication fromJson(Map<String, dynamic> json) => JobApplication(
        id: json['id'] as String,
        company: json['company'] as String,
        role: json['role'] as String,
        source: SourceX.fromKey(json['source'] as String?),
        appliedAt: DateTime.parse(json['appliedAt'] as String),
        status: AppStatusX.fromKey(json['status'] as String?),
        followUpAt: json['followUpAt'] == null ? null : DateTime.parse(json['followUpAt'] as String),
        notes: json['notes'] as String? ?? '',
        history: (json['history'] as List<dynamic>? ?? [])
            .map((item) => StatusChange.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
}

class StatusChange {
  const StatusChange({required this.status, required this.at});

  final AppStatus status;
  final DateTime at;

  Map<String, dynamic> toJson() => {'status': status.name, 'at': at.toIso8601String()};

  static StatusChange fromJson(Map<String, dynamic> json) => StatusChange(
        status: AppStatusX.fromKey(json['status'] as String?),
        at: DateTime.parse(json['at'] as String),
      );
}
