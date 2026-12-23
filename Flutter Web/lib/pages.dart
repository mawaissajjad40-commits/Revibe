import 'package:material_ui/material_ui.dart';

import 'main.dart';
import 'model.dart';
import 'store.dart';
import 'report_pages.dart';
import 'staff.dart';

class Dashboard extends StatefulWidget {
  const Dashboard(this.member, this.store, {super.key});
  final Member member;
  final ReportStore store;
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  late Stream<List<WasteReport>> reports = widget.store.watch(widget.member);
  int tab = 0;
  String filter = 'All';
  String search = '';
  Role get role => widget.member.role;
  bool get canReport => role == Role.citizen || role == Role.business;
  FirebaseStore? get staffStore =>
      role == Role.admin && widget.store is FirebaseStore
      ? widget.store as FirebaseStore
      : null;

  String get queue => switch (role) {
    Role.admin => 'Review queue',
    Role.collector => 'Pickups',
    Role.plant => 'Materials',
    _ => 'Reports',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Brand(),
      actions: [
        if (widget.store is DemoStore)
          Padding(
            padding: const EdgeInsets.only(right: 15),
            child: TextButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: const Text('Roles'),
            ),
          ),
        if (widget.store is FirebaseStore)
          if (staffStore case final store?)
            IconButton(
              onPressed: () =>
                  openPage(context, StaffAccountsPage(widget.member, store)),
              tooltip: 'Staff accounts',
              icon: const Icon(Icons.manage_accounts_outlined),
            ),
        if (widget.store is FirebaseStore)
          IconButton(
            onPressed: () => setState(() => tab = 2),
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
          ),
      ],
    ),
    body: StreamBuilder<List<WasteReport>>(
      stream: reports,
      builder: (context, snapshot) {
        if (tab == 2) return profile(snapshot.data ?? []);
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 34),
                  const SizedBox(height: 12),
                  Text(
                    errorMessage(snapshot.error!),
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () => setState(
                      () => reports = widget.store.watch(widget.member),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final sorted = [...snapshot.data!]
          ..sort((a, b) => b.date.compareTo(a.date));
        return tab == 0 ? home(sorted) : queuePage(sorted);
      },
    ),
    bottomNavigationBar: NavigationBar(
      height: 69,
      selectedIndex: tab,
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xffe4efce),
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: const Icon(Icons.list_alt_outlined),
          label: queue,
        ),
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
      onDestinationSelected: (value) => setState(() => tab = value),
    ),
  );

  Widget home(List<WasteReport> reports) {
    final (header, headline, description, button, glyph) = switch (role) {
      Role.citizen => (
        'CITIZEN WORKSPACE',
        'Spot it.\nReport it.',
        'Help keep your area clean.',
        'Report waste',
        Icons.add_rounded,
      ),
      Role.business => (
        'COMMERCIAL WORKSPACE',
        'Book a\nclean pickup.',
        'Schedule waste collection for your business.',
        'Request pickup',
        Icons.add_rounded,
      ),
      Role.admin => (
        'ADMIN WORKSPACE',
        'Manage the\nnext pickup.',
        'Review requests and assign collection crews.',
        'Review reports',
        Icons.arrow_forward_rounded,
      ),
      Role.collector => (
        'COLLECTOR WORKSPACE',
        'Your pickup\nroute starts here.',
        'Find assigned jobs and log completed pickups.',
        'View pickups',
        Icons.arrow_forward_rounded,
      ),
      Role.plant => (
        'FACILITY WORKSPACE',
        'Give waste\na second life.',
        'Sort delivered waste and log the materials.',
        'View materials',
        Icons.arrow_forward_rounded,
      ),
    };
    final pending = reports
        .where(
          (r) => switch (role) {
            Role.collector => r.stage == Stage.assigned,
            Role.plant => r.stage == Stage.collected,
            _ => r.stage == Stage.submitted,
          },
        )
        .length;
    final done = reports
        .where(
          (r) => role == Role.plant
              ? r.stage == Stage.recycled
              : r.stage.index >= Stage.collected.index,
        )
        .length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(19, 12, 19, 16),
      children: [
        Text(header, style: labelStyle()),
        const SizedBox(height: 7),
        Text(
          'Hi, ${widget.member.name.split(' ').first}',
          style: titleStyle(34),
        ),
        const SizedBox(height: 15),
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  heroAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xff15382a),
                        Color(0xd5173b2d),
                        Color(0x17103423),
                      ],
                      stops: [0, .49, 1],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 20, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(headline, style: titleStyle(35, color: Colors.white)),
                    const SizedBox(height: 7),
                    SizedBox(
                      width: 200,
                      child: Text(
                        description,
                        style: const TextStyle(
                          color: Color(0xffe1eddd),
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: lime,
                        foregroundColor: ink,
                        minimumSize: const Size(0, 42),
                      ),
                      onPressed: () async {
                        if (canReport) {
                          final ticket = await openPage<String>(
                            context,
                            ReportForm(widget.member, widget.store),
                          );
                          if (ticket != null && mounted) {
                            setState(() {
                              tab = 1;
                              filter = 'All';
                              search = '';
                            });
                            toast(context, 'Report $ticket submitted.');
                          }
                        } else {
                          setState(() => tab = 1);
                        }
                      },
                      icon: Icon(glyph, size: 18),
                      label: Text(button),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: stat(
                role == Role.plant
                    ? 'To process'
                    : role == Role.collector
                    ? 'Assigned'
                    : 'Awaiting review',
                pending,
                Icons.schedule_rounded,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: stat(
                role == Role.plant ? 'Processed' : 'Collected',
                done,
                Icons.task_alt_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent activity', style: titleStyle(22)),
            TextButton(
              onPressed: () => setState(() => tab = 1),
              child: const Text('View all'),
            ),
          ],
        ),
        if (reports.isEmpty)
          const EmptyState('No activity yet', 'New reports will show up here.'),
        for (final report in reports.take(3)) reportCard(report),
      ],
    );
  }

  Widget stat(String name, int total, IconData icon) => Surface(
    padding: const EdgeInsets.all(11),
    child: Row(
      children: [
        IconTile(icon, size: 33),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$total', style: titleStyle(23)),
              Text(
                name,
                style: const TextStyle(
                  color: muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget queuePage(List<WasteReport> reports) {
    final visible = reports
        .where(
          (r) =>
              (filter == 'All' || filter == r.stage.label) &&
              '${r.title} ${r.area} ${r.shortId} ${r.type} ${r.material}'
                  .toLowerCase()
                  .contains(search),
        )
        .toList();
    final filters = switch (role) {
      Role.collector => ['All', 'Assigned', 'Collected', 'Processed'],
      Role.plant => ['All', 'Collected', 'Processed'],
      _ => ['All', for (final stage in Stage.values) stage.label],
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(19, 13, 19, 16),
      children: [
        Text(queue, style: titleStyle(36)),
        const SizedBox(height: 7),
        Text(switch (role) {
          Role.admin => 'Check payment references and assign ready reports.',
          Role.collector =>
            'Open a job to see its location and log collection.',
          Role.plant => 'Review delivered waste and material records.',
          _ => 'Follow a report from submission to recycling.',
        }, style: const TextStyle(color: muted)),
        if (role == Role.plant) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: stat(
                  'Records',
                  reports.where((r) => r.stage == Stage.recycled).length,
                  Icons.inventory_2_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Surface(
                  child: Text(
                    '${reports.fold<double>(0, (total, r) => total + r.kg).toStringAsFixed(1)} kg logged',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: forest,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        TextFormField(
          initialValue: search,
          onChanged: (value) =>
              setState(() => search = value.trim().toLowerCase()),
          decoration: const InputDecoration(
            hintText: 'Search reports',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final option in filters)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(option),
                    selected: filter == option,
                    onSelected: (_) => setState(() => filter = option),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (visible.isEmpty)
          const EmptyState(
            'No matching reports',
            'Try another filter or search term.',
          ),
        for (final report in visible) reportCard(report),
      ],
    );
  }

  Widget reportCard(WasteReport report) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Surface(
      padding: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(11, 2, 11, 2),
        leading: IconTile(wasteIcon(report.type)),
        title: Text(
          report.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        subtitle: Text(
          '${report.shortId}  /  ${report.area}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: muted, fontSize: 11),
        ),
        trailing: StagePill(report.stage),
        onTap: () => openPage(
          context,
          ReportDetail(widget.member, widget.store, report.id),
        ),
      ),
    ),
  );

  Widget profile(List<WasteReport> reports) => ListView(
    padding: const EdgeInsets.fromLTRB(19, 14, 19, 16),
    children: [
      Text('Profile', style: titleStyle(36)),
      const SizedBox(height: 16),
      Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(roleIcon(role), size: 53),
            const SizedBox(height: 12),
            Text(widget.member.name, style: titleStyle(26)),
            const SizedBox(height: 3),
            Text(widget.member.email, style: const TextStyle(color: muted)),
            const SizedBox(height: 10),
            Pill(role.label, forest, const Color(0xffe4efce)),
          ],
        ),
      ),
      const SizedBox(height: 13),
      if (staffStore case final store?) ...[
        FilledButton.icon(
          onPressed: () =>
              openPage(context, StaffAccountsPage(widget.member, store)),
          icon: const Icon(Icons.manage_accounts_outlined),
          label: const Text('Manage staff accounts'),
        ),
        const SizedBox(height: 9),
      ],
      OutlinedButton.icon(
        onPressed: () => Navigator.pop(context),
        icon: Icon(
          widget.store is DemoStore
              ? Icons.swap_horiz_rounded
              : Icons.logout_rounded,
        ),
        label: Text(
          widget.store is DemoStore ? 'Switch demo role' : 'Sign out',
        ),
      ),
      const SizedBox(height: 17),
      Text('Completed history', style: titleStyle(23)),
      const SizedBox(height: 10),
      if (!reports.any((r) => r.stage.index >= Stage.collected.index))
        const EmptyState(
          'No completed pickups yet',
          'Collected and processed reports will appear here.',
        ),
      for (final report
          in (reports
              .where((r) => r.stage.index >= Stage.collected.index)
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date))))
        reportCard(report),
    ],
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.title, this.message, {super.key});
  final String title, message;
  @override
  Widget build(BuildContext context) => Surface(
    child: Column(
      children: [
        const IconTile(Icons.inbox_outlined),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, color: ink),
        ),
        const SizedBox(height: 3),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted, fontSize: 12),
        ),
      ],
    ),
  );
}
