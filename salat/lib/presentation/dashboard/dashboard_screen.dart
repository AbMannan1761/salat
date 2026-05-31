import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

// Local dependencies
import '../../domain/calculators/prayer_calculator.dart';
import '../../data/models/mosque_models.dart';

class SalatDashboard extends StatefulWidget {
  final MosqueProfile activeMosque;
  final JamatSchedule jamatSchedule;

  const SalatDashboard({
    Key? key,
    required this.activeMosque,
    required this.jamatSchedule,
  }) : super(key: key);

  @override
  State<SalatDashboard> createState() => _SalatDashboardState();
}

class _SalatDashboardState extends State<SalatDashboard> {
  late DateTime _currentTime;
  late Timer _timer;
  late CalculatedTimes _calculatedTimes;
  
  // State for dynamic user configurations (Islamic Foundation Bangladesh & Hanafi default)
  late String _selectedMadhab;
  late String _selectedMethod;
  
  @override
  void initState() {
    super.initState();
    _currentTime = DateTime.now();
    _selectedMadhab = widget.activeMosque.madhab; // Default Hanafi from seed
    _selectedMethod = widget.activeMosque.calculationMethod; // Default Karachi/Islamic Foundation
    _recalculateTimes();
    
    // Refresh digital clock every second
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _recalculateTimes() {
    _calculatedTimes = PrayerCalculator.calculate(
      latitude: widget.activeMosque.latitude,
      longitude: widget.activeMosque.longitude,
      date: _currentTime,
      calculationMethod: _selectedMethod,
      madhab: _selectedMadhab,
    );
  }

  // Find next upcoming prayer Jamat or limit time in Bengali
  Map<String, dynamic> _getNextPrayerInfo() {
    final now = _currentTime;
    
    final List<Map<String, dynamic>> prayers = [
      {'name': 'ফজর জামা’আত', 'time': _parseTimeString(widget.jamatSchedule.fajr)},
      {'name': 'সূর্যোদয় (ফজর শেষ)', 'time': _calculatedTimes.sunrise},
      {'name': 'যোহর জামা’আত', 'time': _parseTimeString(widget.jamatSchedule.dhuhr)},
      {'name': 'আসর জামা’আত', 'time': _parseTimeString(widget.jamatSchedule.asr)},
      {'name': 'মাগরিব জামা’আত ও ইফতার', 'time': _parseTimeString(widget.jamatSchedule.maghrib)},
      {'name': 'এশা জামা’আত', 'time': _parseTimeString(widget.jamatSchedule.isha)},
    ];

    for (var prayer in prayers) {
      DateTime time = prayer['time'];
      if (time.isAfter(now)) {
        final diff = time.difference(now);
        final hours = diff.inHours;
        final minutes = diff.inMinutes % 60;
        final seconds = diff.inSeconds % 60;
        final timeString = "${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
        return {
          'name': prayer['name'],
          'timeLeft': _convertDigitsToBengali(timeString),
        };
      }
    }
    
    // Next is Fajr tomorrow
    final tomorrowFajr = _calculatedTimes.fajrStart.add(const Duration(days: 1));
    final diff = tomorrowFajr.difference(now);
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;
    final timeString = "${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}";
    return {
      'name': 'আগামীকালের ফজর জামা’আত',
      'timeLeft': _convertDigitsToBengali(timeString),
    };
  }

  DateTime _parseTimeString(String timeStr) {
    final parts = timeStr.split(':');
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  // Helper to convert English digits to Bengali digits
  String _convertDigitsToBengali(String input) {
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const bengaliDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    
    String output = input;
    for (int i = 0; i < englishDigits.length; i++) {
      output = output.replaceAll(englishDigits[i], bengaliDigits[i]);
    }
    return output;
  }

  @override
  Widget build(BuildContext context) {
    _recalculateTimes(); // Always ensure recalculation on state trigger
    final forbiddenInfo = PrayerCalculator.checkForbiddenStatus(_currentTime, _calculatedTimes);
    final nextPrayer = _getNextPrayerInfo();
    final timeFormat = DateFormat('hh:mm a');

    // Custom translations for forbidden messages
    Map<String, dynamic> localForbiddenInfo = {'isForbidden': false};
    if (forbiddenInfo['isForbidden']) {
      String title = '';
      String description = '';
      if (forbiddenInfo['title'].contains('Sunrise')) {
        title = 'নামাজ পড়ার নিষিদ্ধ সময় (সূর্যোদয়)';
        description = 'সূর্যোদয়কালে সকল প্রকার নামাজ আদায় করা সম্পূর্ণ নিষিদ্ধ।';
      } else if (forbiddenInfo['title'].contains('Zawal')) {
        title = 'নামাজ পড়ার নিষিদ্ধ সময় (দ্বিপ্রহর/যাওয়াল)';
        description = 'সূর্য যখন ঠিক মধ্যগগনে থাকে তখন নামাজ আদায় করা নিষেধ।';
      } else {
        title = 'নামাজ পড়ার নিষিদ্ধ সময় (সূর্যাস্ত)';
        description = 'সূর্যাস্তকালে নামাজ আদায় করা নিষিদ্ধ (আজকের আসর ব্যতীত)।';
      }
      localForbiddenInfo = {
        'isForbidden': true,
        'title': title,
        'description': description,
        'endTime': _convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(forbiddenInfo['endTime']))),
      };
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0F111E), // Deep Charcoal Blue
              Color(0xFF1B2035), // Dark Indigo
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 0. Bismillah Calligraphy (Elegant Centered Arabic with subtle glow)
                  _buildBismillahSection(),
                  const SizedBox(height: 16),

                  // 1. Top Mosque Info Bar
                  _buildHeaderSection(),
                  const SizedBox(height: 20),

                  // 2. Forbidden Pulse Banner
                  if (localForbiddenInfo['isForbidden'])
                    _buildForbiddenBanner(localForbiddenInfo),

                  // 3. Main Countdown Clock Hero Widget
                  _buildCountdownHeroCard(nextPrayer),
                  const SizedBox(height: 24),

                  // 4. Daily Jamat Times (Bold / Primary Fonts & subtle limits below)
                  _buildJamatSectionHeader(),
                  const SizedBox(height: 12),
                  _buildJamatScheduleGrid(timeFormat),
                  const SizedBox(height: 28),

                  // 5. Nafal Times Scroll Section
                  _buildNafalHeader(),
                  const SizedBox(height: 12),
                  _buildNafalGrid(timeFormat),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Elegant Islamic calligraphy header
  Widget _buildBismillahSection() {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 8),
          Text(
            "بِسْمِ اللهِ الرَّحْمٰنِ الرَّحِيْمِ",
            style: GoogleFonts.amiri(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFFD460).withOpacity(0.95),
              shadows: [
                Shadow(
                  color: const Color(0xFFFFD460).withOpacity(0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 5),
          Container(
            width: 90,
            height: 1.2,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  const Color(0xFFFFD460).withOpacity(0.45),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.activeMosque.name,
                style: GoogleFonts.outfit(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFF9F9FA),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 14, color: Color(0xFFFFD460)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      widget.activeMosque.address,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: const Color(0xFFA6ADBB),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => _showSettingsBottomSheet(context),
          icon: const Icon(Icons.tune, color: Color(0xFFFFD460), size: 26),
          tooltip: 'হিসাব পদ্ধতি ও মাজহাব সেটিংস',
        )
      ],
    );
  }

  // Settings Slide-Up Panel (Hanafi/Standard Toggle, Islamic Foundation defaults, and Brand Credits)
  void _showSettingsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFF131729),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
                border: Border(
                  top: BorderSide(color: Colors.white12, width: 1),
                ),
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 26,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle indicator bar
                  Center(
                    child: Container(
                      width: 50,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.settings_suggest, color: Color(0xFFFFD460), size: 26),
                      const SizedBox(width: 10),
                      Text(
                        'কনফিগারেশন ও সেটিংস',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFF9F9FA),
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white12, height: 26),

