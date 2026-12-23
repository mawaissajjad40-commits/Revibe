import 'package:material_ui/material_ui.dart';

import 'main.dart' hide main;
import 'model.dart';
import 'pages.dart';
import 'store.dart';

const siteBackground = Color(0xfff8f9f1);
const siteGutter = 36.0;
const siteWidth = 1200.0;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RevibeApp(home: ReVibeWebsite()));
}

class ReVibeWebsite extends StatefulWidget {
  const ReVibeWebsite({super.key});

  @override
  State<ReVibeWebsite> createState() => _ReVibeWebsiteState();
}

class _ReVibeWebsiteState extends State<ReVibeWebsite> {
  final _workflow = GlobalKey();
  late final Future<DemoStore> _store = DemoStore.open();
  Future<FirebaseStore>? _firebase;
  bool _opening = false;

  void _showWorkflow() {
    final section = _workflow.currentContext;
    if (section == null) return;
    Scrollable.ensureVisible(
      section,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openDemo([Role? role]) async {
    if (_opening) return;
    _opening = true;
    try {
      final store = await _store;
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => _DemoDialog(store: store, role: role),
      );
    } catch (error) {
      if (mounted) toast(context, errorMessage(error));
    } finally {
      _opening = false;
    }
  }

  Future<void> _openAccount({bool signUp = false}) async {
    if (_opening) return;
    _opening = true;
    try {
      final store = await (_firebase ??= FirebaseStore.connect());
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _WebAccountPage(store: store, signUp: signUp),
        ),
      );
    } catch (error) {
      _firebase = null;
      if (mounted) toast(context, errorMessage(error));
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: siteBackground,
    body: SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            _SiteHeader(onWorkflow: _showWorkflow, onLogIn: _openAccount),
            _SiteSection(
              child: _Hero(
                onRegister: () => _openAccount(signUp: true),
                onLogIn: _openAccount,
              ),
            ),
            ColoredBox(
              key: _workflow,
              color: const Color(0xffedf1e4),
              child: _SiteSection(child: _Workflow(onRole: _openDemo)),
            ),
            const _SiteSection(child: _Footer()),
          ],
        ),
      ),
    ),
  );
}

class _SiteSection extends StatelessWidget {
  const _SiteSection({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final gutter = constraints.maxWidth < 540 ? 20.0 : siteGutter;
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: gutter),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: siteWidth),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      );
    },
  );
}

class _SiteHeader extends StatelessWidget {
  const _SiteHeader({required this.onWorkflow, required this.onLogIn});
  final VoidCallback onWorkflow, onLogIn;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: line)),
    ),
    child: _SiteSection(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 500;
          return SizedBox(
            height: compact ? 68 : 79,
            child: Row(
              children: [
                const Brand(),
                const Spacer(),
                if (!compact) ...[
                  TextButton(
                    onPressed: onWorkflow,
                    child: const Text('How it works'),
                  ),
                  const SizedBox(width: 17),
                ],
                FilledButton.icon(
                  onPressed: onLogIn,
                  style: FilledButton.styleFrom(
                    minimumSize: Size(0, compact ? 40 : 44),
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 11 : 17,
                    ),
                  ),
                  icon: const Icon(Icons.login_rounded, size: 17),
                  label: const Text('Sign in'),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onRegister, required this.onLogIn});
  final VoidCallback onRegister, onLogIn;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop = constraints.maxWidth >= 850;
      final headingSize = desktop
          ? (constraints.maxWidth >= 1100 ? 72.0 : 57.0)
          : 49.0;
      final intro = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.eco_outlined, size: 18, color: forest),
              const SizedBox(width: 7),
              Text('SMART WASTE SOLUTION', style: labelStyle(color: forest)),
            ],
          ),
          const SizedBox(height: 23),
          Text(
            'Cleaner streets.\nSmarter pickups.',
            style: titleStyle(headingSize),
          ),
          const SizedBox(height: 20),
          const SizedBox(
            width: 420,
            child: Text(
              'Pin a waste pickup, track the crew, and see what reaches the recycling facility.',
              style: TextStyle(fontSize: 18, height: 1.5, color: muted),
            ),
          ),
          const SizedBox(height: 26),
          Wrap(
            spacing: 11,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onRegister,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
                label: const Text('Create an account'),
              ),
              OutlinedButton(onPressed: onLogIn, child: const Text('Sign in')),
            ],
          ),
        ],
      );

      final image = SizedBox(
        height: desktop ? 458 : (constraints.maxWidth >= 550 ? 360 : 270),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                heroAsset,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [Color(0x88122b22), Colors.transparent],
                    stops: [0, .52],
                  ),
                ),
              ),
              Positioned(
                bottom: 18,
                left: 18,
                right: 18,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(13, 11, 16, 11),
                    decoration: BoxDecoration(
                      color: siteBackground,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const IconTile(Icons.local_shipping_outlined, size: 36),
                        const SizedBox(width: 10),
                        const Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Plastic bottles by the bus stop',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: ink,
                                ),
                              ),
                              Text(
                                'Sample pickup',
                                style: TextStyle(fontSize: 11, color: muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        const StagePill(Stage.assigned),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      return Padding(
        padding: EdgeInsets.only(
          top: desktop ? 50 : 38,
          bottom: desktop ? 57 : 37,
        ),
        child: desktop
            ? Row(
                children: [
                  Expanded(flex: 48, child: intro),
                  const SizedBox(width: 32),
                  Expanded(flex: 52, child: image),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [intro, const SizedBox(height: 28), image],
              ),
      );
    },
  );
}

