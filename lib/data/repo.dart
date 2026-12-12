// All database access for شفا goes through this class.

import 'package:sqflite/sqflite.dart';

import 'db.dart';
import 'models.dart';

class BookingException implements Exception {
  final String message;
  BookingException(this.message);
  @override
  String toString() => message;
}

class Repo {
  final Database db;
  Repo(this.db);

  // -------------------------------------------------------------------------
  // Doctors & clinics
  // -------------------------------------------------------------------------

  static const _doctorSelect = '''
    SELECT d.id, d.name, d.specialty, d.city, d.bio, d.phone, d.fee,
           d.experience, d.rating, d.is_me,
           c.id AS c_id, c.name AS c_name, c.address AS c_address,
           c.city AS c_city, c.phone AS c_phone, c.slot_minutes AS c_slot,
           c.is_open AS c_open
    FROM doctors d
    LEFT JOIN clinics c ON c.doctor_id = d.id
  ''';

  Doctor _doctorFromRow(Map<String, Object?> r) {
    Clinic? clinic;
    if (r['c_id'] != null) {
      clinic = Clinic(
        id: r['c_id'] as int,
        doctorId: r['id'] as int,
        name: (r['c_name'] as String?) ?? '',
        address: (r['c_address'] as String?) ?? '',
        city: (r['c_city'] as String?) ?? '',
        phone: (r['c_phone'] as String?) ?? '',
        slotMinutes: (r['c_slot'] as int?) ?? 20,
        isOpen: ((r['c_open'] as int?) ?? 1) == 1,
      );
    }
    return Doctor.fromMap(r, clinic: clinic);
  }

  Future<List<Doctor>> doctors({String? q, String? city, String? specialty, int limit = 60}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (q != null && q.trim().isNotEmpty) {
      where.add('(d.name LIKE ? OR d.specialty LIKE ? OR c.name LIKE ?)');
      final like = '%${q.trim()}%';
      args.addAll([like, like, like]);
    }
    if (city != null && city.isNotEmpty) {
      where.add('d.city = ?');
      args.add(city);
    }
    if (specialty != null && specialty.isNotEmpty) {
      where.add('d.specialty = ?');
      args.add(specialty);
    }
    final sql = '$_doctorSelect ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        'ORDER BY d.rating DESC, d.name ASC LIMIT $limit';
    final rows = await db.rawQuery(sql, args);
    return rows.map(_doctorFromRow).toList();
  }

  Future<Doctor?> doctor(int id) async {
    final rows = await db.rawQuery('$_doctorSelect WHERE d.id = ?', [id]);
    if (rows.isEmpty) return null;
    return _doctorFromRow(rows.first);
  }

  Future<Doctor?> myDoctor() async {
    final rows = await db.rawQuery('$_doctorSelect WHERE d.is_me = 1 LIMIT 1');
    if (rows.isEmpty) return null;
    return _doctorFromRow(rows.first);
  }

  Future<void> updateDoctor(Doctor d) async {
    await db.update(
      'doctors',
      {'bio': d.bio, 'phone': d.phone, 'fee': d.fee},
      where: 'id = ?',
      whereArgs: [d.id],
    );
  }