                  // A. Madhab Selector Row
                  Text(
                    'মাজহাব নির্বাচন (আসরের ওয়াক্ত হিসাব)',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFA6ADBB),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('হানাফী (ডিফল্ট)')),
                          selected: _selectedMadhab == 'HANAFI',
                          selectedColor: const Color(0xFFFFD460).withOpacity(0.2),
                          disabledColor: Colors.transparent,
                          labelStyle: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: _selectedMadhab == 'HANAFI' ? const Color(0xFFFFD460) : Colors.white60,
                          ),
                          onSelected: (bool selected) {
                            if (selected) {
                              setModalState(() {
                                _selectedMadhab = 'HANAFI';
                              });
                              setState(() {
                                _selectedMadhab = 'HANAFI';
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('অন্যান্য মাজহাব')),
                          selected: _selectedMadhab != 'HANAFI',
                          selectedColor: const Color(0xFFFFD460).withOpacity(0.2),
                          disabledColor: Colors.transparent,
                          labelStyle: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: _selectedMadhab != 'HANAFI' ? const Color(0xFFFFD460) : Colors.white60,
                          ),
                          onSelected: (bool selected) {
                            if (selected) {
                              setModalState(() {
                                _selectedMadhab = 'STANDARD'; // Shafi'i, Maliki, Hanbali
                              });
                              setState(() {
                                _selectedMadhab = 'STANDARD';
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // B. Calculation Method Selector
                  Text(
                    'সময় গণনা পদ্ধতি (ফজর ও এশা)',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFA6ADBB),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: DropdownButton<String>(
                      value: _selectedMethod,
                      isExpanded: true,
                      dropdownColor: const Color(0xFF131729),
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(
                          value: 'KARACHI',
                          child: Text('ইসলামিক ফাউন্ডেশন বাংলাদেশ (করাচী)'),
                        ),
                        DropdownMenuItem(
                          value: 'ISNA',
                          child: Text('উত্তর আমেরিকা পদ্ধতি (ISNA)'),
                        ),
                        DropdownMenuItem(
                          value: 'MWL',
                          child: Text('মুসলিম ওয়ার্ল্ড লীগ (MWL)'),
                        ),
                        DropdownMenuItem(
                          value: 'EGYPTIAN',
                          child: Text('মিশরীয় জরিপ কর্তৃপক্ষ'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setModalState(() {
                            _selectedMethod = value;
                          });
                          setState(() {
                            _selectedMethod = value;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  // C. Official Disclaimer Message from Islamic Foundation & Sunnah Super Shop
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD460).withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFD460).withOpacity(0.2), width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.info, color: Color(0xFFFFD460), size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'গুরুত্বপূর্ণ ঘোষণা ও তথ্য:',
                              style: GoogleFonts.outfit(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFFFD460),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'এপস এ সময় নির্ধারণ ও গণনার ক্ষেত্রে বাংলাদেশ ইন্সলামী ফাউন্ডেশন কর্তৃক প্রণীত নির্দেশনা অনুসরণ করার চেস্টা করা হয়েছে। যদি কোন ত্রুটি দৃষ্টিকটু হয় বা কোন পরিমার্জনের প্রয়োজন হয়, তবে আমাদের অফিসিয়াল মেইলে বার্তা প্রেরণ করলে তা যাচাই অন্তে সংশোধন করার চেষ্টা করা হবে ইনশাআল্লাহ।',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            height: 1.5,
                            color: const Color(0xFFF9F9FA),
                          ),
                          textAlign: TextAlign.justify,
                        ),
                        const SizedBox(height: 10),
                        const Divider(color: Colors.white12),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.mail_outline, color: Color(0xFFA6ADBB), size: 14),
                            const SizedBox(width: 6),
                            Text(
                              'ইমেইল: sunnahislamicsupershop@gmail.com',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: const Color(0xFFFFD460),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.web, color: Color(0xFFA6ADBB), size: 14),
                            const SizedBox(width: 6),
                            Text(
                              'ওয়েবসাইট: www.sunnahsupershop.com',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: const Color(0xFFA6ADBB),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            'এটি sunnah super shop এর একটি পণ্য।',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFA6ADBB).withOpacity(0.7),
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildForbiddenBanner(Map<String, dynamic> forbiddenInfo) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFF5252).withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFF5252).withOpacity(0.4), width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFFF5252), size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  forbiddenInfo['title'],
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFF5252),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${forbiddenInfo['description']} শেষ হবে: ${forbiddenInfo['endTime']}",
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFFF9F9FA),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountdownHeroCard(Map<String, dynamic> nextPrayer) {
    return _GlassCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 20.0),
        child: Column(
          children: [
            Text(
              "পরবর্তী ওয়াক্ত শুরু হতে বাকি",
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFFFD460).withOpacity(0.85),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              nextPrayer['timeLeft'],
              style: GoogleFonts.outfit(
                fontSize: 46,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFF9F9FA),
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD460).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFD460).withOpacity(0.3)),
              ),
              child: Text(
                nextPrayer['name'],
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFFFD460),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJamatSectionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          "আজকের জামাআতের সময়সূচী",
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFF9F9FA),
            letterSpacing: 0.5,
          ),
        ),
        const Icon(Icons.event_note, color: Color(0xFFA6ADBB), size: 18),
      ],
    );
  }

  Widget _buildJamatScheduleGrid(DateFormat timeFormat) {
    final List<Map<String, dynamic>> jamatData = [
      {
        'name': 'ফজর',
        'jamat': widget.jamatSchedule.fajr,
        'limit': "ওয়াক্ত শেষ: ${_convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(_calculatedTimes.fajrEnd)))}",
        'icon': Icons.nights_stay_outlined,
      },
      {
        'name': 'যোহর',
        'jamat': widget.jamatSchedule.dhuhr,
        'limit': "ওয়াক্ত শেষ: ${_convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(_calculatedTimes.dhuhrEnd)))}",
        'icon': Icons.wb_sunny_outlined,
      },
      {
        'name': 'আসর',
        'jamat': widget.jamatSchedule.asr,
        'limit': "ওয়াক্ত শেষ: ${_convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(_calculatedTimes.asrEnd)))}",
        'icon': Icons.wb_twilight_outlined,
      },
      {
        'name': 'মাগরিব',
        'jamat': widget.jamatSchedule.maghrib,
        'limit': "ওয়াক্ত শেষ: ${_convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(_calculatedTimes.maghribEnd)))}",
        'icon': Icons.wb_sunny,
      },
      {
        'name': 'এশা',
        'jamat': widget.jamatSchedule.isha,
        'limit': "ওয়াক্ত শেষ: ${_convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(_calculatedTimes.ishaEnd)))}",
        'icon': Icons.nights_stay,
      },
    ];

    return Column(
      children: jamatData.map((data) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: _GlassCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(data['icon'], color: const Color(0xFFFFD460), size: 24),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data['name'],
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFF9F9FA),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            data['limit'],
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: const Color(0xFFA6ADBB),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    _convertDigitsToBengali(_formatTo12hBengali(_formatTo12h(data['jamat']))),
                    style: GoogleFonts.outfit(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFFFD460),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildNafalHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          "নফল ও বিশেষ নামাজের সময়সীমা",
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFF9F9FA),
            letterSpacing: 0.5,
          ),
        ),
        const Icon(Icons.wb_sunny_rounded, color: Color(0xFFA6ADBB), size: 18),
      ],
    );
  }

  Widget _buildNafalGrid(DateFormat timeFormat) {
    String formattedTahajjud = "${_formatTo12hBengali(timeFormat.format(_calculatedTimes.tahajjudStart))} - ${_formatTo12hBengali(timeFormat.format(_calculatedTimes.tahajjudLastTime))}";
    String formattedIshrak = "${_formatTo12hBengali(timeFormat.format(_calculatedTimes.ishrakStart))} - ${_formatTo12hBengali(timeFormat.format(_calculatedTimes.ishrakEnd))}";
    String formattedChasht = "${_formatTo12hBengali(timeFormat.format(_calculatedTimes.chashtStart))} - ${_formatTo12hBengali(timeFormat.format(_calculatedTimes.chashtEnd))}";
    String formattedAwwabin = "${_formatTo12hBengali(timeFormat.format(_calculatedTimes.awwabinStart))} - ${_formatTo12hBengali(timeFormat.format(_calculatedTimes.awwabinEnd))}";

    final List<Map<String, dynamic>> nafalTimes = [
      {
        'title': 'সেহরির শেষ সময়',
        'time': _convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(_calculatedTimes.sahriLastTime))),
        'icon': Icons.breakfast_dining_outlined
      },
      {
        'title': 'ইফতারের সময়',
        'time': _convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(_calculatedTimes.iftarTime))),
        'icon': Icons.restaurant_menu
      },
      {
        'title': 'সূর্যোদয়',
        'time': _convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(_calculatedTimes.sunrise))),
        'icon': Icons.wb_twilight
      },
      {
        'title': 'সূর্যাস্ত',
        'time': _convertDigitsToBengali(_formatTo12hBengali(timeFormat.format(_calculatedTimes.sunset))),
        'icon': Icons.wb_sunny
      },
      {
        'title': 'তাহাজ্জুদ সময়',
        'time': _convertDigitsToBengali(formattedTahajjud),
        'icon': Icons.nights_stay_sharp
      },
      {
        'title': 'ইশরাক সময়',
        'time': _convertDigitsToBengali(formattedIshrak),
        'icon': Icons.filter_hdr_outlined
      },
      {
        'title': 'চাশত (দুহা) সময়',
        'time': _convertDigitsToBengali(formattedChasht),
        'icon': Icons.brightness_6_outlined
      },
      {
        'title': 'আওয়াবিন সময়',
        'time': _convertDigitsToBengali(formattedAwwabin),
        'icon': Icons.spa_outlined
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.45,
      ),
      itemCount: nafalTimes.length,
      itemBuilder: (context, index) {
        final item = nafalTimes[index];
        return _GlassCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(item['icon'], color: const Color(0xFFFFD460).withOpacity(0.9), size: 20),
                    const Icon(Icons.info_outline, color: Color(0xFFA6ADBB), size: 14),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['title'],
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFA6ADBB),
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item['time'],
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFF9F9FA),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatTo12h(String time24h) {
    try {
      final inputFormat = DateFormat('HH:mm');
      final outputFormat = DateFormat('hh:mm a');
      final date = inputFormat.parse(time24h);
      return outputFormat.format(date);
    } catch (_) {
      return time24h;
    }
  }

  // Translates AM/PM to Bengali equivalent
  String _formatTo12hBengali(String timeStr12h) {
    return timeStr12h
        .replaceAll('AM', 'ভোর')
        .replaceAll('PM', 'দুপুর/সন্ধ্যা')
        .replaceAll('am', 'ভোর')
        .replaceAll('pm', 'দুপুর/সন্ধ্যা');
  }
}

/// A highly reusable and responsive premium glassmorphic container widget
class _GlassCard extends StatelessWidget {
  final Widget child;

  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.09),
              width: 1.0,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