class _WebAccountPage extends StatelessWidget {
  const _WebAccountPage({required this.store, required this.signUp});
  final FirebaseStore store;
  final bool signUp;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final form = LoginPage(store, initialSignUp: signUp);
      if (box.maxWidth < 850) {
        return ColoredBox(
          color: siteBackground,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 555),
              child: form,
            ),
          ),
        );
      }
      return Scaffold(
        backgroundColor: siteBackground,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 1040,
                  maxHeight: 740,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              heroAsset,
                              fit: BoxFit.cover,
                              alignment: Alignment.centerRight,
                            ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.center,
                                  colors: [
                                    Color(0xe3163027),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 24,
                              left: 24,
                              right: 24,
                              child: Text(
                                'From your street to the recycling facility.',
                                style: titleStyle(38, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 23),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: form,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _Workflow extends StatelessWidget {
  const _Workflow({required this.onRole});
  final ValueChanged<Role> onRole;

  static const roles = [
    (Role.citizen, 'Report waste', 'Send a photo and pin the pickup spot.'),
    (Role.admin, 'Assign a driver', 'Review new reports and schedule a crew.'),
    (
      Role.collector,
      'Collect the waste',
      'Open an assigned job and confirm pickup.',
    ),
    (
      Role.plant,
      'Record recycling',
      'Log the material and its weight at the facility.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 37),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('From report to recycling', style: titleStyle(34)),
        const SizedBox(height: 8),
        const Text(
          'Choose a step to try it with sample reports.',
          style: TextStyle(color: muted, fontSize: 15),
        ),
        const SizedBox(height: 21),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 12.0;
            final columns = constraints.maxWidth >= 870
                ? 4
                : constraints.maxWidth >= 470
                ? 2
                : 1;
            final cardWidth =
                (constraints.maxWidth - (columns - 1) * gap) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (role, heading, description) in roles)
                  SizedBox(
                    width: cardWidth,
                    child: _WorkflowCard(
                      role: role,
                      heading: heading,
                      description: description,
                      onTap: () => onRole(role),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 11),
        TextButton.icon(
          onPressed: () => onRole(Role.business),
          icon: const Icon(Icons.storefront_outlined, size: 19),
          label: const Text('Try a commercial pickup'),
        ),
      ],
    ),
  );
}

class _WorkflowCard extends StatelessWidget {
  const _WorkflowCard({
    required this.role,
    required this.heading,
    required this.description,
    required this.onTap,
  });
  final Role role;
  final String heading, description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconTile(roleIcon(role), size: 36),
                const Spacer(),
                const Icon(
                  Icons.arrow_outward_rounded,
                  size: 17,
                  color: forest,
                ),
              ],
            ),
            const SizedBox(height: 13),
            Text(heading, style: titleStyle(19)),
            const SizedBox(height: 5),
            Text(
              description,
              style: const TextStyle(fontSize: 13, color: muted, height: 1.35),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 24),
    child: Wrap(
      spacing: 17,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Brand(),
        Text(
          'Demo changes stay in this browser.',
          style: TextStyle(color: muted, fontSize: 13),
        ),
      ],
    ),
  );
}

class _DemoDialog extends StatelessWidget {
  const _DemoDialog({required this.store, required this.role});
  final DemoStore store;
  final Role? role;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 540;
    final overlay = Navigator.of(context);
    final pickerRoute = MaterialPageRoute<void>(
      builder: (_) => DemoRoles(store),
    );
    final selectedRole = role;
    final content = Column(
      children: [
        Container(
          padding: const EdgeInsets.only(left: 19, right: 6),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: line)),
          ),
          child: Row(
            children: [
              const Text(
                'ReVibe demo',
                style: TextStyle(color: muted, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton(
                onPressed: overlay.pop,
                tooltip: 'Close demo',
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: Navigator(
            onGenerateInitialRoutes: (_, _) => [
              pickerRoute,
              if (selectedRole != null)
                MaterialPageRoute<void>(
                  builder: (_) => Dashboard(
                    demoMembers.firstWhere(
                      (person) => person.role == selectedRole,
                    ),
                    store,
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    if (compact) return Dialog.fullscreen(child: content);
    return Dialog(
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SizedBox(width: 590, height: 790, child: content),
    );
  }
}
