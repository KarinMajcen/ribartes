import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:material_ui/material_ui.dart';

/// Slovenska besedila za vgrajene gradnike (koledar, gumbi v pogovornih
/// oknih, opisi za bralnik zaslona …) in teden od ponedeljka do nedelje.
///
/// `flutter_localizations` ni združljiv z material_ui, zato razširimo
/// privzete (angleške) lokalizacije in prevedemo, kar aplikacija uporablja.
class SlovenskeLokalizacije extends DefaultMaterialLocalizations {
  const SlovenskeLokalizacije();

  static const LocalizationsDelegate<MaterialLocalizations> delegat =
      _Delegat();

  // Indeks 0 = ponedeljek (kot DateTime.monday - 1).
  static const _dnevi = [
    'ponedeljek',
    'torek',
    'sreda',
    'četrtek',
    'petek',
    'sobota',
    'nedelja',
  ];
  static const _dneviKratko = [
    'pon.',
    'tor.',
    'sre.',
    'čet.',
    'pet.',
    'sob.',
    'ned.',
  ];
  static const _meseci = [
    'januar',
    'februar',
    'marec',
    'april',
    'maj',
    'junij',
    'julij',
    'avgust',
    'september',
    'oktober',
    'november',
    'december',
  ];

  /// Rodilnik za datume: "14. decembra 2026".
  static const _mesecevRodilnik = [
    'januarja',
    'februarja',
    'marca',
    'aprila',
    'maja',
    'junija',
    'julija',
    'avgusta',
    'septembra',
    'oktobra',
    'novembra',
    'decembra',
  ];
  static const _meseciKratko = [
    'jan.',
    'feb.',
    'mar.',
    'apr.',
    'maj',
    'jun.',
    'jul.',
    'avg.',
    'sep.',
    'okt.',
    'nov.',
    'dec.',
  ];

  // --- Koledar ---

  /// Začetnice dni, kot jih pričakuje Flutter: indeks 0 je NEDELJA.
  @override
  List<String> get narrowWeekdays => const ['N', 'P', 'T', 'S', 'Č', 'P', 'S'];

  /// Teden se začne s ponedeljkom (narrowWeekdays[1]).
  @override
  int get firstDayOfWeekIndex => 1;

  @override
  String formatYear(DateTime date) => '${date.year}';

  @override
  String formatCompactDate(DateTime date) =>
      '${date.day}. ${date.month}. ${date.year}';

  @override
  String formatShortDate(DateTime date) =>
      '${date.day}. ${_meseciKratko[date.month - 1]} ${date.year}';

  @override
  String formatMediumDate(DateTime date) =>
      '${_dneviKratko[date.weekday - 1]}, '
      '${date.day}. ${_meseciKratko[date.month - 1]}';

  @override
  String formatFullDate(DateTime date) =>
      '${_dnevi[date.weekday - 1]}, '
      '${date.day}. ${_mesecevRodilnik[date.month - 1]} ${date.year}';

  @override
  String formatMonthYear(DateTime date) =>
      '${_meseci[date.month - 1]} ${date.year}';

  @override
  String formatShortMonthDay(DateTime date) =>
      '${date.day}. ${_meseciKratko[date.month - 1]}';

  /// Ročni vnos datuma: "14. 12. 2026" (presledki niso obvezni).
  @override
  DateTime? parseCompactDate(String? inputString) {
    final m = RegExp(r'^\s*(\d{1,2})\s*\.\s*(\d{1,2})\s*\.\s*(\d{4})\s*$')
        .firstMatch(inputString ?? '');
    if (m == null) return null;
    final dan = int.parse(m.group(1)!);
    final mesec = int.parse(m.group(2)!);
    final leto = int.parse(m.group(3)!);
    final datum = DateTime(leto, mesec, dan);
    // DateTime(2026, 2, 31) bi se prelil v marec – takega datuma ni.
    if (datum.month != mesec || datum.day != dan) return null;
    return datum;
  }

  @override
  String get dateSeparator => '.';
  @override
  String get dateHelpText => 'dd. mm. llll';
  @override
  String get datePickerHelpText => 'Izberi datum';
  @override
  String get dateInputLabel => 'Vnesi datum';
  @override
  String get unspecifiedDate => 'Datum';
  @override
  String get invalidDateFormatLabel => 'Neveljavna oblika.';
  @override
  String get dateOutOfRangeLabel => 'Datum ni na voljo.';
  @override
  String get calendarModeButtonLabel => 'Preklopi na koledar';
  @override
  String get inputDateModeButtonLabel => 'Preklopi na vnos';
  @override
  String get selectYearSemanticsLabel => 'Izberi leto';
  @override
  String get nextMonthTooltip => 'Naslednji mesec';
  @override
  String get previousMonthTooltip => 'Prejšnji mesec';
  @override
  String get currentDateLabel => 'Danes';
  @override
  String get selectedDateLabel => 'Izbrano';

  // --- Čas: 24-urni zapis ---

  @override
  TimeOfDayFormat timeOfDayFormat({bool alwaysUse24HourFormat = false}) =>
      TimeOfDayFormat.H_colon_mm;

  @override
  String formatTimeOfDay(
    TimeOfDay timeOfDay, {
    bool alwaysUse24HourFormat = false,
  }) => '${timeOfDay.hour}:${timeOfDay.minute.toString().padLeft(2, '0')}';

  // --- Gumbi in opisi ---

  @override
  String get okButtonLabel => 'V redu';
  @override
  String get cancelButtonLabel => 'Prekliči';
  @override
  String get saveButtonLabel => 'Shrani';
  @override
  String get closeButtonLabel => 'Zapri';
  @override
  String get continueButtonLabel => 'Nadaljuj';
  @override
  String get backButtonTooltip => 'Nazaj';
  @override
  String get closeButtonTooltip => 'Zapri';
  @override
  String get deleteButtonTooltip => 'Izbriši';
  @override
  String get clearButtonTooltip => 'Počisti besedilo';
  @override
  String get moreButtonTooltip => 'Več';
  @override
  String get showMenuTooltip => 'Pokaži meni';
  @override
  String get searchFieldLabel => 'Iskanje';
  @override
  String get dialogLabel => 'Pogovorno okno';
  @override
  String get alertDialogLabel => 'Opozorilo';
  @override
  String get modalBarrierDismissLabel => 'Zapri';
  @override
  String get copyButtonLabel => 'Kopiraj';
  @override
  String get cutButtonLabel => 'Izreži';
  @override
  String get pasteButtonLabel => 'Prilepi';
  @override
  String get selectAllButtonLabel => 'Izberi vse';
  @override
  String get shareButtonLabel => 'Deli';
}

class _Delegat extends LocalizationsDelegate<MaterialLocalizations> {
  const _Delegat();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture(const SlovenskeLokalizacije());

  @override
  bool shouldReload(_Delegat old) => false;
}
