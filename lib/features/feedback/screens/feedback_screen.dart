import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../assistant/services/ai_service.dart';
import '../../auth/providers/user_profile_provider.dart';
import '../../auth/services/auth_service.dart';
import '../../settings/providers/settings_provider.dart';
import '../../tours/app_release_registry.dart';
import '../services/feedback_service.dart';

class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  final _emailController = TextEditingController();

  String _selectedType = 'bug';
  bool _isSubmitting = false;
  bool _loadingMyReports = false;
  List<FeedbackReport> _myReports = const [];

  // Admin inbox state (only active for creator account)
  bool _isAdmin = false;
  TabController? _tabController;
  bool _loadingAdmin = false;
  bool _summarizingAdmin = false;
  List<FeedbackReport> _allReports = const [];
  String _adminFilter = 'all';

  @override
  void initState() {
    super.initState();
    _isAdmin = FeedbackService.isCurrentUserAdmin();
    if (_isAdmin) {
      _tabController = TabController(length: 2, vsync: this);
    }
    final user = AuthService.currentUser;
    if (user?.email != null) {
      _emailController.text = user!.email!;
    }
    _loadReports();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _titleController.dispose();
    _messageController.dispose();
    _emailController.dispose();
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _loadReports() async {
    final user = AuthService.currentUser;
    if (user != null) {
      if (mounted) setState(() => _loadingMyReports = true);
      try {
        final mine = await FeedbackService.fetchMyReports(user.uid);
        if (mounted) setState(() => _myReports = mine);
      } catch (_) {
      } finally {
        if (mounted) setState(() => _loadingMyReports = false);
      }
    }
    if (_isAdmin) {
      if (mounted) setState(() => _loadingAdmin = true);
      try {
        final all = await FeedbackService.fetchAllReportsForAdmin();
        if (mounted) setState(() => _allReports = all);
      } catch (_) {
      } finally {
        if (mounted) setState(() => _loadingAdmin = false);
      }
    }
  }

  Future<void> _submit() async {
    final isAr = context.isArabic;
    final title = _titleController.text.trim();
    final msg = _messageController.text.trim();

    if (title.length < 2) {
      SiyaqToast.show(
        context,
        isAr ? 'اكتب عنواناً مختصراً (حرفان على الأقل)' : 'Please enter a short title',
        type: SiyaqToastType.warning,
      );
      return;
    }
    if (msg.length < 5) {
      SiyaqToast.show(
        context,
        isAr ? 'اكتب تفاصيل أكثر (5 أحرف على الأقل)' : 'Please share a bit more detail',
        type: SiyaqToastType.warning,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final profile = ref.read(userProfileProvider);
      final settings = ref.read(settingsProvider);
      await FeedbackService.submitReport(
        type: _selectedType,
        title: title,
        message: msg,
        contactEmail: _emailController.text.trim(),
        displayName: profile.displayName,
        locale: settings.languageCode,
        themeMode: settings.themeMode,
      );
      if (!mounted) return;
      _titleController.clear();
      _messageController.clear();
      SiyaqToast.show(
        context,
        isAr
            ? 'وصلت رسالتك للمطور بنجاح! شكراً لمساهمتك في تطوير ميقاف ✨'
            : 'Sent to the developer! Thank you for helping improve Meeqaf ✨',
        type: SiyaqToastType.success,
      );
      await _loadReports();
    } catch (e) {
      if (!mounted) return;
      SiyaqToast.show(
        context,
        isAr
            ? 'تعذر إرسال الرسالة حالياً. تحقق من اتصالك وحاول مجدداً.'
            : 'Could not send right now. Check your connection and try again.',
        type: SiyaqToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _typeLabel(String type, bool isAr) {
    switch (type) {
      case 'bug':
        return isAr ? 'بلاغ عن مشكلة' : 'Bug Report';
      case 'feature':
        return isAr ? 'اقتراح ميزة' : 'Feature Idea';
      case 'improvement':
        return isAr ? 'تحسين' : 'Improvement';
      default:
        return isAr ? 'أخرى' : 'Other';
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'bug':
        return Icons.bug_report_rounded;
      case 'feature':
        return Icons.lightbulb_outline_rounded;
      case 'improvement':
        return Icons.auto_fix_high_rounded;
      default:
        return Icons.chat_bubble_outline_rounded;
    }
  }

  Color _typeColor(String type, bool isDark) {
    switch (type) {
      case 'bug':
        return const Color(0xFFEF4444);
      case 'feature':
        return isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
      case 'improvement':
        return isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);
      default:
        return isDark ? Colors.lightBlueAccent : const Color(0xFF0284C7);
    }
  }

  String _statusLabel(String status, bool isAr) {
    switch (status) {
      case 'reviewed':
        return isAr ? 'قيد المراجعة' : 'Reviewed';
      case 'resolved':
        return isAr ? 'تم الحل' : 'Resolved';
      case 'closed':
        return isAr ? 'مغلق' : 'Closed';
      default:
        return isAr ? 'جديد' : 'New';
    }
  }

  Color _statusColor(String status, bool isDark) {
    switch (status) {
      case 'reviewed':
        return isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
      case 'resolved':
        return isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);
      case 'closed':
        return isDark ? Colors.white54 : const Color(0xFF64748B);
      default:
        return isDark ? Colors.lightBlueAccent : const Color(0xFF0284C7);
    }
  }

  Future<void> _openAdminEditDialog(FeedbackReport report) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    String status = report.status;
    final replyCtrl = TextEditingController(text: report.adminReply ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            isAr ? 'إدارة البلاغ والرد' : 'Manage Report & Reply',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: ['new', 'reviewed', 'resolved', 'closed'].map((s) {
                    final sel = status == s;
                    return ChoiceChip(
                      label: Text(_statusLabel(s, isAr)),
                      selected: sel,
                      selectedColor: _statusColor(s, isDark),
                      onSelected: (_) => setDState(() => status = s),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: replyCtrl,
                  maxLines: 4,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    labelText: isAr ? 'رد المطور (اختياري)' : 'Developer Reply',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(context.l10n.cancelAction),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: SiyaqColors.accentGold,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                await FeedbackService.updateReportAdmin(
                  id: report.id,
                  status: status,
                  adminReply: replyCtrl.text,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
                await _loadReports();
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
    replyCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final newCount = _allReports.where((r) => r.status == 'new').length;

    return FluidBackground(
      isDark: isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: FloatingAppBar(
          scrollController: _scrollController,
          showBackButton: true,
          title: Text(
            isAr ? 'الدعم والاقتراحات' : 'Feedback & Support',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: _isAdmin && _tabController != null
                  ? Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: TabBar(
                            controller: _tabController,
                            indicatorColor: isDark
                                ? SiyaqColors.accentGold
                                : const Color(0xFFD97706),
                            labelColor: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                            unselectedLabelColor: isDark
                                ? Colors.white54
                                : const Color(0xFF64748B),
                            tabs: [
                              Tab(
                                text: isAr
                                    ? 'إرسال بلاغ / اقتراح'
                                    : 'Submit Feedback',
                              ),
                              Tab(
                                text: isAr
                                    ? 'صندوق المطور${newCount > 0 ? ' ($newCount)' : ''}'
                                    : 'Creator Inbox${newCount > 0 ? ' ($newCount)' : ''}',
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildSubmitTab(isDark, isAr),
                              _buildAdminInboxTab(isDark, isAr),
                            ],
                          ),
                        ),
                      ],
                    )
                  : _buildSubmitTab(isDark, isAr),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitTab(bool isDark, bool isAr) {
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
      children: [
        SolariumGlassContainer(
          padding: const EdgeInsets.all(18),
          borderRadius: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.campaign_rounded, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr
                              ? 'رأيك يصنع فرقاً في ميقاف'
                              : 'Help Shape Meeqaf',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15.5,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAr
                              ? 'بلّغ عن أي مشكلة أو اقترح ميزة جديدة لتصل مباشرة لمطور التطبيق'
                              : 'Report a bug or suggest a feature directly to the developer',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.white60
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                isAr ? 'نوع الرسالة' : 'Category',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['bug', 'feature', 'improvement', 'other'].map((t) {
                  final selected = _selectedType == t;
                  final c = _typeColor(t, isDark);
                  final selectedFg = (t == 'bug' || !isDark)
                      ? Colors.white
                      : const Color(0xFF0F172A);
                  return ChoiceChip(
                    avatar: Icon(
                      _typeIcon(t),
                      size: 16,
                      color: selected ? selectedFg : c,
                    ),
                    label: Text(_typeLabel(t, isAr)),
                    selected: selected,
                    selectedColor: c,
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : const Color(0xFFF1F5F9),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                      color: selected
                          ? selectedFg
                          : (isDark ? Colors.white70 : const Color(0xFF334155)),
                    ),
                    onSelected: (_) => setState(() => _selectedType = t),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _titleController,
                maxLength: 140,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  labelText: isAr ? 'عنوان مختصر' : 'Short Title',
                  hintText: isAr
                      ? 'مثال: اقتراح إضافة تنبيه قبل الإقامة'
                      : 'e.g. Suggestion or issue summary',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _messageController,
                maxLines: 5,
                maxLength: 4000,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  labelText: isAr ? 'التفاصيل' : 'Details',
                  hintText: isAr
                      ? 'اشرح المشكلة أو الفكرة بكل وضوح...'
                      : 'Describe the issue or idea clearly...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  labelText: isAr
                      ? 'بريدك للتواصل (اختياري)'
                      : 'Contact Email (Optional)',
                  prefixIcon: const Icon(Icons.email_outlined, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isAr
                    ? 'سيُرفق تلقائياً: الإصدار v${AppReleaseRegistry.currentVersion} · ${FeedbackService.currentPlatformLabel()}'
                    : 'Auto-attached: v${AppReleaseRegistry.currentVersion} · ${FeedbackService.currentPlatformLabel()}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark ? Colors.white54 : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submit,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  _isSubmitting
                      ? (isAr ? 'جاري الإرسال...' : 'Sending...')
                      : (isAr ? 'إرسال للمطور' : 'Send to Developer'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor:
                      isDark ? const Color(0xFF0F172A) : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (AuthService.currentUser != null) ...[
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
            child: Text(
              isAr
                  ? 'رسائلي السابقة (${_myReports.length})'
                  : 'My Previous Reports (${_myReports.length})',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14.5,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
          ),
          if (_loadingMyReports)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_myReports.isEmpty)
            SolariumGlassContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: 18,
              child: Text(
                isAr
                    ? 'لم ترسل أي بلاغات أو اقتراحات بعد.'
                    : 'You have not submitted any reports yet.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
            )
          else
            ..._myReports.map((r) => _buildReportCard(r, isDark, isAr, false)),
        ],
      ],
    );
  }

  String _buildDigestText(List<FeedbackReport> reports, bool isAr) {
    final buf = StringBuffer();
    buf.writeln(isAr ? 'ملخص بلاغات واقتراحات ميقاف (${reports.length}):' : 'Meeqaf Feedback Digest (${reports.length}):');
    for (int i = 0; i < reports.length; i++) {
      final r = reports[i];
      buf.writeln(
        '${i + 1}. [${_typeLabel(r.type, isAr)} | ${_statusLabel(r.status, isAr)}] ${r.title}',
      );
      buf.writeln('   ${r.message.replaceAll('\n', ' ')}');
    }
    return buf.toString();
  }

  Future<void> _summarizeReportsWithAi(
    List<FeedbackReport> reports,
    bool isDark,
    bool isAr,
  ) async {
    if (reports.isEmpty) {
      SiyaqToast.show(
        context,
        isAr ? 'لا توجد بلاغات لتلخيصها حالياً' : 'No reports to summarize',
        type: SiyaqToastType.info,
      );
      return;
    }
    setState(() => _summarizingAdmin = true);
    try {
      final settings = ref.read(settingsProvider);
      final providerId = settings.activeAiProvider;
      final apiKey = settings.apiKeys[providerId] ?? '';
      final model = settings.providerModels[providerId];
      final customEndpoint = settings.customEndpoints[providerId];

      final digest = _buildDigestText(reports.take(35).toList(), isAr);
      final summary = await AIService.runCustomPrompt(
        providerId: providerId,
        apiKey: apiKey,
        model: model,
        customEndpoint: customEndpoint,
        isArabic: isAr,
        systemPrompt: isAr
            ? 'أنت مساعد لمطور تطبيق ميقاف. لخّص البلاغات والاقتراحات بأسلوب واضح ومباشر بدون مصطلحات برمجية معقدة، وقسّمها إلى: 1) أهم المشاكل العاجلة، 2) أكثر الميزات المطلوبة، 3) التحسينات المقترحة، 4) خطة الأولوية المقترحة.'
            : 'You assist the developer of Meeqaf. Summarize user feedback concisely in plain language grouped into: 1) Urgent Bugs, 2) Top Requested Features, 3) Improvements, 4) Suggested Priority.',
        userPrompt: digest,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr ? 'التلخيص الذكي للبلاغات' : 'AI Feedback Summary',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16.5,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: SelectableText(
                summary,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: isDark ? Colors.white70 : const Color(0xFF334155),
                ),
              ),
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: summary));
                SiyaqToast.show(
                  context,
                  isAr ? 'تم نسخ التلخيص' : 'Summary copied',
                  type: SiyaqToastType.success,
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: Text(isAr ? 'نسخ' : 'Copy'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: SiyaqColors.accentGold,
                foregroundColor:
                    isDark ? const Color(0xFF0F172A) : Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(isAr ? 'إغلاق' : 'Close'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _summarizingAdmin = false);
    }
  }

  Widget _buildAdminInboxTab(bool isDark, bool isAr) {
    final filtered = _allReports.where((r) {
      if (_adminFilter == 'all') return true;
      if (_adminFilter == 'new') return r.status == 'new';
      return r.type == _adminFilter;
    }).toList();
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    return RefreshIndicator(
      onRefresh: _loadReports,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          SolariumGlassContainer(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            borderRadius: 18,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor:
                        isDark ? const Color(0xFF0F172A) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _summarizingAdmin
                      ? null
                      : () => _summarizeReportsWithAi(filtered, isDark, isAr),
                  icon: _summarizingAdmin
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 17),
                  label: Text(
                    isAr
                        ? 'تلخيص ذكي بالذكاء الاصطناعي'
                        : 'AI Smart Summary',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
                    side: BorderSide(
                      color: (isDark
                              ? SiyaqColors.accentTeal
                              : const Color(0xFF0D9488))
                          .withValues(alpha: 0.45),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: filtered.isEmpty
                      ? null
                      : () {
                          final digest = _buildDigestText(filtered, isAr);
                          Clipboard.setData(ClipboardData(text: digest));
                          SiyaqToast.show(
                            context,
                            isAr
                                ? 'تم نسخ البلاغات جاهزة للصق في Gemini'
                                : 'Reports copied for Gemini',
                            type: SiyaqToastType.success,
                          );
                        },
                  icon: const Icon(Icons.copy_all_rounded, size: 17),
                  label: Text(
                    isAr ? 'نسخ البلاغات لـ Gemini' : 'Copy for Gemini',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ('all', isAr ? 'الكل (${_allReports.length})' : 'All (${_allReports.length})'),
              ('new', isAr ? 'جديد' : 'New'),
              ('bug', isAr ? 'مشاكل' : 'Bugs'),
              ('feature', isAr ? 'اقتراحات' : 'Features'),
              ('improvement', isAr ? 'تحسينات' : 'Improvements'),
            ].map((pair) {
              final sel = _adminFilter == pair.$1;
              return ChoiceChip(
                label: Text(pair.$2),
                selected: sel,
                selectedColor: SiyaqColors.accentGold,
                onSelected: (_) => setState(() => _adminFilter = pair.$1),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          if (_loadingAdmin)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (filtered.isEmpty)
            SolariumGlassContainer(
              padding: const EdgeInsets.all(20),
              borderRadius: 20,
              child: Text(
                isAr ? 'لا توجد رسائل ضمن هذا الفلتر.' : 'No reports in this filter.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
            )
          else
            ...filtered.map((r) => _buildReportCard(r, isDark, isAr, true)),
        ],
      ),
    );
  }

  Widget _buildReportCard(
    FeedbackReport report,
    bool isDark,
    bool isAr,
    bool adminMode,
  ) {
    final typeCol = _typeColor(report.type, isDark);
    final statusCol = _statusColor(report.status, isDark);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SolariumGlassContainer(
        padding: const EdgeInsets.all(14),
        borderRadius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_typeIcon(report.type), color: typeCol, size: 18),
                const SizedBox(width: 6),
                Text(
                  _typeLabel(report.type, isAr),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: typeCol,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusCol.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _statusLabel(report.status, isAr),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusCol,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              report.title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14.5,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              report.message,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: isDark ? Colors.white70 : const Color(0xFF334155),
              ),
            ),
            if (adminMode) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (report.displayName != null)
                    Text(
                      '👤 ${report.displayName}',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : const Color(0xFF64748B),
                      ),
                    ),
                  if (report.contactEmail != null)
                    Text(
                      '✉️ ${report.contactEmail}',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : const Color(0xFF64748B),
                      ),
                    ),
                  if (report.appVersion != null)
                    Text(
                      '📱 v${report.appVersion} (${report.platform ?? ''})',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : const Color(0xFF64748B),
                      ),
                    ),
                ],
              ),
            ],
            if (report.adminReply != null && report.adminReply!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (isDark
                          ? SiyaqColors.accentTeal
                          : const Color(0xFF0D9488))
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (isDark
                            ? SiyaqColors.accentTeal
                            : const Color(0xFF0D9488))
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '${isAr ? 'رد المطور:' : 'Developer reply:'} ${report.adminReply!}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
            if (adminMode) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _openAdminEditDialog(report),
                    icon: const Icon(Icons.reply_rounded, size: 16),
                    label: Text(isAr ? 'تحديث الحالة / رد' : 'Update / Reply'),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                      size: 19,
                    ),
                    onPressed: () async {
                      await FeedbackService.deleteReportAdmin(report.id);
                      await _loadReports();
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
