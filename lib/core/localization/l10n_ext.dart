import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';

  /// Translates internal Arabic prayer names returned by [PrayerTimes] and
  /// [ScheduleAdjuster] into the active UI language without breaking internal keys.
  String localizePrayerTitle(String rawTitle) {
    if (isArabic) return rawTitle;
    final trimmed = rawTitle.trim();
    final isPrayerBlock = trimmed.startsWith('صلاة ');
    final base = isPrayerBlock ? trimmed.replaceFirst('صلاة ', '').trim() : trimmed;
    final enName = switch (base) {
      'الفجر' => l10n.prayerFajr,
      'الشروق' => l10n.prayerSunrise,
      'الظهر' => l10n.prayerDhuhr,
      'العصر' => l10n.prayerAsr,
      'المغرب' => l10n.prayerMaghrib,
      'العشاء' => l10n.prayerIsha,
      _ => base,
    };
    return isPrayerBlock ? l10n.prayerWithName(enName) : enName;
  }
}
