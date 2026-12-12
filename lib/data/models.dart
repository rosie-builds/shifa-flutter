// Data models for شفا (Shifa).
//
// Everything here is plain Dart so the same objects can be built from SQLite
// rows, from the seed data, and from test fixtures.

const kSpecialties = <String>[
  'باطنة',
  'أطفال',
  'قلب',
  'جلدية',
  'عيون',
  'أنف وأذن',
  'نساء وتوليد',
  'عظام',
  'أسنان',
  'مخ وأعصاب',
  'مسالك',
  'تغذية',
];

const kCities = <String>[
  'القاهرة',
  'الجيزة',
  'الإسكندرية',
  'المنصورة',
  'طنطا',
  'أسيوط',
];

const kJobTypes = <String>[
  'تمريض',
  'فني',
  'استقبال',
  'إدارة',
];

const kShifts = <String>['صباحي', 'مسائي', 'كامل', 'مرن'];

const kWeekdays = <String>[
  'الأحد',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
];

const kMonths = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// Appointment status values stored as plain strings.
class ApptStatus {
  static const pending = 'pending';
  static const confirmed = 'confirmed';
  static const completed = 'completed';
  static const cancelled = 'cancelled';

  static String label(String s) {
    switch (s) {
      case pending:
        return 'في الانتظار';
      case confirmed:
        return 'مؤكد';
      case completed:
        return 'تم';
      case cancelled:
        return 'ملغي';
    }
    return s;
  }

  static bool active(String s) => s == pending || s == confirmed;
}

class AppStatus {
  static const fresh = 'new';
  static const accepted = 'accepted';
  static const rejected = 'rejected';

  static String label(String s) {
    switch (s) {
      case fresh:
        return 'جديد';
      case accepted:
        return 'مقبول';
      case rejected:
        return 'مرفوض';
    }
    return s;
  }
}

enum Role { patient, doctor, nurse }

extension RoleX on Role {
  String get label => switch (this) {
        Role.patient => 'مريض',
        Role.doctor => 'طبيب',
        Role.nurse => 'ممرض / ممرضة',
      };

  String get blurb => switch (this) {
        Role.patient => 'احجز مع دكتور وشوف مواعيدك',
        Role.doctor => 'عيادتك، مواعيدك، ووظائف التمريض',
        Role.nurse => 'شوف وظائف التمريض وقدم عليها',
      };
}

// ---------------------------------------------------------------------------
// Formatting helpers (Arabic labels, Western digits — the user asked for that).
// ---------------------------------------------------------------------------

String fmtTime(int minutes) {
  final h24 = (minutes ~/ 60) % 24;
  final mm = minutes % 60;
  final suffix = h24 < 12 ? 'ص' : 'م';
  var h = h24 % 12;
  if (h == 0) h = 12;
  return '$h:${mm.toString().padLeft(2, '0')} $suffix';
}

String fmtRange(int start, int end) => '${fmtTime(start)} — ${fmtTime(end)}';

String fmtDateShort(DateTime d) => '${d.day} ${kMonths[d.month - 1]}';

String fmtDateLong(DateTime d) =>
    '${kWeekdays[d.weekday % 7]} ${d.day} ${kMonths[d.month - 1]}';

