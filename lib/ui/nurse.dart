import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../state/app_state.dart';
import 'common.dart';
import 'theme.dart';
import 'widgets.dart';

class NurseShell extends StatefulWidget {
  const NurseShell({super.key});

  @override
  State<NurseShell> createState() => _NurseShellState();
}

class _NurseShellState extends State<NurseShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      const NurseJobsScreen(),
      const NurseApplicationsScreen(),
      const NurseAccountScreen(),
    ];
    return Scaffold(
      body: SafeArea(bottom: false, child: IndexedStack(index: _index, children: tabs)),
      bottomNavigationBar: AppNavBar(
        index: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          (Icons.work_outline, 'الوظائف'),
          (Icons.assignment_turned_in_outlined, 'طلباتي'),
          (Icons.person_outline, 'حسابي'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Jobs feed
// ---------------------------------------------------------------------------

class NurseJobsScreen extends StatefulWidget {
  const NurseJobsScreen({super.key});

  @override
  State<NurseJobsScreen> createState() => _NurseJobsScreenState();
}

class _NurseJobsScreenState extends State<NurseJobsScreen> {
  final _controller = TextEditingController();
  String _query = '';
  String? _city;
  String? _type;
  late Future<List<Job>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = context.read<AppState>().repo.jobs(q: _query, city: _city, roleType: _type);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return FutureBuilder<List<Job>>(
      future: _future,
      builder: (context, jobSnap) {
        return FutureBuilder<List<Application>>(
          future: state.repo.applicationsOfNurse(state.nurse?.id ?? 0),
          builder: (context, appSnap) {
            final applied = {for (final a in (appSnap.data ?? const <Application>[])) a.jobId: a.status};
            final jobs = jobSnap.data ?? const <Job>[];
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('وظائف التمريض', style: Txt.display.copyWith(fontSize: 25)),
                          const SizedBox(height: 2),
                          Text('${jobs.length} وظيفة متاحة دلوقتي', style: Txt.small),
                        ],
                      ),
                    ),
                    AvatarInitial(state.nurse?.initial ?? 'م', seed: 2, size: 44),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _controller,
                  style: Txt.body,
                  onChanged: (v) => setState(() {
                    _query = v;
                    _reload();
                  }),
                  decoration: InputDecoration(
                    hintText: 'دوّر على وظيفة أو عيادة',
                    prefixIcon: const Icon(Icons.search, size: 20, color: C.inkFaint),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setState(() {
                              _controller.clear();
                              _query = '';
                              _reload();
                            }),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                ChoiceRow<String>(
                  options: kJobTypes,
                  value: _type,
                  label: (s) => s,
                  onChanged: (v) => setState(() {
                    _type = v;
                    _reload();
                  }),
                ),
                const SizedBox(height: 8),
                ChoiceRow<String>(
                  options: kCities,
                  value: _city,
                  label: (s) => s,
                  onChanged: (v) => setState(() {
                    _city = v;
                    _reload();
                  }),
                ),
                const SizedBox(height: 16),
                if (jobSnap.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
                  )
                else if (jobs.isEmpty)
                  const EmptyState(
                    icon: Icons.work_off_outlined,
                    title: 'مفيش وظائف بالفلتر ده',
                    body: 'جرّب مدينة أو نوع تاني',
                  )
                else
                  for (final j in jobs) ...[
                    JobCard(job: j, appliedStatus: applied[j.id]),
                    const SizedBox(height: 10),
                  ],
              ],
            );
          },
        );
      },
    );
  }
}

class JobCard extends StatelessWidget {
  final Job job;
  final String? appliedStatus;

  const JobCard({super.key, required this.job, this.appliedStatus});

  @override
  Widget build(BuildContext context) {
    return CardBox(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => JobDetailScreen(jobId: job.id)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(job.title, style: Txt.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              // The feed only says "you already applied"; the outcome lives in
              // «طلباتي» so a rejection is never mistaken for the job's state.
              if (appliedStatus != null)
                const Pill('قدّمت', color: C.primary, bg: C.primarySoft, icon: Icons.check),
            ],
          ),
          const SizedBox(height: 4),
          Text('${job.doctorName} · ${job.clinicName}', style: Txt.small),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Pill(job.city, color: C.blue, bg: C.blueSoft, icon: Icons.place_outlined),
              Pill(job.shift, color: C.inkSoft, bg: C.surfaceAlt, icon: Icons.schedule),
              Pill(job.roleType, color: C.primary, bg: C.primarySoft),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(job.salaryLabel, style: Txt.h3.copyWith(color: C.primary, fontSize: 15)),
              const Spacer(),
              Text('${job.applicantCount} متقدم', style: Txt.small),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: C.inkFaint),
            ],
          ),
        ],
      ),
    );
  }
}

