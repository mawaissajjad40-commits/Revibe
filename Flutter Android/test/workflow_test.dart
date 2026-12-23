import 'package:flutter_test/flutter_test.dart';
import 'package:revibe/model.dart';

WasteReport report({
  bool paid = false,
  bool verified = false,
  Stage stage = Stage.submitted,
}) {
  return WasteReport('fixture', {
    'paid': paid,
    'verified': verified,
    'stage': stage.name,
    'collector': 'collector',
  });
}

void main() {
  final admin = demoMembers[2];
  final collector = demoMembers[3];
  final plant = demoMembers[4];

  test('manual verification gates paid assignment only', () {
    final assign = ReportAction(ActionKind.assign, crew: collector);
    expect(assign.changes(admin, report())['stage'], 'assigned');
    expect(
      () => assign.changes(admin, report(paid: true)),
      throwsA(isA<WorkflowError>()),
    );
    expect(
      const ReportAction(ActionKind.verify)
          .changes(admin, report(paid: true))['verified'],
      true,
    );
    expect(
      assign.changes(admin, report(paid: true, verified: true))['collector'],
      'collector',
    );
  });

  test('only the assigned collector may complete a pickup', () {
    const action = ReportAction(ActionKind.collect);
    expect(
      action.changes(collector, report(stage: Stage.assigned))['stage'],
      'collected',
    );
    expect(
      () => action.changes(admin, report(stage: Stage.assigned)),
      throwsA(isA<WorkflowError>()),
    );
  });

  test('facility processing requires collection and positive weight', () {
    const good = ReportAction(
      ActionKind.process,
      material: 'Paper',
      kg: 8.5,
      destination: 'Sorting line',
    );
    const bad = ReportAction(
      ActionKind.process,
      material: 'Paper',
      kg: -1,
      destination: 'Sorting line',
    );
    expect(good.changes(plant, report(stage: Stage.collected))['kg'], 8.5);
    expect(
      () => good.changes(plant, report(stage: Stage.assigned)),
      throwsA(isA<WorkflowError>()),
    );
    expect(
      () => bad.changes(plant, report(stage: Stage.collected)),
      throwsA(isA<WorkflowError>()),
    );
  });
}
