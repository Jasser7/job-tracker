import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../data/models.dart';
import '../../data/store.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.store,
    this.existing,
    this.openSourceDialogOnStart = false,
  });

  final AppStore store;
  final JobApplication? existing;

  /// Used by the screenshot entrypoint to show the "new source" dialog on the
  /// first frame; never set by the app itself.
  final bool openSourceDialogOnStart;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _company;
  late final TextEditingController _role;
  late final TextEditingController _notes;
  late String _source;
  final TextEditingController _referrer = TextEditingController();
  late AppStatus _status;
  late DateTime _appliedAt;
  DateTime? _followUpAt;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  /// The referral name joins the source, so "ترشيح" becomes "ترشيح - محمد".
  String get _effectiveSource => composeSource(_source, _referrer.text);

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _company = TextEditingController(text: existing?.company ?? '');
    _role = TextEditingController(text: existing?.role ?? '');
    _notes = TextEditingController(text: existing?.notes ?? '');
    _source = existing?.source ?? widget.store.sources.first;
    if (existing != null) _referrer.text = referralName(existing.source);
    _status = existing?.status ?? AppStatus.applied;
    _appliedAt = existing?.appliedAt ?? widget.store.today;
    _followUpAt = existing != null
        ? existing.followUpAt
        : widget.store.today.add(AppStore.followUpGap);
    if (widget.openSourceDialogOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _addSource());
    }
  }

  @override
  void dispose() {
    _company.dispose();
    _role.dispose();
    _notes.dispose();
    _referrer.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool followUp}) async {
    final initial = followUp ? (_followUpAt ?? widget.store.today) : _appliedAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: followUp ? 'يوم المتابعة' : 'يوم التقديم',
      cancelText: 'إلغاء',
      confirmText: 'تمام',
    );
    if (picked == null) return;
    setState(() {
      if (followUp) {
        _followUpAt = picked;
      } else {
        _appliedAt = picked;
        if (!_isEdit) _followUpAt = picked.add(AppStore.followUpGap);
      }
    });
  }

  /// Asks for a new source name and selects it, so a source the user invents is
  /// usable straight away and is remembered for next time.
  Future<void> _addSource() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('مصدر جديد', style: TextStyle(fontFamily: 'PlexArabic')),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          style: const TextStyle(fontFamily: 'PlexArabic'),
          decoration: const InputDecoration(hintText: 'مثال: موقع الشركة، فيسبوك، معرض توظيف'),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'PlexArabic')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('ضيف',
                style: TextStyle(fontFamily: 'PlexArabic', fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    final stored = await widget.store.addSource(name);
    if (stored == null || !mounted) return;
    setState(() => _source = stored);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final existing = widget.existing;
    if (existing == null) {
      await widget.store.add(
        company: _company.text,
        role: _role.text,
        source: _effectiveSource,
        appliedAt: _appliedAt,
        status: _status,
        notes: _notes.text,
        followUpAt: _followUpAt,
      );
    } else {
      var updated = existing.copyWith(
        company: _company.text.trim(),
        role: _role.text.trim(),
        source: _effectiveSource,
        appliedAt: _appliedAt,
        notes: _notes.text.trim(),
        followUpAt: _followUpAt,
        clearFollowUp: _followUpAt == null,
      );
      if (_status != existing.status) {
        updated = updated.copyWith(
          status: _status,
          clearFollowUp: !_status.isActive,
          followUpAt: _status.isActive ? _followUpAt : null,
          history: [...existing.history, StatusChange(status: _status, at: widget.store.today)],
        );
      }
      await widget.store.update(updated);
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'تعديل التقديم' : 'تقديم جديد',
            style: Theme.of(context).textTheme.titleLarge),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _label('الشركة'),
            TextFormField(
              controller: _company,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(hintText: 'مثال: شركة فاليو'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'اكتب اسم الشركة' : null,
            ),
            const SizedBox(height: 16),
            _label('الوظيفة'),
            TextFormField(
              controller: _role,
              decoration: const InputDecoration(hintText: 'مثال: مطور Flutter'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'اكتب اسم الوظيفة' : null,
            ),
            const SizedBox(height: 16),
            _label('جبتها منين'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...widget.store.sources.map((source) {
                final selected = _source == source;
                return ChoiceChip(
                  label: Text(source,
                      style: TextStyle(
                        fontFamily: 'PlexArabic',
                        fontSize: 12.5,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                        color: selected
                            ? Colors.white
                            : (dark ? const Color(0xFFF2F5F8) : const Color(0xFF12181F)),
                      )),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: const Color(0xFF1D4ED8),
                  backgroundColor: dark ? const Color(0xFF1A212A) : Colors.white,
                  side: BorderSide(color: dark ? const Color(0xFF2A333E) : const Color(0xFFE2E7EC)),
                  onSelected: (_) {
                    if (source == kOtherSource && !selected) {
                      _addSource();
                      return;
                    }
                    setState(() {
                      _source = source;
                      if (isReferralSource(source)) _referrer.text = referralName(source);
                    });
                  },
                );
                }),
              ],
            ),
            if (isReferralSource(_source)) ...[
              const SizedBox(height: 16),
              _label('اسم اللي رشّحك'),
              TextField(
                controller: _referrer,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(hintText: 'مثال: محمد'),
              ),
            ],
            const SizedBox(height: 16),
            _label('الحالة'),
            DropdownButtonFormField<AppStatus>(
              initialValue: _status,
              items: AppStatus.values
                  .map((status) => DropdownMenuItem(value: status, child: Text(status.label)))
                  .toList(),
              onChanged: (value) => setState(() {
                _status = value ?? _status;
                if (!_status.isActive) _followUpAt = null;
              }),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _dateTile('يوم التقديم', _appliedAt, () => _pickDate(followUp: false))),
                const SizedBox(width: 12),
                Expanded(
                  child: _status.isActive
                      ? _dateTile('المتابعة', _followUpAt, () => _pickDate(followUp: true),
                          onClear: () => setState(() => _followUpAt = null))
                      : _closedTile(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _label('ملاحظات'),
            TextFormField(
              controller: _notes,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'اسم الـHR، رقم التواصل، أي تفاصيل…'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_isEdit ? 'احفظ التعديل' : 'أضف التقديم'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 7, top: 2),
        child: Text(text, style: Theme.of(context).textTheme.bodySmall),
      );

  Widget _dateTile(String label, DateTime? value, VoidCallback onTap, {VoidCallback? onClear}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1A212A) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: dark ? const Color(0xFF2A333E) : const Color(0xFFE2E7EC)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const Spacer(),
                if (onClear != null && value != null)
                  InkWell(
                    onTap: onClear,
                    child: Icon(Icons.close_rounded, size: 14, color: Theme.of(context).hintColor),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(value == null ? 'مفيش' : arabicDate(value),
                style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }

  Widget _closedTile() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1A212A) : const Color(0xFFF4F6F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: dark ? const Color(0xFF2A333E) : const Color(0xFFE2E7EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('المتابعة', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text('مقفولة', style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