  Future<void> updateClinic(Clinic c) async {
    await db.update(
      'clinics',
      {
        'name': c.name,
        'address': c.address,
        'city': c.city,
        'phone': c.phone,
        'slot_minutes': c.slotMinutes,
        'is_open': c.isOpen ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [c.id],
    );
  }

  Future<List<WorkingDay>> workingHours(int clinicId) async {
    final rows = await db.query('working_hours',
        where: 'clinic_id = ?', whereArgs: [clinicId], orderBy: 'weekday ASC');
    final byDay = {for (final r in rows) WorkingDay.fromMap(r).weekday: WorkingDay.fromMap(r)};
    return [for (var d = 0; d < 7; d++) byDay[d]!];
  }

  Future<void> saveWorkingDay(WorkingDay w) async {
    await db.insert(
      'working_hours',
      {
        'clinic_id': w.clinicId,
        'weekday': w.weekday,
        'start_min': w.startMin,
        'end_min': w.endMin,
        'is_active': w.isActive ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // -------------------------------------------------------------------------
  // Slots & booking
  // -------------------------------------------------------------------------

  Future<List<Slot>> slotsFor({
    required Clinic clinic,
    required WorkingDay? day,
    required DateTime date,
    DateTime? now,
  }) async {
    if (day == null || !day.isActive || !clinic.isOpen) return const [];
    if (day.endMin <= day.startMin) return const [];
    final rows = await db.query(
      'appointments',
      columns: ['start_min'],
      where: "clinic_id = ? AND date = ? AND status != 'cancelled'",
      whereArgs: [clinic.id, dateKey(date)],
    );
    final taken = rows.map((r) => r['start_min'] as int).toSet();
    final current = now ?? DateTime.now();
    final sameDay = current.year == date.year && current.month == date.month && current.day == date.day;
    final nowMin = current.hour * 60 + current.minute;
    final out = <Slot>[];
    for (var m = day.startMin; m + clinic.slotMinutes <= day.endMin; m += clinic.slotMinutes) {
      var isTaken = taken.contains(m);
      if (sameDay && m <= nowMin) isTaken = true;
      out.add(Slot(startMin: m, endMin: m + clinic.slotMinutes, taken: isTaken));
    }
    return out;
  }

  /// First date (within [days]) that has at least one free slot.
  Future<DateTime?> firstFreeDay({
    required Clinic clinic,
    required List<WorkingDay> hours,
    int days = 14,
    DateTime? now,
  }) async {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    for (var i = 0; i < days; i++) {
      final d = today.add(Duration(days: i));
      final day = hours[weekdayIndex(d)];
      final slots = await slotsFor(clinic: clinic, day: day, date: d, now: current);
      if (slots.any((s) => !s.taken)) return d;
    }
    return null;
  }

  Future<int> book({
    required Doctor doctor,
    required Clinic clinic,
    required DateTime date,
    required int startMin,
    required int endMin,
    required String name,
    required String phone,
    String notes = '',
  }) async {
    if (name.trim().isEmpty) throw BookingException('اكتب اسم المريض');
    if (phone.trim().length < 8) throw BookingException('رقم الموبايل مش مظبوط');
    try {
      return await db.insert('appointments', {
        'doctor_id': doctor.id,
        'clinic_id': clinic.id,
        'patient_name': name.trim(),
        'patient_phone': phone.trim(),
        'date': dateKey(date),
        'start_min': startMin,
        'end_min': endMin,
        'status': ApptStatus.pending,
        'notes': notes.trim(),
        'created_at': DateTime.now().toIso8601String(),
      });
    } on DatabaseException catch (e) {
      if (e.toString().contains('UNIQUE') || e.isUniqueConstraintError()) {
        throw BookingException('الموعد ده اتحجز في نفس اللحظة، اختار موعد تاني');
      }
      rethrow;
    }
  }

  Future<List<Appointment>> appointmentsOfDoctor(int doctorId, {String? date, int limit = 200}) async {
    final where = <String>['a.doctor_id = ?'];
    final args = <Object?>[doctorId];
    if (date != null) {
      where.add('a.date = ?');
      args.add(date);
    }
    final rows = await db.rawQuery('''
      SELECT a.*, d.name AS doctor_name, d.specialty AS specialty, d.fee AS fee,
             c.name AS clinic_name
      FROM appointments a
      JOIN doctors d ON d.id = a.doctor_id
      JOIN clinics c ON c.id = a.clinic_id
      WHERE ${where.join(' AND ')}
      ORDER BY a.date ASC, a.start_min ASC
      LIMIT $limit
    ''', args);
    return rows.map(Appointment.fromMap).toList();
  }

  Future<List<Appointment>> appointmentsOfPatient(String phone, {int limit = 100}) async {
    final rows = await db.rawQuery('''
      SELECT a.*, d.name AS doctor_name, d.specialty AS specialty, d.fee AS fee,
             c.name AS clinic_name
      FROM appointments a
      JOIN doctors d ON d.id = a.doctor_id
      JOIN clinics c ON c.id = a.clinic_id
      WHERE a.patient_phone = ?
      ORDER BY a.date ASC, a.start_min ASC
      LIMIT $limit
    ''', [phone]);
    return rows.map(Appointment.fromMap).toList();
  }

  Future<void> setAppointmentStatus(int id, String status) async {
    await db.update('appointments', {'status': status}, where: 'id = ?', whereArgs: [id]);
  }

  Future<DoctorStats> doctorStats(int doctorId, {DateTime? now}) async {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final monthStart = DateTime(current.year, current.month, 1);
    final monthEnd = DateTime(current.year, current.month + 1, 1);

    Future<int> count(String where, List<Object?> args) async {
      final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM appointments WHERE $where', args);
      return (rows.first['c'] as int?) ?? 0;
    }

    final todayCount = await count(
        "doctor_id = ? AND date = ? AND status IN ('pending','confirmed')",
        [doctorId, dateKey(today)]);
    final pending = await count(
        "doctor_id = ? AND date >= ? AND status = 'pending'", [doctorId, dateKey(today)]);
    final week = await count(
        "doctor_id = ? AND date >= ? AND date <= ? AND status IN ('pending','confirmed')",
        [doctorId, dateKey(today), dateKey(today.add(const Duration(days: 6)))]);
    final completed = await count(
        "doctor_id = ? AND date >= ? AND date < ? AND status = 'completed'",
        [doctorId, dateKey(monthStart), dateKey(monthEnd)]);
    final patientsRows = await db.rawQuery(
        'SELECT COUNT(DISTINCT patient_phone) AS c FROM appointments WHERE doctor_id = ?',
        [doctorId]);
    final patients = (patientsRows.first['c'] as int?) ?? 0;

    final feeRows =
        await db.rawQuery('SELECT fee FROM doctors WHERE id = ?', [doctorId]);
    final fee = feeRows.isEmpty ? 0 : ((feeRows.first['fee'] as int?) ?? 0);

    return DoctorStats(
      today: todayCount,
      pending: pending,
      week: week,
      monthRevenue: completed * fee,
      patients: patients,
    );
  }

  // -------------------------------------------------------------------------
  // Nurses
  // -------------------------------------------------------------------------

  Future<Nurse?> myNurse() async {
    final rows = await db.query('nurses', where: 'is_me = 1', limit: 1);
    if (rows.isEmpty) return null;
    return Nurse.fromMap(rows.first);
  }

  Future<void> updateNurse(Nurse n) async {
    await db.update(
      'nurses',
      {
        'name': n.name,
        'city': n.city,
        'specialty': n.specialty,
        'experience': n.experience,
        'license_no': n.licenseNo,
        'phone': n.phone,
        'bio': n.bio,
      },
      where: 'id = ?',
      whereArgs: [n.id],
    );
  }

  // -------------------------------------------------------------------------
  // Jobs & applications
  // -------------------------------------------------------------------------

  static const _jobSelect = '''
    SELECT j.*, d.name AS doctor_name, c.name AS clinic_name,
           (SELECT COUNT(*) FROM applications a WHERE a.job_id = j.id) AS applicant_count,
           (SELECT COUNT(*) FROM applications a WHERE a.job_id = j.id AND a.status = 'new') AS new_applicants
    FROM jobs j
    LEFT JOIN doctors d ON d.id = j.doctor_id
    LEFT JOIN clinics c ON c.id = j.clinic_id
  ''';

  Future<List<Job>> jobs({
    String? q,
    String? city,
    String? roleType,
    String? shift,
    bool onlyOpen = true,
    int limit = 100,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (onlyOpen) where.add("j.status = 'open'");
    if (q != null && q.trim().isNotEmpty) {
      where.add('(j.title LIKE ? OR j.description LIKE ? OR d.name LIKE ?)');
      final like = '%${q.trim()}%';
      args.addAll([like, like, like]);
    }
    if (city != null && city.isNotEmpty) {
      where.add('j.city = ?');
      args.add(city);
    }
    if (roleType != null && roleType.isNotEmpty) {
      where.add('j.role_type = ?');
      args.add(roleType);
    }
    if (shift != null && shift.isNotEmpty) {
      where.add('j.shift = ?');
      args.add(shift);
    }
    final sql = '$_jobSelect ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        'ORDER BY j.created_at DESC LIMIT $limit';
    final rows = await db.rawQuery(sql, args);
    return rows.map(Job.fromMap).toList();
  }

  Future<List<Job>> jobsOfDoctor(int doctorId) async {
    final rows = await db.rawQuery(
        '$_jobSelect WHERE j.doctor_id = ? ORDER BY j.status ASC, j.created_at DESC',
        [doctorId]);
    return rows.map(Job.fromMap).toList();
  }

  Future<Job?> job(int id) async {
    final rows = await db.rawQuery('$_jobSelect WHERE j.id = ?', [id]);
    if (rows.isEmpty) return null;
    return Job.fromMap(rows.first);
  }

  Future<int> createJob({
    required Doctor doctor,
    required String title,
    required String roleType,
    required String city,
    required String shift,
    required int salaryMin,
    required int salaryMax,
    required String description,
    required String requirements,
  }) async {
    if (title.trim().isEmpty) throw BookingException('اكتب مسمى الوظيفة');
    return db.insert('jobs', {
      'doctor_id': doctor.id,
      'clinic_id': doctor.clinic?.id,
      'title': title.trim(),
      'role_type': roleType,
      'city': city,
      'shift': shift,
      'salary_min': salaryMin,
      'salary_max': salaryMax < salaryMin ? salaryMin : salaryMax,
      'description': description.trim(),
      'requirements': requirements.trim(),
      'status': 'open',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateJob({
    required int id,
    required String title,
    required String roleType,
    required String city,
    required String shift,
    required int salaryMin,
    required int salaryMax,
    required String description,
    required String requirements,
  }) async {
    await db.update(
      'jobs',
      {
        'title': title.trim(),
        'role_type': roleType,
        'city': city,
        'shift': shift,
        'salary_min': salaryMin,
        'salary_max': salaryMax < salaryMin ? salaryMin : salaryMax,
        'description': description.trim(),
        'requirements': requirements.trim(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setJobStatus(int id, String status) async {
    await db.update('jobs', {'status': status}, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Application>> applicationsForJob(int jobId) async {
    final rows = await db.rawQuery('''
      SELECT a.*, j.title AS job_title, d.name AS doctor_name, j.city AS city,
             j.shift AS shift, j.salary_min AS salary_min, j.salary_max AS salary_max,
             n.city AS nurse_city, n.experience AS nurse_experience,
             n.specialty AS nurse_specialty, n.phone AS nurse_phone
      FROM applications a
      JOIN jobs j ON j.id = a.job_id
      JOIN doctors d ON d.id = j.doctor_id
      JOIN nurses n ON n.id = a.nurse_id
      WHERE a.job_id = ?
      ORDER BY CASE a.status WHEN 'new' THEN 0 WHEN 'accepted' THEN 1 ELSE 2 END,
               a.created_at DESC
    ''', [jobId]);
    return rows.map(Application.fromMap).toList();
  }

  Future<List<Application>> applicationsOfNurse(int nurseId) async {
    final rows = await db.rawQuery('''
      SELECT a.*, j.title AS job_title, d.name AS doctor_name, j.city AS city,
             j.shift AS shift, j.salary_min AS salary_min, j.salary_max AS salary_max
      FROM applications a
      JOIN jobs j ON j.id = a.job_id
      JOIN doctors d ON d.id = j.doctor_id
      WHERE a.nurse_id = ?
      ORDER BY a.created_at DESC
    ''', [nurseId]);
    return rows.map(Application.fromMap).toList();
  }

  Future<void> apply({required Job job, required Nurse nurse, String note = ''}) async {
    try {
      await db.insert('applications', {
        'job_id': job.id,
        'nurse_id': nurse.id,
        'nurse_name': nurse.name,
        'note': note.trim(),
        'status': AppStatus.fresh,
        'created_at': DateTime.now().toIso8601String(),
      });
    } on DatabaseException catch (e) {
      if (e.toString().contains('UNIQUE') || e.isUniqueConstraintError()) {
        throw BookingException('انت قدمت على الوظيفة دي قبل كده');
      }
      rethrow;
    }
  }

  Future<void> setApplicationStatus(int id, String status) async {
    await db.update('applications', {'status': status}, where: 'id = ?', whereArgs: [id]);
  }

  // -------------------------------------------------------------------------
  // Settings
  // -------------------------------------------------------------------------

  Future<String?> setting(String key) async {
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Test helper: wipe and re-seed this database.
  Future<void> resetDemoForTest() => resetDemo(db);
}
