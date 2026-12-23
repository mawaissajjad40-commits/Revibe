enum Role {
  citizen('Citizen', 'Report public or household waste'),
  business('Commercial', 'Book a paid waste pickup'),
  admin('Administrator', 'Review reports and assign crews'),
  collector('Driver', 'Manage assigned pickups'),
  plant('Plant manager', 'Log material at the facility');

  const Role(this.label, this.description);
  final String label;
  final String description;
}

enum Stage {
  submitted('Submitted'),
  assigned('Assigned'),
  collected('Collected'),
  recycled('Processed');

  const Stage(this.label);
  final String label;
}

class Member {
  const Member(this.id, this.name, this.email, this.role);
  final String id, name, email;
  final Role role;

  factory Member.read(String id, Map<String, dynamic> map) =>
      Member(id, map['name'], map['email'], Role.values.byName(map['role']));
  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'role': role.name,
  };
}

class WasteReport {
  WasteReport(this.id, Map<String, dynamic> data)
    : data = Map.unmodifiable(data);
  final String id;
  final Map<String, dynamic> data;

  String get title => data['title'];
  String get type => data['type'];
  String get notes => data['notes'];
  String get owner => data['owner'];
  String get area => data['area'];
  String get shortId => data['ticket'];
  String get photo => data['photo'];
  String get collector => data['collector'] ?? '';
  String get collectorName => data['collectorName'] ?? '';
  String get paymentRef => data['paymentRef'] ?? '';
  String get material => data['material'] ?? '';
  String get destination => data['destination'] ?? '';
  double get kg => (data['kg'] as num?)?.toDouble() ?? 0;
  bool get paid => data['paid'];
  bool get verified => data['verified'] == true;
  Stage get stage => Stage.values.byName(data['stage']);
  double get lat => (data['lat'] as num).toDouble();
  double get lng => (data['lng'] as num).toDouble();
  DateTime get date => DateTime.fromMillisecondsSinceEpoch(data['created']);
}

const wasteTypes = [
  'Mixed waste',
  'Plastic',
  'Paper',
  'Glass',
  'Metal',
  'Organic',
  'E-waste',
];
const plantMaterials = [
  'Plastic',
  'Paper',
  'Glass',
  'Metal',
  'Organic',
  'E-waste',
  'Residual waste',
];
const commercialFee = 1500;
const demoMembers = [
  Member('citizen', 'Areeba Malik', 'citizen@revibe.demo', Role.citizen),
  Member('business', 'Hassan Ali', 'commercial@revibe.demo', Role.business),
  Member('admin', 'Sara Ahmed', 'admin@revibe.demo', Role.admin),
  Member('collector', 'Bilal Khan', 'collector@revibe.demo', Role.collector),
  Member('plant', 'Noor Fatima', 'plant@revibe.demo', Role.plant),
];

Map<String, dynamic> newReport({
  required String ticket,
  required String owner,
  required String title,
  required String type,
  required String notes,
  required String area,
  required double lat,
  required double lng,
  required String photo,
  required bool paid,
  required String paymentRef,
  required int created,
}) => {
  'ticket': ticket,
  'owner': owner,
  'title': title,
  'type': type,
  'notes': notes,
  'area': area,
  'lat': lat,
  'lng': lng,
  'photo': photo,
  'paid': paid,
  'paymentRef': paymentRef,
  'created': created,
  'stage': 'submitted',
  'verified': false,
};

class WorkflowError implements Exception {
  const WorkflowError(this.message);
  final String message;
}

enum ActionKind { verify, assign, collect, process }

class ReportAction {
  const ReportAction(
    this.kind, {
    this.crew,
    this.material = '',
    this.kg = 0,
    this.destination = '',
  });
  final ActionKind kind;
  final Member? crew;
  final String material, destination;
  final double kg;

  Map<String, dynamic> changes(Member actor, WasteReport report) {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    if (kind == ActionKind.verify &&
        actor.role == Role.admin &&
        report.stage == Stage.submitted &&
        report.paid &&
        !report.verified) {
      return {'verified': true, 'verifiedAt': stamp, 'verifiedBy': actor.id};
    }
    if (kind == ActionKind.assign &&
        actor.role == Role.admin &&
        report.stage == Stage.submitted &&
        (!report.paid || report.verified) &&
        crew?.role == Role.collector) {
      return {
        'stage': 'assigned',
        'collector': crew!.id,
        'collectorName': crew!.name,
        'assignedAt': stamp,
        'assignedBy': actor.id,
      };
    }
    if (kind == ActionKind.collect &&
        actor.role == Role.collector &&
        report.stage == Stage.assigned &&
        report.collector == actor.id) {
      return {'stage': 'collected', 'collectedAt': stamp};
    }
    if (kind == ActionKind.process &&
        actor.role == Role.plant &&
        report.stage == Stage.collected &&
        plantMaterials.contains(material) &&
        kg.isFinite &&
        kg > 0 &&
        kg <= 100000 &&
        destination.trim().isNotEmpty) {
      return {
        'stage': 'recycled',
        'material': material,
        'kg': kg,
        'destination': destination.trim(),
        'processedBy': actor.id,
        'processedAt': stamp,
      };
    }
    throw const WorkflowError(
      'This action is no longer available. Refresh the report and try again.',
    );
  }
}
