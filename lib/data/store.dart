import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/dates.dart';
import '../core/stats.dart';
import 'models.dart';

/// Everything the app remembers, in memory and on the device.
///
/// The whole list is one JSON blob in shared_preferences: it keeps the app
/// offline-first with no backend, and the list is small enough that rewriting
/// it on every change costs nothing. The user's source list sits next to it.
class AppStore extends ChangeNotifier {
  AppStore({this.storageKey = 'job_tracker.applications.v1'});

  final String storageKey;
  final List<JobApplication> _items = [];
  List<String> _sources = [...kDefaultSources];
  bool _loaded = false;
  bool _dark = false;
  DateTime _today = dayOnly(DateTime.now());

  List<JobApplication> get items => List.unmodifiable(_items);

  /// The default sources first, then every source the user added, in the order
  /// they added them. A source stays here even when no application uses it.
  List<String> get sources => List.unmodifiable(_sources);
  bool get loaded => _loaded;
  bool get dark => _dark;
  DateTime get today => _today;

  static const followUpGap = Duration(days: 7);

  String get _sourcesKey => '$storageKey.sources';

  Future<void> load({DateTime? now}) async {
    _today = dayOnly(now ?? DateTime.now());
    final prefs = await SharedPreferences.getInstance();
    _dark = prefs.getBool('$storageKey.dark') ?? false;
    final raw = prefs.getString(storageKey);
    _items
      ..clear()
      ..addAll(decode(raw));
    final storedSources = prefs.getStringList(_sourcesKey);
    _sources = _mergeSources(storedSources ?? kDefaultSources);
    // An application may name a source that predates the stored list.
    for (final item in _items) {
      _rememberSource(item.source, notify: false);
    }
    _loaded = true;
    notifyListeners();
  }

  /// Defaults first and deduplicated, then whatever else was stored.
  static List<String> _mergeSources(List<String> stored) {
    final merged = <String>[];
    for (final name in [...kDefaultSources, ...stored]) {
      final clean = name.trim();
      if (clean.isEmpty) continue;
      if (merged.any((existing) => existing.toLowerCase() == clean.toLowerCase())) continue;
      merged.add(clean);
    }
    return merged;
  }

  /// Parses stored JSON, tolerating a missing or corrupt payload.
  static List<JobApplication> decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final parsed = jsonDecode(raw);
      if (parsed is! List) return [];
      return parsed
          .whereType<Map<String, dynamic>>()
          .map(JobApplication.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(_items.map((item) => item.toJson()).toList()));
    notifyListeners();
  }

  Future<void> _saveSources() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_sourcesKey, _sources);
  }

  void _rememberSource(String name, {bool notify = true}) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    if (_sources.any((existing) => existing.toLowerCase() == clean.toLowerCase())) return;
    _sources.add(clean);
    if (notify) notifyListeners();
  }

  /// Adds a source the user typed. Returns the stored name, which is the
  /// existing one when the name is already in the list (matched ignoring case
  /// and surrounding spaces), or null when the name is empty.
  Future<String?> addSource(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return null;
    final existing = _sources.where((source) => source.toLowerCase() == clean.toLowerCase());
    if (existing.isNotEmpty) return existing.first;
    _sources.add(clean);
    await _saveSources();
    notifyListeners();
    return clean;
  }

  Future<void> setDark(bool value) async {
    _dark = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$storageKey.dark', value);
    notifyListeners();
  }

  /// Adds a new application. The first follow-up lands [followUpGap] after the
  /// application date, or null when the application is already closed. A source
  /// typed on the form joins the source list.
  Future<JobApplication> add({
    required String company,
    required String role,
    required String source,
    required DateTime appliedAt,
    required AppStatus status,
    String notes = '',
    DateTime? followUpAt,
  }) async {
    final sourceName = await addSource(source) ?? kDefaultSources.last;
    final item = JobApplication(
      id: 'app-${DateTime.now().microsecondsSinceEpoch}',
      company: company.trim(),
      role: role.trim(),
      source: sourceName,
      appliedAt: dayOnly(appliedAt),
      status: status,
      followUpAt: status.isActive ? dayOnly(followUpAt ?? appliedAt.add(followUpGap)) : null,
      notes: notes.trim(),
      history: [StatusChange(status: status, at: dayOnly(DateTime.now()))],
    );
    _items.insert(0, item);
    await _save();
    return item;
  }

  Future<void> update(JobApplication item) async {
    final index = _items.indexWhere((existing) => existing.id == item.id);
    if (index == -1) return;
    _rememberSource(item.source, notify: false);
    await _saveSources();
    _items[index] = item.copyWith(source: item.source.trim().isEmpty ? kDefaultSources.last : item.source.trim());
    await _save();
  }

  /// Moves an application to [status], stamping the change in its history.
  /// Closed statuses (offer, rejection) clear the follow-up; reopening sets one
  /// a week out so the application does not go quiet.
  Future<void> setStatus(String id, AppStatus status, {DateTime? now}) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    final item = _items[index];
    if (item.status == status) return;
    final stamp = dayOnly(now ?? DateTime.now());
    _items[index] = item.copyWith(
      status: status,
      clearFollowUp: !status.isActive,
      followUpAt: status.isActive ? stamp.add(followUpGap) : null,
      history: [...item.history, StatusChange(status: status, at: stamp)],
    );
    await _save();
  }

  /// "I chased them today": pushes the follow-up a week out.
  Future<void> snoozeFollowUp(String id, {DateTime? now}) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    final stamp = dayOnly(now ?? DateTime.now());
    _items[index] = _items[index].copyWith(followUpAt: stamp.add(followUpGap));
    await _save();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((item) => item.id == id);
    await _save();
  }

  /// Follow-ups that are due today or already late, most overdue first.
  List<JobApplication> dueFollowUps({DateTime? now}) {
    final reference = dayOnly(now ?? _today);
    final due = _items
        .where((item) => item.followUpAt != null && !dayOnly(item.followUpAt!).isAfter(reference))
        .toList()
      ..sort((a, b) => a.followUpAt!.compareTo(b.followUpAt!));
    return due;
  }

  List<JobApplication> byStatus(AppStatus? status) {
    if (status == null) return items;
    return _items.where((item) => item.status == status).toList();
  }

  List<JobApplication> search(String query) {
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return items;
    return _items
        .where((item) =>
            item.company.toLowerCase().contains(text) || item.role.toLowerCase().contains(text))
        .toList();
  }

  Stats get stats => Stats.from(_items, _today);

  /// Test and demo helper: fill the store without touching the device.
  @visibleForTesting
  void seed(List<JobApplication> items, {bool dark = false, List<String>? sources}) {
    _items
      ..clear()
      ..addAll(items);
    _sources = _mergeSources(sources ?? [...kDefaultSources, ...items.map((item) => item.source)]);
    _dark = dark;
    _loaded = true;
    notifyListeners();
  }
}
