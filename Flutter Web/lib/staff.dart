import 'package:material_ui/material_ui.dart';

import 'main.dart';
import 'model.dart';
import 'store.dart';

class StaffAccountsPage extends StatefulWidget {
  const StaffAccountsPage(this.administrator, this.store, {super.key});
  final Member administrator;
  final FirebaseStore store;

  @override
  State<StaffAccountsPage> createState() => _StaffAccountsPageState();
}

class _StaffAccountsPageState extends State<StaffAccountsPage> {
  late final Stream<List<Member>> staff = widget.store.watchStaff();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Staff accounts', style: titleStyle(23))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Manage staff access', style: titleStyle(31)),
        const SizedBox(height: 8),
        const Text(
          'Create a login for a driver or plant manager. Their role controls what they can see and do in ReVibe.',
          style: TextStyle(color: muted, height: 1.4),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () =>
              openPage(context, _StaffForm(widget.administrator, widget.store)),
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Create staff account'),
        ),
        const SizedBox(height: 23),
        Text('Staff directory', style: titleStyle(23)),
        const SizedBox(height: 9),
        StreamBuilder<List<Member>>(
          stream: staff,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                errorMessage(snapshot.error!),
                style: const TextStyle(color: muted),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final people = snapshot.data!;
            if (people.isEmpty) {
              return const Surface(child: Text('No staff accounts yet.'));
            }
            return Column(
              children: [
                for (final person in people)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Surface(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: IconTile(roleIcon(person.role)),
                        title: Text(
                          person.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${person.role.label} \n${person.email}',
                        ),
                        isThreeLine: true,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _StaffForm extends StatefulWidget {
  const _StaffForm(this.administrator, this.store);
  final Member administrator;
  final FirebaseStore store;

  @override
  State<_StaffForm> createState() => _StaffFormState();
}

class _StaffFormState extends State<_StaffForm> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  Role role = Role.collector;
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      await widget.store.createStaff(
        administrator: widget.administrator,
        name: name.text.trim(),
        email: email.text.trim().toLowerCase(),
        password: password.text,
        role: role,
      );
      if (!mounted) return;
      password.clear();
      toast(context, '${role.label} account is ready.');
      Navigator.pop(context);
    } catch (error) {
      if (mounted) toast(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: Text('New staff account', style: titleStyle(23))),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Set up a staff login', style: titleStyle(31)),
            const SizedBox(height: 8),
            const Text(
              'Choose the staff role and set their first password.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<Role>(
              initialValue: role,
              decoration: const InputDecoration(labelText: 'Staff role'),
              items: [
                for (final option in [Role.collector, Role.plant])
                  DropdownMenuItem(value: option, child: Text(option.label)),
              ],
              onChanged: busy ? null : (value) => setState(() => role = value!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: name,
              enabled: !busy,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (value) => (value ?? '').trim().length < 2
                  ? 'Enter the staff member’s name.'
                  : null,
            ),
            TextFormField(
              controller: email,
              enabled: !busy,
              maxLength: 254,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Email address'),
              validator: (value) =>
                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                      .hasMatch((value ?? '').trim())
                  ? null
                  : 'Enter a valid email address.',
            ),
            TextFormField(
              controller: password,
              enabled: !busy,
              obscureText: true,
              maxLength: 128,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Initial password'),
              validator: (value) => (value ?? '').length < 12
                  ? 'Use at least 12 characters.'
                  : null,
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: busy ? null : save,
              child: Text(busy ? 'Creating account…' : 'Create account'),
            ),
          ],
        ),
      ),
    ),
  );
}
