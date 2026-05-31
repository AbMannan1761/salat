import 'package:adhan/adhan.dart';
import 'package:intl/intl.dart';

class CalculatedTimes {
  final DateTime fajrStart;
  final DateTime fajrEnd; // Matches Sunrise
  final DateTime dhuhrStart;
  final DateTime dhuhrEnd; // Matches Asr Start
  final DateTime asrStart;
  final DateTime asrEnd; // Matches Sunset
  final DateTime maghribStart;
  final DateTime maghribEnd; // Matches Isha Start
  final DateTime ishaStart;
  final DateTime ishaEnd; // Matches Fajr (Next Day)

  // Secondary & Nafal Times
  final DateTime sunrise;
  final DateTime sunset;
  final DateTime sahriLastTime;
  final DateTime iftarTime;
  final DateTime tahajjudStart;
  final DateTime tahajjudLastTime;
  final DateTime ishrakStart;
  final DateTime ishrakEnd;
  final DateTime chashtStart;
  final DateTime chashtEnd;
  final DateTime awwabinStart;
  final DateTime awwabinEnd;

  // Forbidden Times (Start & End Intervals)
  final DateTime forbiddenSunriseStart;
  final DateTime forbiddenSunriseEnd;
  final DateTime forbiddenZawalStart;
  final DateTime forbiddenZawalEnd;
  final DateTime forbiddenSunsetStart;
  final DateTime forbiddenSunsetEnd;

  CalculatedTimes({
    required this.fajrStart,
    required this.fajrEnd,
    required this.dhuhrStart,
    required this.dhuhrEnd,
    required this.asrStart,
    required this.asrEnd,
    required this.maghribStart,
    required this.maghribEnd,
    required this.ishaStart,
    required this.ishaEnd,
    required this.sunrise,
    required this.sunset,
    required this.sahriLastTime,
    required this.iftarTime,
    required this.tahajjudStart,
    required this.tahajjudLastTime,
    required this.ishrakStart,
    required this.ishrakEnd,
    required this.chashtStart,
    required this.chashtEnd,
    required this.awwabinStart,
    required this.awwabinEnd,
    required this.forbiddenSunriseStart,
    required this.forbiddenSunriseEnd,
    required this.forbiddenZawalStart,
    required this.forbiddenZawalEnd,
    required this.forbiddenSunsetStart,
    required this.forbiddenSunsetEnd,
  });
}

