import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'model.dart';

abstract class ReportStore {
  Stream<List<WasteReport>> watch(Member member);
  Future<List<Member>> crews();
  Future<void> submit(Member member, Map<String, dynamic> draft);
  Future<void> update(Member member, WasteReport report, ReportAction action);
}

String ticketCode() {
  const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final random = Random.secure();
  return 'RV-${List.generate(6, (_) => letters[random.nextInt(letters.length)]).join()}';
}

class DemoStore implements ReportStore {
  DemoStore(this.preferences, this.reports);
  final SharedPreferences preferences;
  final Map<String, WasteReport> reports;
  final _changes = StreamController<void>.broadcast();

  static Future<DemoStore> open() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString('revibe.reports.v1');
    final data = raw == null
        ? _examples()
        : jsonDecode(raw) as Map<String, dynamic>;
    return DemoStore(
      preferences,
      data.map(
        (id, value) =>
            MapEntry(id, WasteReport(id, Map<String, dynamic>.from(value))),
      ),
    );
  }

  List<WasteReport> _visible(Member member) => reports.values
      .where(
        (report) => switch (member.role) {
          Role.admin => true,
          Role.collector => report.collector == member.id,
          Role.plant =>
            report.stage == Stage.collected || report.stage == Stage.recycled,
          _ => report.owner == member.id,
        },
      )
      .toList();

  @override
  Stream<List<WasteReport>> watch(Member member) async* {
    yield _visible(member);
    yield* _changes.stream.map((_) => _visible(member));
  }

  Future<void> _save(WasteReport report) async {
    final next = {...reports, report.id: report};
    final saved = await preferences.setString(
      'revibe.reports.v1',
      jsonEncode(next.map((id, report) => MapEntry(id, report.data))),
    );
    if (!saved) throw const WorkflowError('Unable to save to this device.');
    reports[report.id] = report;
    _changes.add(null);
  }

  @override
  Future<List<Member>> crews() async => [demoMembers[3]];

  @override
  Future<void> submit(Member member, Map<String, dynamic> draft) =>
      _save(WasteReport(draft['ticket'], draft));

  @override
  Future<void> update(
    Member member,
    WasteReport report,
    ReportAction action,
  ) async {
    final latest = reports[report.id]!;
    await _save(
      WasteReport(report.id, {
        ...latest.data,
        ...action.changes(member, latest),
      }),
    );
  }

  static Map<String, Map<String, dynamic>> _examples() {
    final now = DateTime.now();
    Map<String, dynamic> example(
      String ticket,
      String title,
      String type,
      String area,
      String notes, {
      int days = 0,
      bool paid = false,
    }) {
      return newReport(
        ticket: ticket,
        owner: paid ? 'business' : 'citizen',
        title: title,
        type: type,
        notes: notes,
        area: area,
        lat: 33.6949,
        lng: 73.0659,
        photo: 'asset:assets/hero.jpg',
        paid: paid,
        paymentRef: paid ? 'DEMO-24871' : '',
        created: now.subtract(Duration(days: days)).millisecondsSinceEpoch,
      );
    }

    final collected = now
        .subtract(const Duration(days: 1))
        .millisecondsSinceEpoch;
    final assigned = now
        .subtract(const Duration(days: 2))
        .millisecondsSinceEpoch;
    return {
      'RV-2416': example(
        'RV-2416',
        'Litter near the park gate',
        'Mixed waste',
        'F-9 Park, Islamabad',
        'Bottles and snack packets beside the south entrance.',
      ),
      'RV-2389': {
        ...example(
          'RV-2389',
          'Plastic bottles by the bus stop',
          'Plastic',
          'Blue Area, Islamabad',
          'Two sacks of bottles near the bus shelter.',
          days: 3,
        ),
        'stage': 'assigned',
        'collector': 'collector',
        'collectorName': 'Bilal Khan',
        'assignedAt': assigned,
        'assignedBy': 'admin',
      },
      'RV-2331': {
        ...example(
          'RV-2331',
          'Cardboard at the market',
          'Paper',
          'G-9 Market, Islamabad',
          'Flattened cardboard by the loading bay.',
          days: 4,
        ),
        'stage': 'collected',
        'collector': 'collector',
        'collectorName': 'Bilal Khan',
        'assignedAt': assigned,
        'assignedBy': 'admin',
        'collectedAt': collected,
      },
      'RV-2422': example(
        'RV-2422',
        'Office packaging pickup',
        'Paper',
        'Jinnah Avenue, Islamabad',
        'Five boxes of office paper and packaging.',
        paid: true,
      ),
    };
  }
}

