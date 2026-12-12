import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import 'common.dart';
import 'theme.dart';
import 'widgets.dart';

class DoctorShell extends StatefulWidget {
  const DoctorShell({super.key});

  @override
  State<DoctorShell> createState() => _DoctorShellState();
}

class _DoctorShellState extends State<DoctorShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      DoctorDashboardScreen(onGo: (i) => setState(() => _index = i)),
      const DoctorAppointmentsScreen(),
      const DoctorJobsScreen(),
      const ClinicSettingsScreen(),
    ];
    return Scaffold(
      body: SafeArea(bottom: false, child: IndexedStack(index: _index, children: tabs)),
      bottomNavigationBar: AppNavBar(
        index: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          (Icons.dashboard_outlined, 'الرئيسية'),
          (Icons.event_note_outlined, 'المواعيد'),
          (Icons.work_outline, 'الوظائف'),
          (Icons.local_hospital_outlined, 'عيادتي'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dashboard
// ---------------------------------------------------------------------------

class DoctorDashboardScreen extends StatelessWidget {
  final ValueChanged<int> onGo;
  const DoctorDashboardScreen({super.key, required this.onGo});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final doctor = state.doctor;
    if (doctor == null) {
      return const EmptyState(icon: Icons.error_outline, title: 'مفيش حساب دكتور');
    }
    final repo = state.repo;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('عيادة ${doctor.clinic?.name.replaceAll('عيادة ', '') ?? ''}',
                      style: Txt.display.copyWith(fontSize: 24)),
                  const SizedBox(height: 2),
                  Text(doctor.name, style: Txt.small),
                ],
              ),
            ),
            AvatarInitial(doctor.initial, seed: doctor.id, size: 46),
          ],
        ),
        const SizedBox(height: 16),
        DbFuture<DoctorStats>(
          load: () => repo.doctorStats(doctor.id),
          builder: (context, stats) => GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.85,
            children: [
              StatTile(
                value: '${stats.today}',
                label: 'مواعيد النهاردة',
                icon: Icons.event_available_outlined,
              ),
              StatTile(
                value: '${stats.pending}',
                label: 'مستنية تأكيد',
                icon: Icons.hourglass_empty,
                tint: C.amber,
              ),
              StatTile(
                value: '${stats.week}',
                label: 'مواعيد الأسبوع',
                icon: Icons.date_range_outlined,
                tint: C.blue,
              ),
              StatTile(
                value: fmtMoney(stats.monthRevenue),
                label: 'إيراد الشهر',
                icon: Icons.payments_outlined,
                tint: C.primary,
                bg: C.primarySoft,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        CardBox(
          color: C.ink,
          border: Border.all(color: C.ink),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(14)),
                child: Icon(
                  doctor.clinic?.isOpen == true ? Icons.lock_open : Icons.lock_outline,
                  color: C.ink,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('العيادة ${doctor.clinic?.isOpen == true ? 'مفتوحة للحجز' : 'مقفولة'}',
                        style: Txt.h3.copyWith(color: Colors.white)),
                    Text('المرضى بيحجزوا على المواعيد المتاحة',
                        style: Txt.small.copyWith(color: Colors.white70)),
                  ],
                ),
              ),
              Switch(
                value: doctor.clinic?.isOpen ?? false,
                activeThumbColor: C.accent,
                activeTrackColor: C.primary,
                onChanged: (v) async {
                  final clinic = doctor.clinic;
                  if (clinic == null) return;
                  await repo.updateClinic(clinic.copyWith(isOpen: v));
                  await state.refreshProfiles();
                  if (context.mounted) snack(context, v ? 'العيادة اتفتحت للحجز' : 'العيادة اتقفلت');
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionTitle('مواعيد النهاردة', action: 'كل المواعيد', onAction: () => onGo(1)),
        DbFuture<List<Appointment>>(
          load: () => repo.appointmentsOfDoctor(doctor.id, date: dateKey(DateTime.now())),
          builder: (context, appts) {
            final active = appts.where((a) => ApptStatus.active(a.status)).toList();
            if (active.isEmpty) {
              return const CardBox(
                child: Text('مفيش مواعيد النهاردة، يوم هادي.', style: Txt.bodySoft),
              );
            }
            return Column(
              children: [
                for (final a in active) ...[
                  _DoctorApptTile(appt: a),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onGo(2),
                icon: const Icon(Icons.post_add, size: 18),
                label: const Text('وظيفة جديدة'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onGo(3),
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('إعداد العيادة'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DoctorApptTile extends StatelessWidget {
  final Appointment appt;
  const _DoctorApptTile({required this.appt});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return CardBox(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(fmtTime(appt.startMin), style: Txt.h3.copyWith(fontSize: 14)),
              Text(ApptStatus.label(appt.status), style: Txt.small.copyWith(fontSize: 10.5)),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(appt.patientName, style: Txt.h3),
                Text(appt.notes.isEmpty ? appt.patientPhone : appt.notes,
                    style: Txt.small, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (appt.status == ApptStatus.pending)
            TextButton(
              onPressed: () async {
                await state.repo.setAppointmentStatus(appt.id, ApptStatus.confirmed);
                state.bump();
                if (context.mounted) snack(context, 'الموعد اتأكد');
              },
              child: const Text('تأكيد'),
            )
          else if (appt.status == ApptStatus.confirmed)
            TextButton(
              onPressed: () async {
                await state.repo.setAppointmentStatus(appt.id, ApptStatus.completed);
                state.bump();
                if (context.mounted) snack(context, 'تم إنهاء الزيارة');
              },
              child: const Text('تم'),
            )
          else
            StatusChip(appt.status),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Appointments
// ---------------------------------------------------------------------------

class DoctorAppointmentsScreen extends StatefulWidget {
  const DoctorAppointmentsScreen({super.key});

  @override
  State<DoctorAppointmentsScreen> createState() => _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen> {
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final doctor = state.doctor;
    if (doctor == null) {
      return const EmptyState(icon: Icons.error_outline, title: 'مفيش حساب دكتور');
    }
    return DbFuture<List<Appointment>>(
      load: () => state.repo.appointmentsOfDoctor(doctor.id),
      builder: (context, all) {
        final byDate = <String, List<Appointment>>{};
        for (final a in all) {
          byDate.putIfAbsent(a.date, () => []).add(a);
        }
        final today = DateTime.now();
        final start = DateTime(today.year, today.month, today.day);
        final dayAppts = byDate[dateKey(_day)] ?? const <Appointment>[];
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
              child: Row(
                children: [
                  Expanded(child: Text('المواعيد', style: Txt.display.copyWith(fontSize: 25))),
                  Pill('${all.where((a) => ApptStatus.active(a.status)).length} نشط',
                      color: C.primary, bg: C.primarySoft),
                ],
              ),
            ),
            SizedBox(
              height: 74,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: 10,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final d = start.add(Duration(days: i));
                  final count = (byDate[dateKey(d)] ?? const []).where((a) => ApptStatus.active(a.status)).length;
                  final selected = dateKey(d) == dateKey(_day);
                  return GestureDetector(
                    onTap: () => setState(() => _day = d),
                    child: Container(
                      width: 60,
                      decoration: BoxDecoration(
                        color: selected ? C.primary : C.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: selected ? C.primary : C.line),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(kWeekdays[weekdayIndex(d)],
                              style: Txt.small.copyWith(
                                  fontSize: 11, color: selected ? Colors.white70 : C.inkFaint)),
                          const SizedBox(height: 2),
                          Text('${d.day}',
                              style: Txt.h2.copyWith(color: selected ? Colors.white : C.ink)),
                          Text(count == 0 ? '—' : '$count',
                              style: Txt.small.copyWith(
                                  fontSize: 10, color: selected ? Colors.white70 : C.inkFaint)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: dayAppts.isEmpty
                  ? const EmptyState(
                      icon: Icons.event_busy_outlined,
                      title: 'مفيش مواعيد في اليوم ده',
                      body: 'اختار يوم تاني من الشريط فوق',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                      itemCount: dayAppts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _ApptAdminCard(appt: dayAppts[i]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ApptAdminCard extends StatelessWidget {
  final Appointment appt;
  const _ApptAdminCard({required this.appt});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    Future<void> setStatus(String s, String msg) async {
      await state.repo.setAppointmentStatus(appt.id, s);
      state.bump();
      if (context.mounted) snack(context, msg);
    }

    return CardBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: C.primarySoft, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    Text(fmtTime(appt.startMin).split(' ').first,
                        style: Txt.h3.copyWith(color: C.primary, fontSize: 14)),
                    Text(fmtTime(appt.startMin).split(' ').last,
                        style: Txt.small.copyWith(fontSize: 9.5, color: C.primary)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appt.patientName, style: Txt.h3),
                    Text(appt.patientPhone, style: Txt.small),
                    if (appt.notes.isNotEmpty)
                      Text(appt.notes, style: Txt.small.copyWith(color: C.inkSoft)),
                  ],
                ),
              ),
              StatusChip(appt.status),
            ],
          ),
          if (ApptStatus.active(appt.status)) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (appt.status == ApptStatus.pending)
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(38),
                        backgroundColor: C.primary,
                        textStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () => setStatus(ApptStatus.confirmed, 'الموعد اتأكد'),
                      child: const Text('تأكيد'),
                    ),
                  ),
                if (appt.status == ApptStatus.confirmed)
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(38),
                        backgroundColor: C.blue,
                        textStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () => setStatus(ApptStatus.completed, 'تم إنهاء الزيارة'),
                      child: const Text('تم الكشف'),
                    ),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(38),
                      foregroundColor: C.danger,
                      side: const BorderSide(color: C.line),
                      textStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 13),
                    ),
                    onPressed: () => setStatus(ApptStatus.cancelled, 'الموعد اتلغى'),
                    child: const Text('إلغاء'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Jobs
// ---------------------------------------------------------------------------

class DoctorJobsScreen extends StatelessWidget {
  const DoctorJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final doctor = state.doctor;
    if (doctor == null) {
      return const EmptyState(icon: Icons.error_outline, title: 'مفيش حساب دكتور');
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final saved = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const JobFormScreen()),
          );
          if (saved == true && context.mounted) snack(context, 'الوظيفة اتنشرت');
        },
        backgroundColor: C.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        icon: const Icon(Icons.add),
        label: const Text('وظيفة جديدة', style: TextStyle(fontFamily: 'PlexArabic', fontWeight: FontWeight.w600)),
      ),
      body: DbFuture<List<Job>>(
        load: () => state.repo.jobsOfDoctor(doctor.id),
        builder: (context, jobs) => ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
          children: [
            Row(
              children: [
                Expanded(child: Text('وظائف التمريض', style: Txt.display.copyWith(fontSize: 25))),
                Pill('${jobs.where((j) => j.isOpen).length} مفتوحة', color: C.primary, bg: C.primarySoft),
              ],
            ),
            const SizedBox(height: 4),
            Text('انشر الوظيفة، شوف المتقدمين، واختار المناسب.', style: Txt.small),
            const SizedBox(height: 16),
            if (jobs.isEmpty)
              const EmptyState(
                icon: Icons.work_outline,
                title: 'لسه منشرتش وظيفة',
                body: 'اضغط "وظيفة جديدة" واكتب تفاصيل الشغل.',
              )
            else
              for (final j in jobs) ...[
                _JobAdminCard(job: j),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _JobAdminCard extends StatelessWidget {
  final Job job;
  const _JobAdminCard({required this.job});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return CardBox(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => JobApplicantsScreen(jobId: job.id)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(job.title, style: Txt.h3, maxLines: 1, overflow: TextOverflow.ellipsis)),
              Pill(job.isOpen ? 'مفتوحة' : 'مقفولة',
                  color: job.isOpen ? C.primary : C.inkSoft,
                  bg: job.isOpen ? C.primarySoft : C.surfaceAlt),
            ],
          ),
          const SizedBox(height: 6),
          Text('${job.roleType} · ${job.city} · ${job.shift}', style: Txt.small),
          const SizedBox(height: 10),
          Row(
            children: [
              Pill('${job.applicantCount} متقدم', color: C.blue, bg: C.blueSoft, icon: Icons.people_outline),
              if (job.newApplicants > 0) ...[
                const SizedBox(width: 6),
                Pill('${job.newApplicants} جديد', color: C.amber, bg: C.amberSoft),
              ],
              const Spacer(),
              Text(job.salaryLabel, style: Txt.small.copyWith(color: C.primary, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(
                onPressed: () async {
                  await state.repo.setJobStatus(job.id, job.isOpen ? 'closed' : 'open');
                  state.bump();
                  if (context.mounted) {
                    snack(context, job.isOpen ? 'الوظيفة اتقفلت' : 'الوظيفة اتفتحت تاني');
                  }
                },
                child: Text(job.isOpen ? 'إغلاق الوظيفة' : 'إعادة فتح'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => JobFormScreen(job: job)),
                ),
                child: const Text('تعديل'),
              ),
              const Spacer(),
              const Icon(Icons.chevron_right, size: 18, color: C.inkFaint),
            ],
          ),
        ],
      ),
    );
  }
}

class JobApplicantsScreen extends StatelessWidget {
  final int jobId;
  const JobApplicantsScreen({super.key, required this.jobId});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: DbFuture<Job?>(
          load: () => state.repo.job(jobId),
          builder: (context, job) {
            if (job == null) {
              return const EmptyState(icon: Icons.error_outline, title: 'الوظيفة مش موجودة');
            }
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                  child: PageHeader(
                    title: job.title,
                    subtitle: '${job.roleType} · ${job.city} · ${job.shift}',
                    trailing: CircleIconButton(
                      icon: Icons.ios_share,
                      onTap: () async {
                        final text = '${job.title}\n${job.clinicName} · ${job.city}\n'
                            'الدوام: ${job.shift} · الراتب: ${job.salaryLabel}\n\n${job.description}\n\n'
                            'للتقديم من تطبيق شفا';
                        await Clipboard.setData(ClipboardData(text: text));
                        if (context.mounted) snack(context, 'نص الوظيفة اتنسخ، ابعتها على واتساب');
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: DbFuture<List<Application>>(
                    load: () => state.repo.applicationsForJob(job.id),
                    builder: (context, apps) {
                      if (apps.isEmpty) {
                        return const EmptyState(
                          icon: Icons.people_outline,
                          title: 'لسه محدش قدم',
                          body: 'شارك الوظيفة مع الممرضين عشان تتحل بسرعة.',
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                        itemCount: apps.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => _ApplicantCard(app: apps[i]),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ApplicantCard extends StatelessWidget {
  final Application app;
  const _ApplicantCard({required this.app});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    Future<void> setStatus(String s, String msg) async {
      await state.repo.setApplicationStatus(app.id, s);
      state.bump();
      if (context.mounted) snack(context, msg);
    }

    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarInitial(app.nurseName.substring(0, 1), seed: app.nurseId),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.nurseName, style: Txt.h3),
                    Text('${app.nurseSpecialty} · ${app.nurseExperience} سنة خبرة', style: Txt.small),
                  ],
                ),
              ),
              StatusChip(app.status),
            ],
          ),
          if (app.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: C.surfaceAlt, borderRadius: BorderRadius.circular(12)),
              child: Text(app.note, style: Txt.bodySoft),
            ),
          ],
          const SizedBox(height: 10),
          InfoRow(Icons.place_outlined, app.nurseCity),
          InfoRow(Icons.call_outlined, app.nursePhone),
          if (app.status == AppStatus.fresh) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(40),
                      textStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () => setStatus(AppStatus.accepted, 'اتقبل المتقدم'),
                    child: const Text('قبول'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(40),
                      foregroundColor: C.danger,
                      textStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 13.5),
                    ),
                    onPressed: () => setStatus(AppStatus.rejected, 'المتقدم اترفض'),
                    child: const Text('رفض'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class JobFormScreen extends StatefulWidget {
  final Job? job;
  const JobFormScreen({super.key, this.job});

  @override
  State<JobFormScreen> createState() => _JobFormScreenState();
}

class _JobFormScreenState extends State<JobFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _salaryMin;
  late final TextEditingController _salaryMax;
  late final TextEditingController _description;
  late final TextEditingController _requirements;
  late String _roleType;
  late String _city;
  late String _shift;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final j = widget.job;
    _title = TextEditingController(text: j?.title ?? '');
    _salaryMin = TextEditingController(text: j == null ? '' : '${j.salaryMin}');
    _salaryMax = TextEditingController(text: j == null ? '' : '${j.salaryMax}');
    _description = TextEditingController(text: j?.description ?? '');
    _requirements = TextEditingController(text: j?.requirements ?? '');
    _roleType = j?.roleType ?? kJobTypes.first;
    _city = j?.city ?? 'القاهرة';
    _shift = j?.shift ?? 'كامل';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final doctor = state.doctor!;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              PageHeader(title: widget.job == null ? 'وظيفة جديدة' : 'تعديل الوظيفة'),
              const SizedBox(height: 18),
              AppTextField(
                label: 'مسمى الوظيفة',
                controller: _title,
                hint: 'ممرض/ة عناية مركزة',
                validator: (v) => (v == null || v.trim().length < 3) ? 'اكتب مسمى واضح' : null,
              ),
              const SizedBox(height: 14),
              Text('نوع الوظيفة', style: Txt.label),
              const SizedBox(height: 6),
              ChoiceRow<String>(
                options: kJobTypes,
                value: _roleType,
                allowClear: false,
                label: (s) => s,
                onChanged: (v) => setState(() => _roleType = v ?? _roleType),
              ),
              const SizedBox(height: 14),
              Text('المدينة', style: Txt.label),
              const SizedBox(height: 6),
              ChoiceRow<String>(
                options: kCities,
                value: _city,
                allowClear: false,
                label: (s) => s,
                onChanged: (v) => setState(() => _city = v ?? _city),
              ),
              const SizedBox(height: 14),
              Text('الدوام', style: Txt.label),
              const SizedBox(height: 6),
              ChoiceRow<String>(
                options: kShifts,
                value: _shift,
                allowClear: false,
                label: (s) => s,
                onChanged: (v) => setState(() => _shift = v ?? _shift),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'الراتب من (ج.م)',
                      controller: _salaryMin,
                      keyboard: TextInputType.number,
                      validator: (v) =>
                          (v == null || int.tryParse(v.trim()) == null) ? 'رقم مطلوب' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppTextField(
                      label: 'لـ (ج.م)',
                      controller: _salaryMax,
                      keyboard: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'وصف الوظيفة',
                controller: _description,
                maxLines: 3,
                hint: 'المهام وساعات الشغل',
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'المتطلبات (سطر لكل متطلب)',
                controller: _requirements,
                maxLines: 3,
                hint: 'خبرة سنتين\nشهادة تمريض',
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: widget.job == null ? 'انشر الوظيفة' : 'حفظ التعديلات',
                loading: _saving,
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;
                  setState(() => _saving = true);
                  final min = int.tryParse(_salaryMin.text.trim()) ?? 0;
                  final max = int.tryParse(_salaryMax.text.trim()) ?? min;
                  if (widget.job == null) {
                    await state.repo.createJob(
                      doctor: doctor,
                      title: _title.text,
                      roleType: _roleType,
                      city: _city,
                      shift: _shift,
                      salaryMin: min,
                      salaryMax: max,
                      description: _description.text,
                      requirements: _requirements.text,
                    );
                  } else {
                    await state.repo.updateJob(
                      id: widget.job!.id,
                      title: _title.text,
                      roleType: _roleType,
                      city: _city,
                      shift: _shift,
                      salaryMin: min,
                      salaryMax: max,
                      description: _description.text,
                      requirements: _requirements.text,
                    );
                  }
                  state.bump();
                  if (mounted) Navigator.pop(context, true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Clinic settings
// ---------------------------------------------------------------------------

class ClinicSettingsScreen extends StatelessWidget {
  const ClinicSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final doctor = state.doctor;
    if (doctor == null || doctor.clinic == null) {
      return const EmptyState(icon: Icons.error_outline, title: 'مفيش عيادة');
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        Text('عيادتي', style: Txt.display.copyWith(fontSize: 25)),
        const SizedBox(height: 4),
        Text('بيانات العيادة والمواعيد اللي المرضى بيشوفوها.', style: Txt.small),
        const SizedBox(height: 16),
        CardBox(
          child: Column(
            children: [
              InfoRow(Icons.local_hospital_outlined, doctor.clinic!.name),
              InfoRow(Icons.place_outlined, '${doctor.clinic!.address}، ${doctor.clinic!.city}'),
              InfoRow(Icons.payments_outlined, 'سعر الكشف ${fmtMoney(doctor.fee)}'),
              InfoRow(Icons.timelapse, 'مدة الموعد ${doctor.clinic!.slotMinutes} دقيقة'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'تعديل بيانات العيادة',
          icon: Icons.edit_outlined,
          onPressed: () async {
            final saved = await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => const ClinicEditScreen()),
            );
            if (saved == true && context.mounted) snack(context, 'البيانات اتحفظت');
          },
        ),
        const SizedBox(height: 18),
        const SectionTitle('مواعيد العمل'),
        DbFuture<List<WorkingDay>>(
          load: () => state.repo.workingHours(doctor.clinic!.id),
          builder: (context, hours) => Column(
            children: [
              for (final h in hours) ...[
                _WorkingDayTile(day: h),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => showSwitchAccountSheet(context),
          icon: const Icon(Icons.swap_horiz, size: 18),
          label: const Text('تبديل الحساب'),
        ),
      ],
    );
  }
}

class _WorkingDayTile extends StatelessWidget {
  final WorkingDay day;
  const _WorkingDayTile({required this.day});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    Future<void> save(WorkingDay updated) async {
      await state.repo.saveWorkingDay(updated);
      state.bump();
    }

    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Text(day.label,
                style: Txt.body.copyWith(fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: day.isActive
                ? Row(
                    children: [
                      _TimeChip(
                        minutes: day.startMin,
                        onPick: (m) => save(day.copyWith(startMin: m)),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('—', style: Txt.small),
                      ),
                      _TimeChip(
                        minutes: day.endMin,
                        onPick: (m) => save(day.copyWith(endMin: m)),
                      ),
                    ],
                  )
                : Text('مغلق', style: Txt.small),
          ),
          Switch(
            value: day.isActive,
            activeThumbColor: C.primary,
            onChanged: (v) => save(day.copyWith(isActive: v)),
          ),
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final int minutes;
  final ValueChanged<int> onPick;
  const _TimeChip({required this.minutes, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showTimePickerDialog(context, minutes);
        if (picked != null) onPick(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: C.surfaceAlt,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(fmtTime(minutes), style: Txt.small.copyWith(color: C.ink, fontWeight: FontWeight.w500)),
      ),
    );
  }
}

Future<int?> showTimePickerDialog(BuildContext context, int initial) {
  final options = <int>[for (var m = 6 * 60; m <= 23 * 60; m += 30) m];
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('اختار الوقت'),
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      content: SizedBox(
        width: 240,
        height: 320,
        child: ListView.builder(
          itemCount: options.length,
          itemBuilder: (ctx2, i) {
            final m = options[i];
            final selected = m == initial;
            return ListTile(
              dense: true,
              title: Text(fmtTime(m),
                  style: Txt.body.copyWith(
                      color: selected ? C.primary : C.ink,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
              trailing: selected ? const Icon(Icons.check, size: 18, color: C.primary) : null,
              onTap: () => Navigator.pop(ctx, m),
            );
          },
        ),
      ),
    ),
  );
}

class ClinicEditScreen extends StatefulWidget {
  const ClinicEditScreen({super.key});

  @override
  State<ClinicEditScreen> createState() => _ClinicEditScreenState();
}

class _ClinicEditScreenState extends State<ClinicEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _fee;
  late final TextEditingController _bio;
  late String _city;
  late int _slot;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final d = context.read<AppState>().doctor!;
    _name = TextEditingController(text: d.clinic!.name);
    _address = TextEditingController(text: d.clinic!.address);
    _phone = TextEditingController(text: d.clinic!.phone);
    _fee = TextEditingController(text: '${d.fee}');
    _bio = TextEditingController(text: d.bio);
    _city = d.clinic!.city;
    _slot = d.clinic!.slotMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              const PageHeader(title: 'بيانات العيادة'),
              const SizedBox(height: 18),
              AppTextField(
                label: 'اسم العيادة',
                controller: _name,
                validator: (v) => (v == null || v.trim().length < 3) ? 'اكتب اسم العيادة' : null,
              ),
              const SizedBox(height: 12),
              AppTextField(label: 'العنوان', controller: _address),
              const SizedBox(height: 12),
              AppTextField(
                label: 'تليفون العيادة',
                controller: _phone,
                keyboard: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'سعر الكشف (ج.م)',
                controller: _fee,
                keyboard: TextInputType.number,
                validator: (v) => (v == null || int.tryParse(v.trim()) == null) ? 'رقم مطلوب' : null,
              ),
              const SizedBox(height: 14),
              Text('المدينة', style: Txt.label),
              const SizedBox(height: 6),
              ChoiceRow<String>(
                options: kCities,
                value: _city,
                allowClear: false,
                label: (s) => s,
                onChanged: (v) => setState(() => _city = v ?? _city),
              ),
              const SizedBox(height: 14),
              Text('مدة الموعد', style: Txt.label),
              const SizedBox(height: 6),
              ChoiceRow<int>(
                options: const [10, 15, 20, 30],
                value: _slot,
                allowClear: false,
                label: (m) => '$m دقيقة',
                onChanged: (v) => setState(() => _slot = v ?? _slot),
              ),
              const SizedBox(height: 14),
              AppTextField(label: 'نبذة عنك', controller: _bio, maxLines: 3),
              const SizedBox(height: 22),
              PrimaryButton(
                label: 'حفظ',
                loading: _saving,
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;
                  setState(() => _saving = true);
                  final d = state.doctor!;
                  await state.repo.updateClinic(d.clinic!.copyWith(
                    name: _name.text.trim(),
                    address: _address.text.trim(),
                    city: _city,
                    phone: _phone.text.trim(),
                    slotMinutes: _slot,
                  ));
                  await state.repo.updateDoctor(d.copyWith(
                    fee: int.tryParse(_fee.text.trim()) ?? d.fee,
                    bio: _bio.text.trim(),
                  ));
                  await state.refreshProfiles();
                  if (mounted) Navigator.pop(context, true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
