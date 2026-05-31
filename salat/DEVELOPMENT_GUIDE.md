# 🕌 স্থানীয় সালাত অ্যাপ (সালাত) - টেকনিক্যাল ডেভেলপমেন্ট গাইড

স্বাগতম! এই নির্দেশিকায় **Project IDX**-এর অভ্যন্তরে **Flutter** ব্যবহার করে কীভাবে একটি প্রিমিয়াম, ব্যবহারকারী-নিয়ন্ত্রিত এবং অফলাইন-ফার্স্ট স্থানীয় মসজিদের জামা’আতের সময়সূচী সম্বলিত সালাত অ্যাপ তৈরি এবং কনফিগার করবেন তা ধাপে ধাপে বর্ণনা করা হয়েছে।

অ্যাপ্লিকেশনটি **ফিচার-ফার্স্ট আর্কিটেকচার** অনুসরণ করে তৈরি করা হয়েছে এবং এটি সম্পূর্ণভাবে **অফলাইন-ফার্স্ট**। এটি স্থানীয় মসজিদের নির্ধারিত জামা’আতের সময়সূচীর সাথে জ্যোতির্বিজ্ঞানীয় হিসাব (যেমন: সূর্যোদয়, নিষিদ্ধ সময় এবং নফল ওয়াক্ত)-কে স্বয়ংক্রিয়ভাবে একত্রিত করে।

---

## 📂 প্রজেক্টের ফোল্ডার স্ট্রাকচার ম্যাপ

আপনার অ্যাপের সম্পূর্ণ ফাইল ও ফোল্ডার বিন্যাস নিচে দেওয়া হলো:

```
salat/
├── pubspec.yaml                       # অ্যাপের ডিপেন্ডেন্সি (Adhan, Hive, Firestore, Rivers)
├── DEVELOPMENT_GUIDE.md               # এই টেকনিক্যাল রোডম্যাপ এবং নির্দেশিকা (বাংলা)
└── lib/
    ├── main.dart                      # বুটস্ট্র্যাপিং, Hive ডাটাবেস ইনিশিয়ালাইজেশন এবং seed ডেটা
    ├── data/
    │   └── models/
    │       └── mosque_models.dart     # MosqueProfile এবং JamatSchedule স্কিমা [Hive/Firestore]
    ├── domain/
    │   └── calculators/
    │       └── prayer_calculator.dart # মূল হিসাবসমূহ (তাহাজ্জুদ, ইশরাক, নিষিদ্ধ সময় ইত্যাদি)
    └── presentation/
        └── dashboard/
            └── dashboard_screen.dart  # প্রিমিয়াম গ্লাস মরফিক ড্যাশবোর্ড স্ক্রিন (বাংলা)
```

---

## 🛠️ স্টেপ ১: Hive ডাটাবেস সেটআপ ও ইনিশিয়ালাইজেশন

অ্যাপটি প্রথমবার রান করার সময় ডিভাইসের লোকাল স্টোরেজে Hive ডাটাবেসটি ইনিশিয়ালাইজ করতে হবে, ডাটা মডেলের জন্য `TypeAdapter` সমূহ রেজিস্টার করতে হবে এবং স্টোরেজ বক্সগুলো ওপেন করতে হবে। এর ফলে ইন্টারনেট সংযোগ ছাড়াই ব্যবহারকারী তাৎক্ষণিকভাবে অ্যাপের ডেটা দেখতে পাবেন।

আপনার `lib/main.dart` ফাইলে নিচের কোডটি ব্যবহার করুন:

```dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

// লোকাল ইম্পোর্টস
import 'data/models/mosque_models.dart';
import 'presentation/dashboard/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // ১. লোকাল ডিস্ক স্টোরেজে Hive ডাটাবেস ইনিশিয়ালাইজেশন
  await Hive.initFlutter();
  
  // real-world প্রোজেক্টে build_runner চালানোর পর এই অ্যাডাপ্টারগুলো রেজিস্টার করুন:
  // Hive.registerAdapter(MosqueProfileAdapter());
  // Hive.registerAdapter(JamatScheduleAdapter());

  final mosqueBox = await Hive.openBox('mosque_box');
  final jamatBox = await Hive.openBox('jamat_box');

  // ২. ডেমো ডেটা ইনপুট (ঢাকা অঞ্চলের কো-অর্ডিনেট ব্যবহার করে হিসাব পরীক্ষার জন্য)
  final mockMosque = MosqueProfile(
    id: "baitul_mukarram_100",
    name: "বায়তুল মোকাররম জাতীয় মসজিদ",
    address: "ঢাকা, বাংলাদেশ",
    latitude: 23.7298,
    longitude: 90.4128,
    calculationMethod: "KARACHI",
    madhab: "HANAFI",
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
  await mosqueBox.put('active_mosque', mockMosque);

  final mockJamat = JamatSchedule(
    mosqueId: "baitul_mukarram_100",
    dateKey: "2026-06-01",
    fajr: "04:45",
    dhuhr: "13:30",
    asr: "17:15",
    maghrib: "18:45",
    isha: "20:15",
    updatedAt: DateTime.now(),
    updatedBy: "local_moderator_99",
  );
  await jamatBox.put('active_jamat', mockJamat);

  runApp(const SalatApp());
}

class SalatApp extends StatelessWidget {
  const SalatApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // লোকাল Hive বক্স থেকে ডেটা রিড করুন
    final mosqueBox = Hive.box('mosque_box');
    final jamatBox = Hive.box('jamat_box');

    final activeMosque = mosqueBox.get('active_mosque') as MosqueProfile;
    final activeJamat = jamatBox.get('active_jamat') as JamatSchedule;

    return MaterialApp(
      title: 'সালাত - স্থানীয় মসজিদ সময়সূচী',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F111E),
        textTheme: GoogleFonts.outfitTextTheme(
          ThemeData.dark().textTheme,
        ),
      ),
      home: SalatDashboard(
        activeMosque: activeMosque,
        jamatSchedule: activeJamat,
      ),
    );
  }
}
```

---

## 🗄️ স্টেপ ২: ডাটাবেস স্কিমা ও ডিজাইন

### ক. লোকাল স্টোরেজ (Hive / SQLite) কৌশল
Hive হচ্ছে একটি অত্যন্ত দ্রুতগতির বাইনারি অবজেক্ট ডাটাবেস। আমাদের Dart মডেলের উপর ভিত্তি করে:
১. আমরা `build_runner` রান করার মাধ্যমে বাইনারি টাইপ অ্যাডাপ্টার তৈরি করি (`mosque_models.g.dart`)।
২. Hive খুব দ্রুত লোকাল ডিস্ক থেকে ডেটা তুলে আনে, যার ফলে ইন্টারনেট ছাড়াই **১ মিলিসেকেন্ডেরও কম সময়ে** অ্যাপ লোড সম্পন্ন হয়।

### খ. ক্লাউড ডাটাবেস (Firebase Firestore) ডিজাইন
ক্লাউড ডাটাবেস এমনভাবে ডিজাইন করা হয়েছে যাতে একাধিক ব্যবহারকারী একটি নির্দিষ্ট মসজিদের সময়সূচী আপডেট বা দেখতে পারেন। আমরা এখানে স্থির ডাটা (যেমন মসজিদের প্রোফাইল, ঠিকানা) এবং পরিবর্তনশীল ডাটা (যেমন দৈনিক জামাআতের সময়সূচী)-কে আলাদা ডকউমেন্টে সাজিয়েছি।

```
/mosques/ (কালেকশন)
  └── {mosqueId} (ডকুমেন্ট)
       ├── name (String - মসজিদের নাম)
       ├── address (String - ঠিকানা)
       ├── location (GeoPoint - জিপিএস কো-অর্ডিনেট)
       ├── calculationMethod (String - ডিফল্ট "KARACHI")
       ├── madhab (String - ডিফল্ট "HANAFI")
       ├── creatorId (String - পরিচালকের আইডি)
       ├── createdAt (Timestamp - সৃষ্টির সময়)
       └── jamat_times/ (সাব-কালেকশন)
            └── active (ডকুমেন্ট - রিয়েল-টাইম জামাআত সময়)
                 ├── fajr (String: "hh:mm")
                 ├── dhuhr (String: "hh:mm")
                 ├── asr (String: "hh:mm")
                 ├── maghrib (String: "hh:mm")
                 ├── isha (String: "hh:mm")
                 ├── updatedAt (Timestamp)
                 └── updatedBy (String: পরিচালকের ইউজার আইডি)
```

---