class FirebaseStore implements ReportStore {
  FirebaseStore._(FirebaseApp app)
    : auth = FirebaseAuth.instanceFor(app: app),
      db = FirebaseFirestore.instanceFor(app: app);
  final FirebaseAuth auth;
  final FirebaseFirestore db;
  Future<FirebaseAuth>? _staffAuth;
  static const project = String.fromEnvironment('FIREBASE_PROJECT');
  static const host = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );
  static bool get isCloud => project.isNotEmpty;

  static Future<FirebaseStore> connect() async {
    final app = await Firebase.initializeApp(
      options: FirebaseOptions(
        projectId: isCloud ? project : 'demo-revibe',
        apiKey: isCloud
            ? const String.fromEnvironment('FIREBASE_API_KEY')
            : 'demo-api-key',
        appId: isCloud
            ? const String.fromEnvironment('FIREBASE_APP_ID')
            : '1:111111111111:android:1111111111111111111111',
        messagingSenderId: isCloud
            ? const String.fromEnvironment('FIREBASE_SENDER_ID')
            : '111111111111',
        authDomain: const bool.hasEnvironment('FIREBASE_AUTH_DOMAIN')
            ? const String.fromEnvironment('FIREBASE_AUTH_DOMAIN')
            : null,
      ),
    );
    final store = FirebaseStore._(app);
    if (!isCloud) {
      await store.auth.useAuthEmulator(host, 9099);
      store.db.useFirestoreEmulator(host, 8080);
    }
    return store;
  }

  CollectionReference<Map<String, dynamic>> get _reports =>
      db.collection('reports');
  CollectionReference<Map<String, dynamic>> get _members =>
      db.collection('members');

  Future<FirebaseAuth> _openStaffAuth() async {
    final app = await Firebase.initializeApp(
      name: 'revibe-staff-setup',
      options: auth.app.options,
    );
    final staff = FirebaseAuth.instanceFor(app: app);
    if (!isCloud) await staff.useAuthEmulator(host, 9099);
    return staff;
  }

  Stream<List<Member>> watchStaff() => _members
      .where('role', whereIn: ['collector', 'plant'])
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs.map((doc) => Member.read(doc.id, doc.data())).toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              ),
      );

  Future<void> createStaff({
    required Member administrator,
    required String name,
    required String email,
    required String password,
    required Role role,
  }) async {
    if (auth.currentUser?.uid != administrator.id ||
        administrator.role != Role.admin ||
        (role != Role.collector && role != Role.plant)) {
      throw const WorkflowError(
        'Only an administrator can create staff accounts.',
      );
    }
    final provisioner = await (_staffAuth ??= _openStaffAuth());
    try {
      UserCredential result;
      try {
        result = await provisioner.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (error) {
        if (error.code != 'email-already-in-use') rethrow;
        // Resume a setup that reached Authentication but did not finish the profile write.
        try {
          result = await provisioner.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
        } on FirebaseAuthException catch (signInError) {
          if ([
            'invalid-credential',
            'wrong-password',
            'user-not-found',
          ].contains(signInError.code)) {
            throw error;
          }
          rethrow;
        }
      }
      final user = result.user!;
      await db.runTransaction((transaction) async {
        final ref = _members.doc(user.uid);
        final existing = (await transaction.get(ref)).data();
        if (existing != null) {
          if (existing['createdBy'] == administrator.id &&
              existing['role'] == role.name &&
              existing['name'] == name &&
              existing['email'] == user.email) {
            return;
          }
          throw const WorkflowError('This email already has a ReVibe profile.');
        }
        transaction.set(ref, {
          ...Member(user.uid, name, user.email!, role).toMap(),
          'createdBy': administrator.id,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
    } finally {
      await provisioner.signOut();
    }
  }

  Future<Member> signIn(
    String email,
    String password, {
    String? name,
    Role? role,
  }) async {
    if (name != null && role != Role.citizen && role != Role.business) {
      throw const WorkflowError(
        'Public registration is for citizens and commercial customers.',
      );
    }
    final result = name == null
        ? await auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          )
        : await auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
    final user = result.user!;
    try {
      if (name != null) {
        final member = Member(user.uid, name, user.email!, role!);
        await _members.doc(user.uid).set(member.toMap());
        return member;
      }
      final record = await _members
          .doc(user.uid)
          .get(const GetOptions(source: Source.server));
      if (record.data() == null) {
        throw const WorkflowError(
          'This account has no ReVibe profile. Contact the project administrator.',
        );
      }
      return Member.read(user.uid, record.data()!);
    } catch (_) {
      if (name != null) {
        try {
          await user.delete();
        } on FirebaseAuthException {
          // Preserve the original profile creation error.
        }
      }
      await auth.signOut();
      rethrow;
    }
  }

  @override
  Stream<List<WasteReport>> watch(Member member) {
    final query = switch (member.role) {
      Role.admin => _reports,
      Role.collector => _reports.where('collector', isEqualTo: member.id),
      Role.plant => _reports.where('stage', whereIn: ['collected', 'recycled']),
      _ => _reports.where('owner', isEqualTo: member.id),
    };
    return query.snapshots().map(
      (snapshot) =>
          snapshot.docs.map((doc) => WasteReport(doc.id, doc.data())).toList(),
    );
  }

  @override
  Future<List<Member>> crews() async =>
      (await _members.where('role', isEqualTo: 'collector').get()).docs
          .map((doc) => Member.read(doc.id, doc.data()))
          .toList();

  @override
  Future<void> submit(Member member, Map<String, dynamic> draft) =>
      _reports.doc().set(draft);

  @override
  Future<void> update(Member member, WasteReport report, ReportAction action) =>
      db.runTransaction((transaction) async {
        final ref = _reports.doc(report.id);
        final snapshot = await transaction.get(ref);
        if (!snapshot.exists) {
          throw const WorkflowError('This report is no longer available.');
        }
        transaction.update(
          ref,
          action.changes(member, WasteReport(report.id, snapshot.data()!)),
        );
      });
}
