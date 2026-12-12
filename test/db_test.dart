import 'package:flutter_test/flutter_test.dart';
import 'package:shifa/data/models.dart';
import 'package:shifa/data/repo.dart';

import 'helpers.dart';

void main() {
  initSqlite();
  late Repo repo;

  setUp(() async {
    repo = await freshRepo();
  });

  group('seed', () {
    test('doctors and clinics are joined', () async {
      final doctors = await repo.doctors();
      expect(doctors.length, 8);
      expect(doctors.every((d) => d.clinic != null), isTrue);
      final me = await repo.myDoctor();
      expect(me, isNotNull);
      expect(me!.name, 'د. سارة عبد الرحمن');
      expect(me.clinic!.slotMinutes, 20);
    });

    test('working hours cover the whole week with Friday closed', () async {
      final hours = await repo.workingHours(1);
      expect(hours.length, 7);
      expect(hours[5].isActive, isFalse); // Friday
      expect(hours[0].startMin, 1020);
      expect(hours[6].startMin, 600);
    });

    test('jobs are seeded with applicant counts', () async {
      final jobs = await repo.jobs();
      expect(jobs.length, 10);
      final first = jobs.firstWhere((j) => j.id == 1);
      expect(first.applicantCount, 3);
      expect(first.newApplicants, 2);
    });

    test('nurse profile and applications are seeded', () async {
      final nurse = await repo.myNurse();
      expect(nurse, isNotNull);
      final apps = await repo.applicationsOfNurse(nurse!.id);
      expect(apps.length, 2);
      expect(apps.map((a) => a.status), containsAll(['new', 'rejected']));
    });
  });

  group('search', () {
    test('filters by city and specialty', () async {
      final cairo = await repo.doctors(city: 'القاهرة');
      expect(cairo, isNotEmpty);
      expect(cairo.every((d) => d.city == 'القاهرة'), isTrue);

      final derma = await repo.doctors(specialty: 'جلدية');
      expect(derma.length, 1);
      expect(derma.first.name, 'د. منى الشربيني');

      final byName = await repo.doctors(q: 'أحمد');
      expect(byName.length, 1);
    });
  });

  group('slots and booking', () {
    // Sunday 2026-12-20 is an active working day for clinic 1 (17:00–21:00).
    final sunday = DateTime(2026, 12, 20);
    final now = DateTime(2026, 12, 1, 9);

    test('slots follow the working hours grid', () async {
      final doctor = await repo.doctor(1);
      final hours = await repo.workingHours(1);
      final slots = await repo.slotsFor(
        clinic: doctor!.clinic!,
        day: hours[weekdayIndex(sunday)],
        date: sunday,
        now: now,
      );
      expect(slots.length, 12); // 4 hours / 20 minutes
      expect(slots.first.startMin, 1020);
      expect(slots.last.endMin, 1260);
      expect(slots.any((s) => s.taken), isFalse);
    });

    test('closed day returns no slots', () async {
      final doctor = await repo.doctor(1);
      final hours = await repo.workingHours(1);
      final friday = DateTime(2026, 12, 18);
      final slots = await repo.slotsFor(
        clinic: doctor!.clinic!,
        day: hours[weekdayIndex(friday)],
        date: friday,
        now: now,
      );
      expect(slots, isEmpty);
    });

    test('past slots on today are unavailable', () async {
      final doctor = await repo.doctor(1);
      final hours = await repo.workingHours(1);
      final today = DateTime(2026, 12, 20, 18, 10); // inside opening hours
      final slots = await repo.slotsFor(
        clinic: doctor!.clinic!,
        day: hours[weekdayIndex(today)],
        date: today,
        now: today,
      );
      expect(slots.firstWhere((s) => s.startMin == 1020).taken, isTrue);
      expect(slots.firstWhere((s) => s.startMin == 1200).taken, isFalse);
    });

    test('booking marks the slot taken and blocks a double booking', () async {
      final doctor = await repo.doctor(1);
      final clinic = doctor!.clinic!;
      final id = await repo.book(
        doctor: doctor,
        clinic: clinic,
        date: sunday,
        startMin: 1020,
        endMin: 1040,
        name: 'مريض تجريبي',
        phone: '01099998888',
        notes: 'كشف أول',
      );
      expect(id, greaterThan(0));

      final hours = await repo.workingHours(clinic.id);
      final slots = await repo.slotsFor(
        clinic: clinic,
        day: hours[weekdayIndex(sunday)],
        date: sunday,
        now: now,
      );
      expect(slots.firstWhere((s) => s.startMin == 1020).taken, isTrue);

      expect(
        () => repo.book(
          doctor: doctor,
          clinic: clinic,
          date: sunday,
          startMin: 1020,
          endMin: 1040,
          name: 'مريض تاني',
          phone: '01099997777',
        ),
        throwsA(isA<BookingException>()),
      );
    });

    test('cancelling frees the slot again', () async {
      final doctor = await repo.doctor(1);
      final clinic = doctor!.clinic!;
      final id = await repo.book(
        doctor: doctor,
        clinic: clinic,
        date: sunday,
        startMin: 1060,
        endMin: 1080,
        name: 'مريض تجريبي',
        phone: '01099998888',
      );
      await repo.setAppointmentStatus(id, ApptStatus.cancelled);
      final hours = await repo.workingHours(clinic.id);
      final slots = await repo.slotsFor(
        clinic: clinic,
        day: hours[weekdayIndex(sunday)],
        date: sunday,
        now: now,
      );
      expect(slots.firstWhere((s) => s.startMin == 1060).taken, isFalse);
    });

    test('booking validates the patient name and phone', () async {
      final doctor = await repo.doctor(1);
      expect(
        () => repo.book(
          doctor: doctor!,
          clinic: doctor.clinic!,
          date: sunday,
          startMin: 1100,
          endMin: 1120,
          name: '  ',
          phone: '01099998888',
        ),
        throwsA(isA<BookingException>()),
      );
    });

    test('first free day skips closed days', () async {
      final doctor = await repo.doctor(1);
      final hours = await repo.workingHours(1);
      final friday = DateTime(2026, 12, 18, 8);
      final day = await repo.firstFreeDay(
        clinic: doctor!.clinic!,
        hours: hours,
        now: friday,
      );
      expect(day, isNotNull);
      expect(weekdayIndex(day!), isNot(5));
    });

    test('patient appointments are listed with doctor details', () async {
      final appts = await repo.appointmentsOfPatient('01000000001');
      expect(appts.length, 2);
      expect(appts.every((a) => a.doctorName.startsWith('د.')), isTrue);
      expect(appts.every((a) => a.fee > 0), isTrue);
    });
  });

  group('doctor stats', () {
    test('counts today, pending and patients', () async {
      final stats = await repo.doctorStats(1);
      expect(stats.today, greaterThanOrEqualTo(3));
      expect(stats.pending, greaterThanOrEqualTo(2));
      expect(stats.week, greaterThanOrEqualTo(stats.today));
      expect(stats.patients, greaterThanOrEqualTo(5));
      expect(stats.monthRevenue % 200, 0);
    });

    test('completing a visit adds to the month revenue', () async {
      final before = await repo.doctorStats(1);
      final today = await repo.appointmentsOfDoctor(1, date: dateKey(DateTime.now()));
      final pending = today.firstWhere((a) => a.status == ApptStatus.confirmed);
      await repo.setAppointmentStatus(pending.id, ApptStatus.completed);
      final after = await repo.doctorStats(1);
      expect(after.monthRevenue, before.monthRevenue + 200);
    });
  });

  group('jobs', () {
    test('filters by city, type and search text', () async {
      final cairo = await repo.jobs(city: 'القاهرة');
      expect(cairo, isNotEmpty);
      expect(cairo.every((j) => j.city == 'القاهرة'), isTrue);

      final tech = await repo.jobs(roleType: 'فني');
      expect(tech.length, 1);
      expect(tech.first.title, 'فني أشعة');

      final search = await repo.jobs(q: 'حضّانة');
      expect(search, isNotEmpty);
    });

    test('creating a job publishes it to the feed', () async {
      final doctor = await repo.myDoctor();
      final before = await repo.jobs();
      final id = await repo.createJob(
        doctor: doctor!,
        title: 'ممرض/ة عناية',
        roleType: 'تمريض',
        city: 'القاهرة',
        shift: 'مسائي',
        salaryMin: 9000,
        salaryMax: 7000, // lower than min on purpose
        description: 'وصف',
        requirements: 'شرط',
      );
      final after = await repo.jobs();
      expect(after.length, before.length + 1);
      final created = after.firstWhere((j) => j.id == id);
      expect(created.salaryMax, 9000, reason: 'max is clamped to min');
      expect(created.status, 'open');
    });

    test('a nurse cannot apply twice to the same job', () async {
      final nurse = await repo.myNurse();
      final job = await repo.job(1);
      expect(
        () => repo.apply(job: job!, nurse: nurse!),
        throwsA(isA<BookingException>()),
      );
    });

    test('applying shows up for the doctor and can be accepted', () async {
      final nurse = await repo.myNurse();
      final job = await repo.job(5);
      await repo.apply(job: job!, nurse: nurse!, note: 'خبرة أشعة');
      final apps = await repo.applicationsForJob(job.id);
      final mine = apps.firstWhere((a) => a.nurseId == nurse.id);
      expect(mine.status, AppStatus.fresh);
      expect(mine.nurseSpecialty, isNotEmpty);

      await repo.setApplicationStatus(mine.id, AppStatus.accepted);
      final updated = await repo.applicationsForJob(job.id);
      expect(updated.firstWhere((a) => a.id == mine.id).status, AppStatus.accepted);
    });

    test('closing a job hides it from the open feed', () async {
      await repo.setJobStatus(1, 'closed');
      final open = await repo.jobs();
      expect(open.any((j) => j.id == 1), isFalse);
      final all = await repo.jobs(onlyOpen: false);
      expect(all.any((j) => j.id == 1), isTrue);
    });
  });

  group('profile updates', () {
    test('clinic and doctor edits persist', () async {
      final doctor = await repo.myDoctor();
      await repo.updateClinic(doctor!.clinic!.copyWith(
        name: 'عيادة جديدة',
        slotMinutes: 30,
        isOpen: false,
      ));
      await repo.updateDoctor(doctor.copyWith(fee: 275));
      final updated = await repo.doctor(doctor.id);
      expect(updated!.clinic!.name, 'عيادة جديدة');
      expect(updated.clinic!.slotMinutes, 30);
      expect(updated.clinic!.isOpen, isFalse);
      expect(updated.fee, 275);
    });

    test('working day edits persist', () async {
      final hours = await repo.workingHours(1);
      final friday = hours[5];
      await repo.saveWorkingDay(friday.copyWith(isActive: true, startMin: 600, endMin: 720));
      final updated = await repo.workingHours(1);
      expect(updated[5].isActive, isTrue);
      expect(updated[5].startMin, 600);
    });

    test('nurse profile edits persist', () async {
      final nurse = await repo.myNurse();
      await repo.updateNurse(nurse!.copyWith(name: 'منة الله سامي حسن', experience: 5));
      final updated = await repo.myNurse();
      expect(updated!.name, 'منة الله سامي حسن');
      expect(updated.experience, 5);
    });
  });

  group('reset', () {
    test('reset restores the demo data', () async {
      await repo.setJobStatus(1, 'closed');
      await repo.resetDemoForTest();
      final job = await repo.job(1);
      expect(job!.status, 'open');
    });
  });
}