/// Weekday index where Sunday is 0 (matches the database).
int weekdayIndex(DateTime d) => d.weekday % 7;

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDateKey(String key) {
  final parts = key.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

String fmtMoney(int v) {
  final s = v.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return '${buf.toString()} ج.م';
}

String fmtMoneyShort(int v) {
  if (v >= 1000) {
    final k = v / 1000;
    final txt = k == k.roundToDouble() ? k.round().toString() : k.toStringAsFixed(1);
    return '$txt ألف';
  }
  return v.toString();
}

String fmtRelativeDay(DateTime d, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'النهاردة';
  if (diff == 1) return 'بكرة';
  if (diff == -1) return 'امبارح';
  return fmtDateLong(d);
}

// ---------------------------------------------------------------------------
// Entities
// ---------------------------------------------------------------------------

class Doctor {
  final int id;
  final String name;
  final String specialty;
  final String city;
  final String bio;
  final String phone;
  final int fee;
  final int experience;
  final double rating;
  final bool isMe;
  final Clinic? clinic;

  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.city,
    required this.bio,
    required this.phone,
    required this.fee,
    required this.experience,
    required this.rating,
    this.isMe = false,
    this.clinic,
  });

  String get initial {
    final cleaned = name.replaceAll('د.', '').trim();
    return cleaned.isEmpty ? '؟' : cleaned.substring(0, 1);
  }

  Doctor copyWith({Clinic? clinic, int? fee, String? bio, String? phone}) => Doctor(
        id: id,
        name: name,
        specialty: specialty,
        city: city,
        bio: bio ?? this.bio,
        phone: phone ?? this.phone,
        fee: fee ?? this.fee,
        experience: experience,
        rating: rating,
        isMe: isMe,
        clinic: clinic ?? this.clinic,
      );

  factory Doctor.fromMap(Map<String, Object?> m, {Clinic? clinic}) => Doctor(
        id: m['id'] as int,
        name: m['name'] as String,
        specialty: m['specialty'] as String,
        city: m['city'] as String,
        bio: (m['bio'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        fee: (m['fee'] as int?) ?? 0,
        experience: (m['experience'] as int?) ?? 0,
        rating: (m['rating'] as num?)?.toDouble() ?? 0,
        isMe: ((m['is_me'] as int?) ?? 0) == 1,
        clinic: clinic,
      );
}

class Clinic {
  final int id;
  final int doctorId;
  final String name;
  final String address;
  final String city;
  final String phone;
  final int slotMinutes;
  final bool isOpen;

  const Clinic({
    required this.id,
    required this.doctorId,
    required this.name,
    required this.address,
    required this.city,
    required this.phone,
    required this.slotMinutes,
    required this.isOpen,
  });

  Clinic copyWith({
    String? name,
    String? address,
    String? city,
    String? phone,
    int? slotMinutes,
    bool? isOpen,
  }) =>
      Clinic(
        id: id,
        doctorId: doctorId,
        name: name ?? this.name,
        address: address ?? this.address,
        city: city ?? this.city,
        phone: phone ?? this.phone,
        slotMinutes: slotMinutes ?? this.slotMinutes,
        isOpen: isOpen ?? this.isOpen,
      );

  factory Clinic.fromMap(Map<String, Object?> m) => Clinic(
        id: m['id'] as int,
        doctorId: m['doctor_id'] as int,
        name: m['name'] as String,
        address: (m['address'] as String?) ?? '',
        city: (m['city'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        slotMinutes: (m['slot_minutes'] as int?) ?? 20,
        isOpen: ((m['is_open'] as int?) ?? 1) == 1,
      );
}

class WorkingDay {
  final int clinicId;
  final int weekday;
  final int startMin;
  final int endMin;
  final bool isActive;

  const WorkingDay({
    required this.clinicId,
    required this.weekday,
    required this.startMin,
    required this.endMin,
    required this.isActive,
  });

  WorkingDay copyWith({int? startMin, int? endMin, bool? isActive}) => WorkingDay(
        clinicId: clinicId,
        weekday: weekday,
        startMin: startMin ?? this.startMin,
        endMin: endMin ?? this.endMin,
        isActive: isActive ?? this.isActive,
      );

  factory WorkingDay.fromMap(Map<String, Object?> m) => WorkingDay(
        clinicId: m['clinic_id'] as int,
        weekday: m['weekday'] as int,
        startMin: m['start_min'] as int,
        endMin: m['end_min'] as int,
        isActive: ((m['is_active'] as int?) ?? 1) == 1,
      );

  String get label => kWeekdays[weekday];
}

class Slot {
  final int startMin;
  final int endMin;
  final bool taken;

  const Slot({required this.startMin, required this.endMin, required this.taken});
}

class Appointment {
  final int id;
  final int doctorId;
  final int clinicId;
  final String patientName;
  final String patientPhone;
  final String date;
  final int startMin;
  final int endMin;
  final String status;
  final String notes;
  final String createdAt;

  // Joined, display-only fields.
  final String doctorName;
  final String specialty;
  final String clinicName;
  final int fee;

  const Appointment({
    required this.id,
    required this.doctorId,
    required this.clinicId,
    required this.patientName,
    required this.patientPhone,
    required this.date,
    required this.startMin,
    required this.endMin,
    required this.status,
    required this.notes,
    required this.createdAt,
    this.doctorName = '',
    this.specialty = '',
    this.clinicName = '',
    this.fee = 0,
  });

  DateTime get day => parseDateKey(date);

  factory Appointment.fromMap(Map<String, Object?> m) => Appointment(
        id: m['id'] as int,
        doctorId: m['doctor_id'] as int,
        clinicId: m['clinic_id'] as int,
        patientName: m['patient_name'] as String,
        patientPhone: (m['patient_phone'] as String?) ?? '',
        date: m['date'] as String,
        startMin: m['start_min'] as int,
        endMin: m['end_min'] as int,
        status: m['status'] as String,
        notes: (m['notes'] as String?) ?? '',
        createdAt: (m['created_at'] as String?) ?? '',
        doctorName: (m['doctor_name'] as String?) ?? '',
        specialty: (m['specialty'] as String?) ?? '',
        clinicName: (m['clinic_name'] as String?) ?? '',
        fee: (m['fee'] as int?) ?? 0,
      );
}

class Job {
  final int id;
  final int doctorId;
  final int? clinicId;
  final String title;
  final String roleType;
  final String city;
  final String shift;
  final int salaryMin;
  final int salaryMax;
  final String description;
  final String requirements;
  final String status; // open / closed
  final String createdAt;
  final String doctorName;
  final String clinicName;
  final int applicantCount;
  final int newApplicants;

  const Job({
    required this.id,
    required this.doctorId,
    required this.clinicId,
    required this.title,
    required this.roleType,
    required this.city,
    required this.shift,
    required this.salaryMin,
    required this.salaryMax,
    required this.description,
    required this.requirements,
    required this.status,
    required this.createdAt,
    this.doctorName = '',
    this.clinicName = '',
    this.applicantCount = 0,
    this.newApplicants = 0,
  });

  bool get isOpen => status == 'open';

  String get salaryLabel =>
      salaryMin == salaryMax ? fmtMoney(salaryMin) : '${fmtMoney(salaryMin)} — ${fmtMoney(salaryMax)}';

  factory Job.fromMap(Map<String, Object?> m) => Job(
        id: m['id'] as int,
        doctorId: m['doctor_id'] as int,
        clinicId: m['clinic_id'] as int?,
        title: m['title'] as String,
        roleType: (m['role_type'] as String?) ?? 'تمريض',
        city: (m['city'] as String?) ?? '',
        shift: (m['shift'] as String?) ?? 'كامل',
        salaryMin: (m['salary_min'] as int?) ?? 0,
        salaryMax: (m['salary_max'] as int?) ?? 0,
        description: (m['description'] as String?) ?? '',
        requirements: (m['requirements'] as String?) ?? '',
        status: (m['status'] as String?) ?? 'open',
        createdAt: (m['created_at'] as String?) ?? '',
        doctorName: (m['doctor_name'] as String?) ?? '',
        clinicName: (m['clinic_name'] as String?) ?? '',
        applicantCount: (m['applicant_count'] as int?) ?? 0,
        newApplicants: (m['new_applicants'] as int?) ?? 0,
      );
}

class Application {
  final int id;
  final int jobId;
  final int nurseId;
  final String nurseName;
  final String note;
  final String status;
  final String createdAt;

  // Joined job fields for the nurse's "طلباتي" list.
  final String jobTitle;
  final String doctorName;
  final String city;
  final String shift;
  final int salaryMin;
  final int salaryMax;
  final String nurseCity;
  final int nurseExperience;
  final String nurseSpecialty;
  final String nursePhone;

  const Application({
    required this.id,
    required this.jobId,
    required this.nurseId,
    required this.nurseName,
    required this.note,
    required this.status,
    required this.createdAt,
    this.jobTitle = '',
    this.doctorName = '',
    this.city = '',
    this.shift = '',
    this.salaryMin = 0,
    this.salaryMax = 0,
    this.nurseCity = '',
    this.nurseExperience = 0,
    this.nurseSpecialty = '',
    this.nursePhone = '',
  });

  factory Application.fromMap(Map<String, Object?> m) => Application(
        id: m['id'] as int,
        jobId: m['job_id'] as int,
        nurseId: m['nurse_id'] as int,
        nurseName: (m['nurse_name'] as String?) ?? '',
        note: (m['note'] as String?) ?? '',
        status: (m['status'] as String?) ?? AppStatus.fresh,
        createdAt: (m['created_at'] as String?) ?? '',
        jobTitle: (m['job_title'] as String?) ?? '',
        doctorName: (m['doctor_name'] as String?) ?? '',
        city: (m['city'] as String?) ?? '',
        shift: (m['shift'] as String?) ?? '',
        salaryMin: (m['salary_min'] as int?) ?? 0,
        salaryMax: (m['salary_max'] as int?) ?? 0,
        nurseCity: (m['nurse_city'] as String?) ?? '',
        nurseExperience: (m['nurse_experience'] as int?) ?? 0,
        nurseSpecialty: (m['nurse_specialty'] as String?) ?? '',
        nursePhone: (m['nurse_phone'] as String?) ?? '',
      );
}

class Nurse {
  final int id;
  final String name;
  final String city;
  final String specialty;
  final int experience;
  final String licenseNo;
  final String phone;
  final String bio;
  final bool isMe;

  const Nurse({
    required this.id,
    required this.name,
    required this.city,
    required this.specialty,
    required this.experience,
    required this.licenseNo,
    required this.phone,
    required this.bio,
    this.isMe = false,
  });

  String get initial => name.trim().isEmpty ? '؟' : name.trim().substring(0, 1);

  Nurse copyWith({
    String? name,
    String? city,
    String? specialty,
    int? experience,
    String? licenseNo,
    String? phone,
    String? bio,
  }) =>
      Nurse(
        id: id,
        name: name ?? this.name,
        city: city ?? this.city,
        specialty: specialty ?? this.specialty,
        experience: experience ?? this.experience,
        licenseNo: licenseNo ?? this.licenseNo,
        phone: phone ?? this.phone,
        bio: bio ?? this.bio,
        isMe: isMe,
      );

  factory Nurse.fromMap(Map<String, Object?> m) => Nurse(
        id: m['id'] as int,
        name: m['name'] as String,
        city: (m['city'] as String?) ?? '',
        specialty: (m['specialty'] as String?) ?? '',
        experience: (m['experience'] as int?) ?? 0,
        licenseNo: (m['license_no'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        bio: (m['bio'] as String?) ?? '',
        isMe: ((m['is_me'] as int?) ?? 0) == 1,
      );
}

class DoctorStats {
  final int today;
  final int pending;
  final int week;
  final int monthRevenue;
  final int patients;

  const DoctorStats({
    required this.today,
    required this.pending,
    required this.week,
    required this.monthRevenue,
    required this.patients,
  });

  static const empty = DoctorStats(today: 0, pending: 0, week: 0, monthRevenue: 0, patients: 0);
}