class JobDetailScreen extends StatelessWidget {
  final int jobId;
  const JobDetailScreen({super.key, required this.jobId});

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
            return DbFuture<List<Application>>(
              load: () => state.repo.applicationsOfNurse(state.nurse?.id ?? 0),
              builder: (context, apps) {
                final mine = apps.where((a) => a.jobId == job.id).firstOrNull;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                      child: PageHeader(
                        title: 'تفاصيل الوظيفة',
                        trailing: CircleIconButton(
                          icon: Icons.ios_share,
                          onTap: () async {
                            await Clipboard.setData(ClipboardData(
                              text: '${job.title}\n${job.clinicName} · ${job.city}\n'
                                  '${job.shift} · ${job.salaryLabel}\n\n${job.description}',
                            ));
                            if (context.mounted) snack(context, 'نص الوظيفة اتنسخ');
                          },
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                        children: [
                          CardBox(
                            color: C.primary,
                            border: Border.all(color: C.primary),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(job.title,
                                    style: Txt.h1.copyWith(color: Colors.white, fontSize: 21)),
                                const SizedBox(height: 6),
                                Text('${job.doctorName} · ${job.clinicName}',
                                    style: Txt.small.copyWith(color: Colors.white70)),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    const Icon(Icons.payments_outlined, size: 17, color: Colors.white70),
                                    const SizedBox(width: 6),
                                    Text(job.salaryLabel,
                                        style: Txt.h3.copyWith(color: Colors.white, fontSize: 16)),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: C.accent,
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Text(job.shift,
                                          style: Txt.small.copyWith(
                                              color: C.ink, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          CardBox(
                            child: Column(
                              children: [
                                InfoRow(Icons.place_outlined, job.city),
                                InfoRow(Icons.medical_services_outlined, job.roleType),
                                InfoRow(Icons.calendar_today_outlined,
                                    'اتنشرت ${fmtDateShort(DateTime.tryParse(job.createdAt) ?? DateTime.now())}'),
                                InfoRow(Icons.people_outline, '${job.applicantCount} متقدم على الوظيفة'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const SectionTitle('الوصف'),
                          Text(job.description, style: Txt.body),
                          const SizedBox(height: 18),
                          const SectionTitle('المتطلبات'),
                          for (final line in job.requirements.split('\n').where((l) => l.trim().isNotEmpty))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 6, left: 8),
                                    child: Icon(Icons.circle, size: 5, color: C.primary),
                                  ),
                                  Expanded(child: Text(line, style: Txt.body)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.fromLTRB(
                          18, 12, 18, 12 + MediaQuery.of(context).padding.bottom * 0.4),
                      decoration: const BoxDecoration(
                        color: C.bg,
                        border: Border(top: BorderSide(color: C.line)),
                      ),
                      child: mine != null
                          ? Row(
                              children: [
                                const Icon(Icons.check_circle_outline, color: C.primary),
                                const SizedBox(width: 8),
                                Text('انت قدمت على الوظيفة دي',
                                    style: Txt.body.copyWith(fontWeight: FontWeight.w600)),
                                const Spacer(),
                                StatusChip(mine.status),
                              ],
                            )
                          : PrimaryButton(
                              label: job.isOpen ? 'قدّم على الوظيفة' : 'الوظيفة مقفولة',
                              icon: Icons.send_outlined,
                              onPressed: job.isOpen
                                  ? () => showApplySheet(context, job)
                                  : null,
                            ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

Future<void> showApplySheet(BuildContext context, Job job) async {
  final state = context.read<AppState>();
  final note = TextEditingController();
  final formKey = GlobalKey<FormState>();
  await showAppSheet(
    context,
    StatefulBuilder(
      builder: (ctx, setSheet) {
        var loading = false;
        return Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(job.title, style: Txt.h2),
              Text('${job.clinicName} · ${job.city}', style: Txt.small),
              const SizedBox(height: 16),
              CardBox(
                color: C.surfaceAlt,
                border: Border.all(color: C.surfaceAlt),
                child: Column(
                  children: [
                    KeyValue('الاسم', state.nurse?.name ?? ''),
                    KeyValue('التخصص', state.nurse?.specialty ?? ''),
                    KeyValue('الخبرة', '${state.nurse?.experience ?? 0} سنة'),
                    KeyValue('الموبايل', state.nurse?.phone ?? ''),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'رسالة للدكتور (اختياري)',
                controller: note,
                maxLines: 3,
                hint: 'اكتب خبرتك في سطرين',
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'إرسال الطلب',
                loading: loading,
                icon: Icons.send_outlined,
                onPressed: () async {
                  setSheet(() => loading = true);
                  final nurse = state.nurse;
                  if (nurse == null) return;
                  try {
                    await state.repo.apply(job: job, nurse: nurse, note: note.text);
                    state.bump();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) snack(context, 'طلبك وصل للدكتور');
                  } on BookingException catch (e) {
                    setSheet(() => loading = false);
                    snack(context, e.message);
                  }
                },
              ),
            ],
          ),
        );
      },
    ),
    title: 'تقديم على الوظيفة',
  );
}

// ---------------------------------------------------------------------------
// My applications
// ---------------------------------------------------------------------------

class NurseApplicationsScreen extends StatelessWidget {
  const NurseApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final nurse = state.nurse;
    if (nurse == null) {
      return const EmptyState(icon: Icons.error_outline, title: 'مفيش حساب ممرض');
    }
    return DbFuture<List<Application>>(
      load: () => state.repo.applicationsOfNurse(nurse.id),
      builder: (context, apps) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          Text('طلباتي', style: Txt.display.copyWith(fontSize: 25)),
          const SizedBox(height: 2),
          Text('${apps.length} طلب مقدَّم', style: Txt.small),
          const SizedBox(height: 16),
          if (apps.isEmpty)
            const EmptyState(
              icon: Icons.assignment_outlined,
              title: 'لسه مقدمتش على وظيفة',
              body: 'اتفرج على الوظائف المتاحة وقدم على اللي يناسبك.',
            )
          else
            for (final a in apps) ...[
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(a.jobTitle, style: Txt.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        StatusChip(a.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${a.doctorName} · ${a.city}', style: Txt.small),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Pill(a.shift, color: C.inkSoft, bg: C.surfaceAlt, icon: Icons.schedule),
                        const SizedBox(width: 6),
                        Pill(
                          a.salaryMin == a.salaryMax
                              ? fmtMoney(a.salaryMin)
                              : '${fmtMoney(a.salaryMin)} — ${fmtMoney(a.salaryMax)}',
                          color: C.primary,
                          bg: C.primarySoft,
                        ),
                      ],
                    ),
                    if (a.note.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('رسالتك: ${a.note}', style: Txt.small.copyWith(fontStyle: FontStyle.italic)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Nurse account
// ---------------------------------------------------------------------------

class NurseAccountScreen extends StatelessWidget {
  const NurseAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final nurse = state.nurse;
    if (nurse == null) {
      return const EmptyState(icon: Icons.error_outline, title: 'مفيش حساب ممرض');
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        Text('حسابي', style: Txt.display.copyWith(fontSize: 25)),
        const SizedBox(height: 16),
        CardBox(
          child: Column(
            children: [
              Row(
                children: [
                  AvatarInitial(nurse.initial, seed: 2, size: 58),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nurse.name, style: Txt.h2),
                        const SizedBox(height: 2),
                        Text(nurse.specialty, style: Txt.small),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              InfoRow(Icons.place_outlined, nurse.city),
              InfoRow(Icons.workspace_premium_outlined, '${nurse.experience} سنة خبرة'),
              InfoRow(Icons.badge_outlined, 'رقم الترخيص ${nurse.licenseNo}'),
              InfoRow(Icons.call_outlined, nurse.phone),
              if (nurse.bio.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(nurse.bio, style: Txt.bodySoft),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'تعديل البيانات',
          icon: Icons.edit_outlined,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NurseProfileEditScreen()),
          ),
        ),
        const SizedBox(height: 18),
        AccountTiles(
          onSwitch: () => showSwitchAccountSheet(context),
        ),
      ],
    );
  }
}

class NurseProfileEditScreen extends StatefulWidget {
  const NurseProfileEditScreen({super.key});

  @override
  State<NurseProfileEditScreen> createState() => _NurseProfileEditScreenState();
}

class _NurseProfileEditScreenState extends State<NurseProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _license;
  late final TextEditingController _phone;
  late final TextEditingController _experience;
  late final TextEditingController _bio;
  late String _city;
  late String _specialty;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final n = context.read<AppState>().nurse!;
    _name = TextEditingController(text: n.name);
    _license = TextEditingController(text: n.licenseNo);
    _phone = TextEditingController(text: n.phone);
    _experience = TextEditingController(text: '${n.experience}');
    _bio = TextEditingController(text: n.bio);
    _city = n.city;
    _specialty = n.specialty;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    const specialties = [
      'تمريض عناية مركزة',
      'تمريض باطنة',
      'تمريض أطفال',
      'تمريض عمليات',
      'تمريض منزلي',
      'تمريض أسنان',
    ];
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              const PageHeader(title: 'بياناتي'),
              const SizedBox(height: 18),
              AppTextField(
                label: 'الاسم',
                controller: _name,
                validator: (v) => (v == null || v.trim().length < 3) ? 'اكتب اسمك' : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'رقم الترخيص',
                controller: _license,
                hint: 'NR-0000',
              ),
              const SizedBox(height: 12),
              AppTextField(label: 'الموبايل', controller: _phone, keyboard: TextInputType.phone),
              const SizedBox(height: 12),
              AppTextField(
                label: 'سنين الخبرة',
                controller: _experience,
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
              Text('التخصص', style: Txt.label),
              const SizedBox(height: 6),
              ChoiceRow<String>(
                options: specialties,
                value: _specialty,
                allowClear: false,
                label: (s) => s,
                onChanged: (v) => setState(() => _specialty = v ?? _specialty),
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
                  final n = state.nurse!;
                  await state.repo.updateNurse(n.copyWith(
                    name: _name.text.trim(),
                    licenseNo: _license.text.trim(),
                    phone: _phone.text.trim(),
                    experience: int.tryParse(_experience.text.trim()) ?? n.experience,
                    city: _city,
                    specialty: _specialty,
                    bio: _bio.text.trim(),
                  ));
                  await state.refreshProfiles();
                  if (mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
