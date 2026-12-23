import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'model.dart';
import 'store.dart';
import 'pages.dart';

const ink = Color(0xff142c24);
const muted = Color(0xff54695d);
const forest = Color(0xff174735);
const lime = Color(0xffdbf478);
const paper = Color(0xfff6f8ef);
const line = Color(0xffdce6d8);
const heroAsset = 'assets/hero.jpg';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RevibeApp());
}

class RevibeApp extends StatelessWidget {
  const RevibeApp({super.key, this.home = const Entry()});
  final Widget home;
  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: forest,
        primary: forest,
        surface: paper,
      ),
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        scrolledUnderElevation: 0,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 51),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: line),
          minimumSize: const Size(0, 49),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
    return MaterialApp(
      title: 'ReVibe',
      theme: theme,
      debugShowCheckedModeBanner: false,
      home: home,
    );
  }
}

Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) {
          if (!kIsWeb) return page;
          return ColoredBox(
            color: const Color(0xffe7eee2),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: SizedBox.expand(child: page),
              ),
            ),
          );
        },
      ),
    );

String errorMessage(Object error) => switch (error) {
  WorkflowError() => error.message,
  FirebaseAuthException(
    code: 'invalid-credential' || 'wrong-password' || 'user-not-found',
  ) =>
    'Check your email and password.',
  FirebaseAuthException(code: 'email-already-in-use') =>
    'An account already uses this email.',
  FirebaseAuthException(code: 'invalid-email') =>
    'Enter a valid email address.',
  FirebaseAuthException(code: 'weak-password') =>
    'Choose a stronger password with at least 8 characters.',
  FirebaseException(code: 'permission-denied') =>
    'Your account does not have access to this action.',
  FirebaseException(code: 'unavailable' || 'network-request-failed') =>
    'Cannot reach Firebase. Check the connection and try again.',
  _ => 'Something went wrong. Please try again.',
};

void toast(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

class Mark extends StatelessWidget {
  const Mark({super.key, this.size = 36, this.dark = false});
  final double size;
  final bool dark;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: dark ? forest : lime,
      borderRadius: BorderRadius.circular(size * .31),
    ),
    child: Icon(
      Icons.recycling_rounded,
      size: size * .62,
      color: dark ? lime : forest,
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Mark(),
      const SizedBox(width: 9),
      Text('ReVibe', style: titleStyle(26)),
    ],
  );
}

TextStyle titleStyle(double size, {Color color = ink}) => TextStyle(
  fontSize: size,
  height: 1.1,
  letterSpacing: -size * .038,
  fontWeight: FontWeight.w800,
  color: color,
);

TextStyle labelStyle({Color color = muted}) => TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.3,
  color: color,
);

class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = Colors.white,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}

class Pill extends StatelessWidget {
  const Pill(this.text, this.color, this.background, {super.key});
  final String text;
  final Color color, background;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
    ),
  );
}

class StagePill extends StatelessWidget {
  const StagePill(this.stage, {super.key});
  final Stage stage;
  @override
  Widget build(BuildContext context) {
    final (color, background) = switch (stage) {
      Stage.submitted => (const Color(0xff6b4613), const Color(0xffffefcd)),
      Stage.assigned => (const Color(0xff2c4b83), const Color(0xffe5edff)),
      Stage.collected => (const Color(0xff136356), const Color(0xffdef4ed)),
      Stage.recycled => (forest, const Color(0xffe6f4cc)),
    };
    return Pill(stage.label, color, background);
  }
}

IconData roleIcon(Role role) => switch (role) {
  Role.citizen => Icons.eco_outlined,
  Role.business => Icons.storefront_outlined,
  Role.admin => Icons.dashboard_customize_outlined,
  Role.collector => Icons.local_shipping_outlined,
  Role.plant => Icons.recycling_rounded,
};

IconData wasteIcon(String type) => switch (type) {
  'Paper' => Icons.description_outlined,
  'Plastic' => Icons.water_drop_outlined,
  'Organic' => Icons.compost_rounded,
  'Glass' => Icons.wine_bar_outlined,
  'Metal' => Icons.devices_other_outlined,
  'E-waste' => Icons.memory_rounded,
  _ => Icons.delete_outline_rounded,
};

class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.size = 43});
  final IconData icon;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xffe9f1e0),
      borderRadius: BorderRadius.circular(size * .30),
    ),
    child: Icon(icon, color: forest, size: size * .54),
  );
}

Widget reportPhoto(String photo, {BoxFit fit = BoxFit.cover}) {
  if (photo.startsWith('asset:')) {
    return Image.asset(photo.substring(6), fit: fit);
  }
  try {
    return Image.memory(
      base64Decode(photo),
      fit: fit,
      errorBuilder: (_, _, _) =>
          const Center(child: Icon(Icons.broken_image_outlined)),
    );
  } on FormatException {
    return const Center(child: Icon(Icons.broken_image_outlined));
  }
}

class Entry extends StatefulWidget {
  const Entry({super.key});
  @override
  State<Entry> createState() => _EntryState();
}

class _EntryState extends State<Entry> {
  late final Future<DemoStore> demo = DemoStore.open();
  Future<FirebaseStore>? firebase;

  Future<void> firebaseLogin() async {
    try {
      final store = await (firebase ??= FirebaseStore.connect());
      if (mounted) await openPage(context, LoginPage(store));
    } catch (error) {
      firebase = null;
      if (mounted) toast(context, errorMessage(error));
    }
  }