## 🔄 স্টেপ ৩: অফলাইন-ফার্স্ট সিনক্রোনাইজেশন আর্কিটেকচার

ইন্টারনেট দুর্বল বা বিচ্ছিন্ন থাকলে (যেমন মসজিদের বেসমেন্টে বা প্রত্যন্ত অঞ্চলে) যাতে পরিচালকের দেওয়া আপডেটেড সময় লোকাল ডিভাইসে সংরক্ষিত থাকে, সেজন্য আমরা একটি **লোকাল-ফার্স্ট, সিঙ্ক-লেটার কিউ (Sync Queue)** ব্যবহার করি।

```mermaid
graph TD
    A[পরিচালক অ্যাপে জামাআতের সময় পরিবর্তন করলেন] --> B[তাত্ক্ষণিকভাবে লোকাল Hive বক্সে সংরক্ষণ]
    B --> C[লোকাল অবজেক্টে isDirty = true সেট করা]
    C --> D{ইন্টারনেট সংযোগ আছে কি?}
    D -- হ্যাঁ --> E[Firebase Firestore-এ আপডেট পাঠানো]
    E --> F[লোকাল অবজেক্টে isDirty = false সেট করা]
    D -- না --> G[পেন্ডিং কিউতে টাস্কটি যুক্ত করা]
    G --> H[ইন্টারনেট সংযোগ আসার জন্য অপেক্ষা]
    H --> D
```

### রিয়েল-টাইম ক্লাউড লিসেনার কোড:
পরিচালক কোনো ক্লাউড ডাটা পরিবর্তন করলে তা যেন সাথে সাথে সকল সাধারণ ব্যবহারকারীর লোকাল Hive ডাটাবেসে সিঙ্ক হয়ে যায়, সেজন্য এই লিসেনার সার্ভিসটি ব্যবহার করা হয়:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import '../../data/models/mosque_models.dart';

class MosqueSyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // ফায়ারস্টোর থেকে পরিবর্তন লক্ষ্য করে সাথে সাথে লোকাল Hive বক্স আপডেট করে
  void setupRealtimeSync(String mosqueId) {
    _firestore
        .collection('mosques')
        .doc(mosqueId)
        .collection('jamat_times')
        .doc('active')
        .snapshots()
        .listen((snapshot) async {
          if (snapshot.exists && snapshot.data() != null) {
            final data = snapshot.data()!;
            final localBox = Hive.box<JamatSchedule>('jamat_box');
            
            final updatedSchedule = JamatSchedule(
              mosqueId: mosqueId,
              dateKey: DateTime.now().toIso8601String().substring(0, 10),
              fajr: data['fajr'] ?? '05:00',
              dhuhr: data['dhuhr'] ?? '13:30',
              asr: data['asr'] ?? '17:15',
              maghrib: data['maghrib'] ?? '18:45',
              isha: data['isha'] ?? '20:15',
              updatedAt: (data['updatedAt'] as Timestamp).toDate(),
              updatedBy: data['updatedBy'] ?? 'server',
              isDirty: false,
            );
            
            // লোকাল ডাটাবেস সাথে সাথে আপডেট করুন
            await localBox.put('active_jamat', updatedSchedule);
          }
        });
  }
}
```

---

## 📐 স্টেপ ৪: গতিশীল জ্যোতির্বিজ্ঞানীয় হিসাবসমূহ

ডিভাইসের জিপিএস অবস্থান (অক্ষাংশ ও দ্রাঘিমাংশ) ব্যবহার করে সেকেন্ডারি সময়সূচীগুলো গাণিতিকভাবে হিসাব করা হয়:

- **ফজরের শেষ সময় (ফজর লিমিট):** ফজরের শুরু হতে সূর্যোদয়ের আগ পর্যন্ত।
- **সেহরির শেষ সময়:** সুবহে সাদেক বা ফজরের ওয়াক্ত শুরুর সাথে সাথে সেহরির সময় শেষ হয়।
- **ইফতারের সময়:** সূর্যাস্ত বা মাগরিবের ওয়াক্ত শুরু হওয়ার সাথে সাথেই ইফতারের সময় শুরু হয়।
- **তাহাজ্জুদের শেষ সময়:** ফজরের ওয়াক্ত শুরু হওয়ার ঠিক পূর্ব পর্যন্ত তাহাজ্জুদ পড়া যায়।
- **তাহাজ্জুদ ওয়াক্ত শুরুর সময়:** রাতের শেষ এক-তৃতীয়াংশ হিসাব করে এটি বের করা হয়:
  $$\text{রাতের দৈর্ঘ্য} = \text{ফজরের শুরুর সময় (পরের দিন)} - \text{সূর্যাস্ত (আজ)}$$
  $$\text{তাহাজ্জুদ শুরু} = \text{সূর্যাস্ত (আজ)} + \left(\frac{2}{3} \times \text{রাতের দৈর্ঘ্য}\right)$$
- **ইশরাক নামাজ:** সূর্যোদয়ের ঠিক **১৫ মিনিট পর** (নিষিদ্ধ সূর্যোদয় সময় শেষ হওয়ার পর) ইশরাকের ওয়াক্ত শুরু হয়।
- **চাশত (দুহা) নামাজ:** সূর্যোদয়ের **৩৫ মিনিট পর** শুরু হয়ে যোহরের ওয়াক্ত শুরুর **১৫ মিনিট পূর্ব পর্যন্ত** (নিষিদ্ধ যাওলাল ওয়াক্ত শুরুর পূর্ব পর্যন্ত) পড়া যায়।
- **আওয়াবিন নামাজ:** মাগরিবের নামাজের **১৫ মিনিট পর** শুরু হয়ে এশার ওয়াক্ত শুরুর পূর্ব পর্যন্ত পড়া যায়।
- **নামাজের নিষিদ্ধ ৩টি সময়:**
  ১. **সূর্যোদয়ের সময়:** সূর্যোদয়ের পর প্রথম ১৫ মিনিট।
  ২. **দ্বিপ্রহর বা জাওয়াল:** যোহর ওয়াক্ত শুরুর ঠিক পূর্ববর্তী ১৫ মিনিট (সূর্য যখন ঠিক মাথার উপর থাকে)।
  ৩. **সূর্যাস্তের সময়:** মাগরিবের ওয়াক্ত শুরুর পূর্ববর্তী ১৫ মিনিট (আজকের আসরের ফরজ ব্যতীত অন্য কোনো নামাজ পড়া সম্পূর্ণ নিষিদ্ধ)।

---

## 🚀 স্টেপ ৫: কীভাবে প্রজেক্ট রান এবং কোড জেনারেট করবেন

প্রজেক্টটি আপনার লোকাল সিস্টেমে রান করতে এবং Hive অবজেক্ট অ্যাডাপ্টার কম্পাইল করতে Project IDX টার্মিনালে নিচের কম্যান্ডগুলো রান করুন:

### ১. ডিপেন্ডেন্সি প্যাকেজ ডাউনলোড করুন:
```bash
flutter pub get
```

### 2. টাইপ অ্যাডাপ্টার তৈরি করুন (`mosque_models.g.dart`):
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### ৩. লোকাল এমুলেটর বা ওয়েবে প্রজেক্টটি রান করুন:
```bash
flutter run
```

---

## 📈 অপ্টিমাইজেশান ও ভিজ্যুয়াল ডিজাইন চয়েস

> [!TIP]
> - **গ্লাস মরফিজম অপ্টিমাইজেশান:** `ImageFilter.blur` প্রসেসিং জিপিইউ-এর উপর চাপ সৃষ্টি করতে পারে। আমাদের তৈরি `_GlassCard` উইজেটটি এমনভাবে অপ্টিমাইজ করা হয়েছে যেন এটি শুধুমাত্র লেআউট পরিবর্তনের সময় রেন্ডার হয় এবং এতে হালকা ব্যাকগ্রাউন্ড ব্যবহার করা হয়েছে যাতে লেখাগুলো চমৎকারভাবে ফুটে ওঠে।
> - **তাত্ক্ষণিক নিষিদ্ধ সময়ের সতর্কতা:** আমাদের ড্যাশবোর্ড প্রতি সেকেন্ডে লোকাল সময় ও জিপিএস হিসাব পরীক্ষা করে। ফলে কোনো ব্যবহারকারী নিষিদ্ধ সময়ের ভেতরে প্রবেশ করলেই লাল রঙের হাই-কন্ট্রাস্ট সতর্কবার্তা ব্যানারটি স্ক্রিনে ভেসে ওঠে।
