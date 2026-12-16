/// The application pipeline plus the free-form "where did I find it" source.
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

/// Sources that ship with the app. The user can add as many more as they like;
/// these five just save typing on the first run.
const kDefaultSources = ['LinkedIn', 'Wuzzuf', 'إيميل', 'ترشيح', 'مكان تاني'];

/// The chip that opens the free-text field, and the prefix used to store a
/// referral together with the name of the person who referred you.
const kOtherSource = 'مكان تاني';
const kReferralSource = 'ترشيح';
const kReferralPrefix = 'ترشيح - ';

bool isReferralSource(String source) =>
    source == kReferralSource || source.startsWith(kReferralPrefix);

/// "ترشيح - محمد" -> "محمد"; anything else -> ''.
String referralName(String source) =>
    source.startsWith(kReferralPrefix) ? source.substring(kReferralPrefix.length).trim() : '';

/// Builds the stored source from the picked chip plus the referral name field.
String composeSource(String base, String referrer) {
  final name = referrer.trim();
  if (base != kReferralSource || name.isEmpty) return base;
  return '$kReferralPrefix$name';
}

/// Old versions stored a source enum key instead of a name. Map those keys to
/// the labels they used to show, and keep any free-form name as it is.
const kLegacySourceKeys = {
  'linkedin': 'LinkedIn',
  'wuzzuf': 'Wuzzuf',
  'email': 'إيميل',
  'referral': 'ترشيح',
  'other': 'مكان تاني',
};

String normalizeSource(Object? raw) {
  final value = (raw as String?)?.trim() ?? '';
  if (value.isEmpty) return kDefaultSources.last;
  return kLegacySourceKeys[value.toLowerCase()] ?? value;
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

  /// Free text: one of the app's sources or a name the user typed.
  final String source;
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
    String? source,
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
        'source': source,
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
        source: normalizeSource(json['source']),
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