  Future<void> explore() async {
    final store = await demo;
    if (mounted) await openPage(context, DemoRoles(store));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(23, 20, 23, 20),
            children: [
              const Align(alignment: Alignment.centerLeft, child: Brand()),
              const SizedBox(height: 24),
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: AspectRatio(
                  aspectRatio: 1.18,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(heroAsset, fit: BoxFit.cover),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xbf102a1e)],
                            stops: [.38, 1],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        bottom: 20,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.place_outlined,
                              color: lime,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'SMART WASTE SOLUTION',
                              style: labelStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 23),
              Text('Cleaner places.\nBetter habits.', style: titleStyle(45)),
              const SizedBox(height: 11),
              const Text(
                'Report waste, follow its collection, and see where it gets recycled.',
                style: TextStyle(fontSize: 15, color: muted, height: 1.4),
              ),
              const SizedBox(height: 22),
              if (FirebaseStore.isCloud)
                FilledButton.icon(
                  onPressed: firebaseLogin,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Sign in or create account'),
                )
              else ...[
                FilledButton.icon(
                  onPressed: explore,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Explore the demo'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: firebaseLogin,
                  child: const Text('Sign in with Firebase'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class DemoRoles extends StatelessWidget {
  const DemoRoles(this.store, {super.key});
  final DemoStore store;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Brand()),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
      children: [
        Text('Choose a demo role', style: titleStyle(34)),
        const SizedBox(height: 8),
        const Text(
          'Changes stay on this device. Switch roles to follow the same report.',
          style: TextStyle(color: muted, height: 1.4),
        ),
        const SizedBox(height: 20),
        for (final member in demoMembers)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Surface(
              padding: EdgeInsets.zero,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                leading: IconTile(roleIcon(member.role)),
                title: Text(
                  member.role.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                subtitle: Text(
                  member.role.description,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: forest,
                ),
                onTap: () => openPage(context, Dashboard(member, store)),
              ),
            ),
          ),
      ],
    ),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage(this.store, {super.key, this.initialSignUp = false});
  final FirebaseStore store;
  final bool initialSignUp;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final key = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  late bool signup = widget.initialSignUp;
  bool busy = false, showPassword = false;
  Role role = Role.citizen;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !key.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      final member = await widget.store.signIn(
        email.text.trim(),
        password.text,
        name: signup ? name.text.trim() : null,
        role: signup ? role : null,
      );
      if (!mounted) {
        await widget.store.auth.signOut();
        return;
      }
      password.clear();
      setState(() => busy = false);
      await openPage(context, Dashboard(member, widget.store));
      await widget.store.auth.signOut();
    } catch (error) {
      if (mounted) toast(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Brand()),
    body: Form(
      key: key,
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          if (!kIsWeb) ...[
            Text(
              FirebaseStore.isCloud
                  ? 'FIREBASE CLOUD'
                  : 'FIREBASE LOCAL EMULATOR',
              style: labelStyle(),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            signup ? 'Create an account' : 'Welcome back',
            style: titleStyle(40),
          ),
          const SizedBox(height: 10),
          Text(
            signup
                ? 'Choose an account type and start reporting waste.'
                : 'Sign in to your ReVibe workspace.',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 24),
          if (signup) ...[
            TextFormField(
              controller: name,
              enabled: !busy,
              maxLength: 60,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(labelText: 'Full name'),
              textCapitalization: TextCapitalization.words,
              validator: (s) =>
                  (s ?? '').trim().length < 2 ? 'Enter your name.' : null,
            ),
            const SizedBox(height: 8),
          ],
          TextFormField(
            controller: email,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Email address',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: (s) =>
                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s?.trim() ?? '')
                ? null
                : 'Enter a valid email address.',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: password,
            enabled: !busy,
            obscureText: !showPassword,
            enableSuggestions: false,
            autocorrect: false,
            autofillHints: [
              signup ? AutofillHints.newPassword : AutofillHints.password,
            ],
            onFieldSubmitted: (_) {
              if (!signup) submit();
            },
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                onPressed: () => setState(() => showPassword = !showPassword),
                tooltip: showPassword ? 'Hide password' : 'Show password',
                icon: Icon(
                  showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ),
            validator: (s) {
              if (s == null || s.isEmpty) return 'Enter your password.';
              if (signup && s.length < 8) return 'Enter at least 8 characters.';
              return null;
            },
          ),
          if (signup) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<Role>(
              initialValue: role,
              decoration: const InputDecoration(labelText: 'Account type'),
              items: [
                for (final option in [Role.citizen, Role.business])
                  DropdownMenuItem(value: option, child: Text(option.label)),
              ],
              onChanged: busy ? null : (value) => setState(() => role = value!),
            ),
            const SizedBox(height: 8),
            const Text(
              'Staff accounts are provisioned by the project administrator.',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 21),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(
              busy
                  ? 'Connecting…'
                  : signup
                  ? 'Create account'
                  : 'Sign in',
            ),
          ),
          TextButton(
            onPressed: busy ? null : () => setState(() => signup = !signup),
            child: Text(
              signup
                  ? 'Already have an account? Sign in'
                  : 'New to ReVibe? Create an account',
            ),
          ),
        ],
      ),
    ),
  );
}
