// SQLite schema and demo seed for شفا.
//
// The app is offline-first: one local database holds doctors, clinics, working
// hours, appointments, jobs and applications. Switching role inside the app
// therefore shows the same data from the other side (a patient booking appears
// on the doctor's dashboard immediately).

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

const kDbVersion = 1;
const kDbFileName = 'shifa.db';

const kSchema = <String>[
  '''
  CREATE TABLE doctors(
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    specialty TEXT NOT NULL,
    city TEXT NOT NULL,
    bio TEXT NOT NULL DEFAULT '',
    phone TEXT NOT NULL DEFAULT '',
    fee INTEGER NOT NULL DEFAULT 0,
    experience INTEGER NOT NULL DEFAULT 0,
    rating REAL NOT NULL DEFAULT 0,
    is_me INTEGER NOT NULL DEFAULT 0
  )''',
  '''
  CREATE TABLE clinics(
    id INTEGER PRIMARY KEY,
    doctor_id INTEGER NOT NULL REFERENCES doctors(id),
    name TEXT NOT NULL,
    address TEXT NOT NULL DEFAULT '',
    city TEXT NOT NULL DEFAULT '',
    phone TEXT NOT NULL DEFAULT '',
    slot_minutes INTEGER NOT NULL DEFAULT 20,
    is_open INTEGER NOT NULL DEFAULT 1
  )''',
  '''
  CREATE TABLE working_hours(
    clinic_id INTEGER NOT NULL REFERENCES clinics(id),
    weekday INTEGER NOT NULL,
    start_min INTEGER NOT NULL DEFAULT 1020,
    end_min INTEGER NOT NULL DEFAULT 1260,
    is_active INTEGER NOT NULL DEFAULT 1,
    PRIMARY KEY(clinic_id, weekday)
  )''',
  '''
  CREATE TABLE appointments(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    doctor_id INTEGER NOT NULL REFERENCES doctors(id),
    clinic_id INTEGER NOT NULL REFERENCES clinics(id),
    patient_name TEXT NOT NULL,
    patient_phone TEXT NOT NULL DEFAULT '',
    date TEXT NOT NULL,
    start_min INTEGER NOT NULL,
    end_min INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    notes TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL
  )''',
  '''
  CREATE UNIQUE INDEX idx_appointments_slot
    ON appointments(clinic_id, date, start_min)
    WHERE status != 'cancelled' ''',
  'CREATE INDEX idx_appointments_doctor ON appointments(doctor_id, date)',
  'CREATE INDEX idx_appointments_phone ON appointments(patient_phone)',
  '''
  CREATE TABLE jobs(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    doctor_id INTEGER NOT NULL REFERENCES doctors(id),
    clinic_id INTEGER REFERENCES clinics(id),
    title TEXT NOT NULL,
    role_type TEXT NOT NULL DEFAULT 'تمريض',
    city TEXT NOT NULL DEFAULT '',
    shift TEXT NOT NULL DEFAULT 'كامل',
    salary_min INTEGER NOT NULL DEFAULT 0,
    salary_max INTEGER NOT NULL DEFAULT 0,
    description TEXT NOT NULL DEFAULT '',
    requirements TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'open',
    created_at TEXT NOT NULL
  )''',
  '''
  CREATE TABLE nurses(
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    city TEXT NOT NULL DEFAULT '',
    specialty TEXT NOT NULL DEFAULT '',
    experience INTEGER NOT NULL DEFAULT 0,
    license_no TEXT NOT NULL DEFAULT '',
    phone TEXT NOT NULL DEFAULT '',
    bio TEXT NOT NULL DEFAULT '',
    is_me INTEGER NOT NULL DEFAULT 0
  )''',
  '''
  CREATE TABLE applications(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    job_id INTEGER NOT NULL REFERENCES jobs(id),
    nurse_id INTEGER NOT NULL REFERENCES nurses(id),
    nurse_name TEXT NOT NULL,
    note TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'new',
    created_at TEXT NOT NULL,
    UNIQUE(job_id, nurse_id)
  )''',
  '''
  CREATE TABLE settings(
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
  )''',
];

Future<void> createSchema(Database db) async {
  final batch = db.batch();
  for (final stmt in kSchema) {
    batch.execute(stmt);
  }
  await batch.commit(noResult: true);
}