class PrayerCalculator {
  /// Main calculation method mapping user location and custom settings to astronomical times
  static CalculatedTimes calculate({
    required double latitude,
    required double longitude,
    required DateTime date,
    String calculationMethod = "KARACHI",
    String madhab = "HANAFI",
  }) {
    final coordinates = Coordinates(latitude, longitude);
    
    // Resolve Calculation Parameters
    CalculationParameters params;
    switch (calculationMethod.toUpperCase()) {
      case 'EGYPTIAN':
        params = CalculationMethod.egyptian.getParameters();
        break;
      case 'ISNA':
        params = CalculationMethod.north_america.getParameters();
        break;
      case 'MWL':
        params = CalculationMethod.muslim_world_league.getParameters();
        break;
      case 'UMM_AL_QURA':
        params = CalculationMethod.umm_al_qura.getParameters();
        break;
      case 'KARACHI':
      default:
        params = CalculationMethod.karachi.getParameters();
        break;
    }

    // Resolve Madhab (Specifically affects Asr calculations)
    params.madhab = madhab.toUpperCase() == 'HANAFI' ? Madhab.hanafi : Madhab.shafi;

    // Get current day's prayer times
    final dateComponents = DateComponents.from(date);
    final prayerTimes = PrayerTimes(coordinates, dateComponents, params);

    // Get next day's prayer times (for night calculations e.g., Tahajjud/Isha limits)
    final tomorrow = date.add(const Duration(days: 1));
    final tomorrowComponents = DateComponents.from(tomorrow);
    final tomorrowPrayerTimes = PrayerTimes(coordinates, tomorrowComponents, params);

    // Primary Times
    final DateTime fajr = prayerTimes.fajr;
    final DateTime sunrise = prayerTimes.sunrise;
    final DateTime dhuhr = prayerTimes.dhuhr;
    final DateTime asr = prayerTimes.asr;
    final DateTime maghrib = prayerTimes.maghrib; // Sunset
    final DateTime isha = prayerTimes.isha;

    final DateTime tomorrowFajr = tomorrowPrayerTimes.fajr;

    // 1. Sahri Last Time is strictly the start of Fajr
    final DateTime sahriLast = fajr;

    // 2. Iftar Time is strictly Maghrib (Sunset)
    final DateTime iftar = maghrib;

    // 3. Forbidden Sunrise: from Sunrise to 15 mins after
    final DateTime forbSunriseStart = sunrise;
    final DateTime forbSunriseEnd = sunrise.add(const Duration(minutes: 15));

    // 4. Forbidden Zawal: 15 mins before Dhuhr starts to Dhuhr start
    final DateTime forbZawalStart = dhuhr.subtract(const Duration(minutes: 15));
    final DateTime forbZawalEnd = dhuhr;

    // 5. Forbidden Sunset: 15 mins before Sunset/Maghrib until Sunset
    final DateTime forbSunsetStart = maghrib.subtract(const Duration(minutes: 15));
    final DateTime forbSunsetEnd = maghrib;

    // 6. Ishrak (Shuruq) Time: Starts when Forbidden Sunrise ends (15 mins after Sunrise)
    // and ends typically when the sun is fully bright (e.g. 20 mins later, or at Chasht start)
    final DateTime ishrakS = forbSunriseEnd;
    final DateTime ishrakE = sunrise.add(const Duration(minutes: 35));

    // 7. Chasht (Duha) Time: Starts about 35-40 mins after Sunrise and ends 15 mins before Dhuhr
    final DateTime chashtS = sunrise.add(const Duration(minutes: 35));
    final DateTime chashtE = forbZawalStart;

    // 8. Awwabin Time: Performed after Maghrib (e.g. Sunset + 15 mins) until Isha starts
    final DateTime awwabinS = maghrib.add(const Duration(minutes: 15));
    final DateTime awwabinE = isha;

    // 9. Tahajjud Last Time is Fajr start
    final DateTime tahajjudLast = tomorrowFajr;

    // 10. Tahajjud Start (Last Third of the Night):
    // Night = Sunset (Maghrib) to Fajr of next day
    final int nightDurationMs = tomorrowFajr.difference(maghrib).inMilliseconds;
    final int oneThirdNightMs = (nightDurationMs / 3).floor();
    final DateTime tahajjudS = maghrib.add(Duration(milliseconds: 2 * oneThirdNightMs));

    return CalculatedTimes(
      fajrStart: fajr,
      fajrEnd: sunrise,
      dhuhrStart: dhuhr,
      dhuhrEnd: asr,
      asrStart: asr,
      asrEnd: maghrib,
      maghribStart: maghrib,
      maghribEnd: isha,
      ishaStart: isha,
      ishaEnd: tomorrowFajr,
      sunrise: sunrise,
      sunset: maghrib,
      sahriLastTime: sahriLast,
      iftarTime: iftar,
      tahajjudStart: tahajjudS,
      tahajjudLastTime: tahajjudLast,
      ishrakStart: ishrakS,
      ishrakEnd: ishrakE,
      chashtStart: chashtS,
      chashtEnd: chashtE,
      awwabinStart: awwabinS,
      awwabinEnd: awwabinE,
      forbiddenSunriseStart: forbSunriseStart,
      forbiddenSunriseEnd: forbSunriseEnd,
      forbiddenZawalStart: forbZawalStart,
      forbiddenZawalEnd: forbZawalEnd,
      forbiddenSunsetStart: forbSunsetStart,
      forbiddenSunsetEnd: forbSunsetEnd,
    );
  }

  /// Helper to check if a specific time falls inside one of the three forbidden windows
  static Map<String, dynamic> checkForbiddenStatus(DateTime time, CalculatedTimes ct) {
    if (time.isAfter(ct.forbiddenSunriseStart) && time.isBefore(ct.forbiddenSunriseEnd)) {
      return {
        'isForbidden': true,
        'title': 'Forbidden Prayer Window (Sunrise)',
        'description': 'It is forbidden to pray while the sun is rising.',
        'endTime': ct.forbiddenSunriseEnd,
      };
    } else if (time.isAfter(ct.forbiddenZawalStart) && time.isBefore(ct.forbiddenZawalEnd)) {
      return {
        'isForbidden': true,
        'title': 'Forbidden Prayer Window (Zawal)',
        'description': 'It is forbidden to pray while the sun is at its zenith.',
        'endTime': ct.forbiddenZawalEnd,
      };
    } else if (time.isAfter(ct.forbiddenSunsetStart) && time.isBefore(ct.forbiddenSunsetEnd)) {
      return {
        'isForbidden': true,
        'title': 'Forbidden Prayer Window (Sunset)',
        'description': 'It is forbidden to pray while the sun is setting.',
        'endTime': ct.forbiddenSunsetEnd,
      };
    }
    return {
      'isForbidden': false,
      'title': '',
      'description': '',
      'endTime': null,
    };
  }
}