/// Opens (and on first run creates and seeds) the app database.
Future<Database> openAppDb({
  DatabaseFactory? factory,
  String? path,
  DateTime? now,
}) async {
  final f = factory ?? databaseFactory;
  final dbPath = path ?? p.join(await getDatabasesPath(), kDbFileName);
  return f.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: kDbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await createSchema(db);
        await seedDemo(db, now: now);
      },
    ),
  );
}

/// Wipes the local data and seeds the demo content again.
Future<void> resetDemo(Database db, {DateTime? now}) async {
  final batch = db.batch();
  for (final t in [
    'applications',
    'jobs',
    'appointments',
    'working_hours',
    'clinics',
    'doctors',
    'nurses',
    'settings',
  ]) {
    batch.delete(t);
  }
  await batch.commit(noResult: true);
  // AUTOINCREMENT counters must reset too, otherwise the re-seeded job ids no
  // longer match the application rows that reference them.
  await db.delete('sqlite_sequence',
      where: "name IN ('jobs','appointments','applications')");
  await seedDemo(db, now: now);
}

Future<void> seedDemo(Database db, {DateTime? now}) async {
  final today = DateTime.now();
  final base = DateTime(now?.year ?? today.year, now?.month ?? today.month, now?.day ?? today.day);
  String dk(int offset) => dateKey(base.add(Duration(days: offset)));

  final b = db.batch();

  // --- Doctors -------------------------------------------------------------
  const doctors = <List<Object?>>[
    [1, 'د. سارة عبد الرحمن', 'باطنة', 'القاهرة', 'استشاري باطنة وأمراض الجهاز الهضمي، خبرة 12 سنة في تشخيص وعلاج الحالات المزمنة. عضو الجمعية المصرية للباطنة.', '01001234501', 200, 12, 4.9, 1],
    [2, 'د. أحمد فتحي', 'أطفال', 'القاهرة', 'أخصائي طب الأطفال وحديثي الولادة، متابعة النمو والتطعيمات والرضاعة.', '01001234502', 180, 9, 4.7, 0],
    [3, 'د. منى الشربيني', 'جلدية', 'الجيزة', 'أخصائية جلدية وتجميل بالليزر، خبرة في علاج حب الشباب والتصبغات والبشرة الحساسة.', '01001234503', 250, 7, 4.8, 0],
    [4, 'د. خالد عبد الله', 'قلب', 'الإسكندرية', 'استشاري قلب وأوعية دموية، قسطرة تشخيصية وعلاجية، متابعة ضغط ودهون.', '01001234504', 350, 15, 4.9, 0],
    [5, 'د. ياسمين كامل', 'نساء وتوليد', 'المنصورة', 'استشارية نساء وتوليد، متابعة حمل وعلاج تأخر الإنجاب والأمراض النسائية.', '01001234505', 300, 11, 4.6, 0],
    [6, 'د. طارق حسين', 'عظام', 'طنطا', 'استشاري جراحة عظام وإصابات الملاعب، مناظير الركبة والكتف.', '01001234506', 220, 8, 4.5, 0],
    [7, 'د. نورهان عادل', 'عيون', 'القاهرة', 'أخصائية طب وجراحة العيون، قياس نظر وعلاج جفاف العين والقرنية المخروطية.', '01001234507', 230, 6, 4.8, 0],
    [8, 'د. حسام الدين', 'أنف وأذن', 'الجيزة', 'استشاري أنف وأذن وحنجرة، علاج الجيوب الأنفية وتجميل الأنف وقياس السمع.', '01001234508', 200, 10, 4.4, 0],
  ];
  for (final d in doctors) {
    b.insert('doctors', {
      'id': d[0],
      'name': d[1],
      'specialty': d[2],
      'city': d[3],
      'bio': d[4],
      'phone': d[5],
      'fee': d[6],
      'experience': d[7],
      'rating': d[8],
      'is_me': d[9],
    });
  }

  // --- Clinics -------------------------------------------------------------
  const clinics = <List<Object?>>[
    [1, 1, 'عيادة النيل الباطنية', '12 شارع عباس العقاد، مدينة نصر', 'القاهرة', '01001234501', 20, 1],
    [2, 2, 'مركز صحة الطفل', '5 شارع 9، المعادي', 'القاهرة', '01001234502', 15, 1],
    [3, 3, 'عيادة الجلدية والليزر', '30 شارع جامعة الدول، المهندسين', 'الجيزة', '01001234503', 15, 1],
    [4, 4, 'مركز القلب التخصصي', '7 شارع فوزي معاذ، سموحة', 'الإسكندرية', '01001234504', 20, 1],
    [5, 5, 'عيادة النساء والتوليد', '18 شارع الجمهورية', 'المنصورة', '01001234505', 20, 1],
    [6, 6, 'مركز العظام والإصابات', '3 شارع البحر', 'طنطا', '01001234506', 15, 1],
    [7, 7, 'مركز النور للعيون', '44 شارع الحجاز، مصر الجديدة', 'القاهرة', '01001234507', 10, 1],
    [8, 8, 'عيادة الأنف والأذن', '9 شارع التحرير، الدقي', 'الجيزة', '01001234508', 15, 1],
  ];
  for (final c in clinics) {
    b.insert('clinics', {
      'id': c[0],
      'doctor_id': c[1],
      'name': c[2],
      'address': c[3],
      'city': c[4],
      'phone': c[5],
      'slot_minutes': c[6],
      'is_open': c[7],
    });
  }

  // --- Working hours -------------------------------------------------------
  // Default: Sunday–Thursday evenings, Friday off, Saturday morning.
  for (var clinicId = 1; clinicId <= 8; clinicId++) {
    for (var wd = 0; wd <= 6; wd++) {
      final active = wd != 5; // Friday closed
      var start = 1020; // 5:00 PM
      var end = 1260; // 9:00 PM
      if (wd == 6) {
        start = 600; // 10:00 AM
        end = 780; // 1:00 PM
      }
      if (clinicId == 7) {
        start = 600;
        end = 840; // 10:00 AM – 2:00 PM
      }
      if (clinicId == 4) {
        start = 1080; // 6:00 PM
        end = 1320; // 10:00 PM
      }
      b.insert('working_hours', {
        'clinic_id': clinicId,
        'weekday': wd,
        'start_min': start,
        'end_min': end,
        'is_active': active ? 1 : 0,
      });
    }
  }

  // --- Appointments --------------------------------------------------------
  final appts = <List<Object?>>[
    // Past, completed (they feed the doctor's month revenue).
    [-9, 1020, 'هدى عبد العظيم', '01000000011', ApptStatus.completed, 1, 1, 1],
    [-7, 1060, 'سامح راضي', '01000000012', ApptStatus.completed, 1, 1, 1],
    [-5, 1100, 'أمينة فتحي', '01000000013', ApptStatus.completed, 1, 1, 1],
    [-3, 1020, 'طارق منير', '01000000014', ApptStatus.completed, 1, 1, 1],
    [-1, 1140, 'إيمان شعبان', '01000000015', ApptStatus.completed, 1, 1, 1],
    // Today.
    [0, 1020, 'محمود سيد', '01000000001', ApptStatus.confirmed, 1, 1, 1],
    [0, 1060, 'سلمى فؤاد', '01000000016', ApptStatus.pending, 1, 1, 1],
    [0, 1100, 'عمر خالد', '01000000017', ApptStatus.pending, 1, 1, 1],
    // Tomorrow and later.
    [1, 1020, 'داليا سمير', '01000000018', ApptStatus.confirmed, 1, 1, 1],
    [2, 1080, 'مصطفى كامل', '01000000019', ApptStatus.pending, 1, 1, 1],
    // The same demo patient, with another doctor.
    [3, 960, 'محمود سيد', '01000000001', ApptStatus.confirmed, 3, 3, 1],
  ];
  for (final a in appts) {
    final date = dk(a[0] as int);
    final start = a[1] as int;
    final doctorId = a[5] as int;
    final clinicId = a[6] as int;
    final slot = a[7] as int;
    b.insert('appointments', {
      'doctor_id': doctorId,
      'clinic_id': clinicId,
      'patient_name': a[2],
      'patient_phone': a[3],
      'date': date,
      'start_min': start,
      'end_min': start + slot * (clinicId == 1 ? 20 : 15),
      'status': a[4],
      'notes': '',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // --- Nurses --------------------------------------------------------------
  const nurses = <List<Object?>>[
    [1, 'منة الله سامي', 'القاهرة', 'تمريض عناية مركزة', 4, 'NR-2291', '01000000002', 'ممرضة عناية مركزة، شغلت في مستشفى خاص 4 سنين، شهادات BLS و ACLS.', 1],
    [2, 'هدير مصطفى', 'القاهرة', 'تمريض باطنة', 6, 'NR-1834', '01000000021', 'خبرة 6 سنين في أقسام الباطنة والطوارئ.', 0],
    [3, 'أسماء رجب', 'الجيزة', 'تمريض عمليات', 3, 'NR-3120', '01000000022', 'تمريض عمليات وغرف تعقيم.', 0],
    [4, 'كريم صابر', 'القاهرة', 'تمريض عناية مركزة', 5, 'NR-1907', '01000000023', 'عناية مركزة وأجهزة تنفس صناعي.', 0],
  ];
  for (final n in nurses) {
    b.insert('nurses', {
      'id': n[0],
      'name': n[1],
      'city': n[2],
      'specialty': n[3],
      'experience': n[4],
      'license_no': n[5],
      'phone': n[6],
      'bio': n[7],
      'is_me': n[8],
    });
  }

  // --- Jobs ----------------------------------------------------------------
  final jobs = <Map<String, Object?>>[
    {
      'doctor_id': 1,
      'clinic_id': 1,
      'title': 'ممرض/ة عناية مركزة',
      'role_type': 'تمريض',
      'city': 'القاهرة',
      'shift': 'مسائي',
      'salary_min': 8000,
      'salary_max': 11000,
      'description': 'مطلوب ممرض/ة لعيادة باطنة بمدينة نصر، متابعة أجهزة ومرضى الحالات المزمنة، دوام مسائي من 5 لـ 9.',
      'requirements': 'خبرة سنتين على الأقل في العناية أو الباطنة\nشهادة تمريض معتمدة\nيفضَّل BLS',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
    },
    {
      'doctor_id': 1,
      'clinic_id': 1,
      'title': 'ممرضة استقبال وتنسيق مواعيد',
      'role_type': 'استقبال',
      'city': 'القاهرة',
      'shift': 'مسائي',
      'salary_min': 5000,
      'salary_max': 6500,
      'description': 'استقبال المرضى وتنسيق المواعيد على النظام، خبرة في التعامل مع الجمهور.',
      'requirements': 'لباقة في التعامل\nإجادة استخدام الكمبيوتر',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
    },
    {
      'doctor_id': 2,
      'clinic_id': 2,
      'title': 'ممرضة أطفال',
      'role_type': 'تمريض',
      'city': 'القاهرة',
      'shift': 'صباحي',
      'salary_min': 7000,
      'salary_max': 9000,
      'description': 'ممرضة لعيادة أطفال بالمعادي، تطعيمات ومتابعة نمو، دوام صباحي.',
      'requirements': 'خبرة في تمريض الأطفال\nصبر وتعامل جيد مع الأطفال',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    },
    {
      'doctor_id': 4,
      'clinic_id': 4,
      'title': 'ممرض عمليات',
      'role_type': 'تمريض',
      'city': 'الإسكندرية',
      'shift': 'كامل',
      'salary_min': 10000,
      'salary_max': 13000,
      'description': 'مركز قلب بسموحة محتاج ممرض عمليات للقسطرة، دوام كامل مع نوبتجيات.',
      'requirements': 'خبرة عمليات أو قسطرة\nمعرفة بأدوات التعقيم',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 8)).toIso8601String(),
    },
    {
      'doctor_id': 3,
      'clinic_id': 3,
      'title': 'فني أشعة',
      'role_type': 'فني',
      'city': 'الجيزة',
      'shift': 'مسائي',
      'salary_min': 6000,
      'salary_max': 8000,
      'description': 'تشغيل جهاز أشعة عادية وسونار بعيادة جلدية وتجميل بالمهندسين.',
      'requirements': 'مؤهل فني أشعة\nخبرة سنة على الأقل',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
    },
    {
      'doctor_id': 5,
      'clinic_id': 5,
      'title': 'ممرضة حضّانة',
      'role_type': 'تمريض',
      'city': 'المنصورة',
      'shift': 'كامل',
      'salary_min': 7000,
      'salary_max': 9000,
      'description': 'حضّانة أطفال بالمنصورة، رعاية حديثي الولادة تحت إشراف طبي.',
      'requirements': 'خبرة حضّانة\nيفضَّل شهادة إنعاش حديثي الولادة',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 6)).toIso8601String(),
    },
    {
      'doctor_id': 6,
      'clinic_id': 6,
      'title': 'مشرف تمريض',
      'role_type': 'إدارة',
      'city': 'طنطا',
      'shift': 'كامل',
      'salary_min': 12000,
      'salary_max': 15000,
      'description': 'مركز عظام بطنطا محتاج مشرف تمريض لإدارة فريق 6 ممرضين وجداول النوبتجيات.',
      'requirements': 'خبرة إشراف 3 سنين\nمهارات إدارة وتقارير',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 4)).toIso8601String(),
    },
    {
      'doctor_id': 7,
      'clinic_id': 7,
      'title': 'ممرض/ة عيون',
      'role_type': 'تمريض',
      'city': 'القاهرة',
      'shift': 'صباحي',
      'salary_min': 5500,
      'salary_max': 7000,
      'description': 'مساعدة في فحوصات النظر والليزر بمركز عيون بمصر الجديدة.',
      'requirements': 'خبرة سنة\nدقة في التعامل مع الأجهزة',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 7)).toIso8601String(),
    },
    {
      'doctor_id': 8,
      'clinic_id': 8,
      'title': 'ممرضة أنف وأذن',
      'role_type': 'تمريض',
      'city': 'الجيزة',
      'shift': 'مسائي',
      'salary_min': 6000,
      'salary_max': 7500,
      'description': 'عيادة أنف وأذن بالدقي، مساعدة في قياس السمع والمناظير.',
      'requirements': 'خبرة عيادات\nمعرفة بقياس السمع',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 9)).toIso8601String(),
    },
    {
      'doctor_id': 2,
      'clinic_id': 2,
      'title': 'ممرض منزلي (زيارات)',
      'role_type': 'تمريض',
      'city': 'القاهرة',
      'shift': 'مرن',
      'salary_min': 6000,
      'salary_max': 9000,
      'description': 'زيارات منزلية لحالات أطفال مزمنة، مواعيد مرنة بعدد زيارات أسبوعي.',
      'requirements': 'خبرة حقن ومحاليل\nرخصة قيادة أفضل',
      'status': 'open',
      'created_at': DateTime.now().subtract(const Duration(days: 10)).toIso8601String(),
    },
  ];
  for (final j in jobs) {
    b.insert('jobs', j);
  }

  // --- Applications --------------------------------------------------------
  final apps = <Map<String, Object?>>[
    {'job_id': 1, 'nurse_id': 2, 'nurse_name': 'هدير مصطفى', 'note': 'خبرة 6 سنين باطنة وطوارئ، متاحة تبدأ فورًا.', 'status': 'accepted', 'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String()},
    {'job_id': 1, 'nurse_id': 4, 'nurse_name': 'كريم صابر', 'note': 'شغال عناية مركزة في مستشفى حكومي وعايز أنقل.', 'status': 'new', 'created_at': DateTime.now().subtract(const Duration(hours: 20)).toIso8601String()},
    {'job_id': 1, 'nurse_id': 1, 'nurse_name': 'منة الله سامي', 'note': 'خبرة 4 سنين عناية مركزة، شهادات BLS و ACLS، ساكنة مدينة نصر.', 'status': 'new', 'created_at': DateTime.now().subtract(const Duration(hours: 6)).toIso8601String()},
    {'job_id': 3, 'nurse_id': 1, 'nurse_name': 'منة الله سامي', 'note': 'بحب شغل الأطفال جدًا، واشتغلت فترة في حضّانة.', 'status': 'rejected', 'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String()},
  ];
  for (final a in apps) {
    b.insert('applications', a);
  }

  b.insert('settings', {'key': 'role', 'value': 'patient'});
  b.insert('settings', {'key': 'patient_name', 'value': 'محمود سيد'});
  b.insert('settings', {'key': 'patient_phone', 'value': '01000000001'});

  await b.commit(noResult: true);
}
