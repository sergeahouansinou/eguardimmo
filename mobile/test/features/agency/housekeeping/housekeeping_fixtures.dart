import '../../../helpers/api_fixtures.dart';

const propertyId = '01a2b001-4d00-7e01-8d01-dd0000000001';
const pendingTaskId = '01a2b002-5e00-7f01-8e01-ee0000000001';
const inProgressTaskId = '01a2b002-5e00-7f02-8e02-ee0000000002';
const completedTaskId = '01a2b002-5e00-7f03-8e03-ee0000000003';
const inspectedTaskId = '01a2b002-5e00-7f04-8e04-ee0000000004';
const createdTaskId = '01a2b002-5e00-7f05-8e05-ee0000000005';
const firstItemId = '01a2b003-6f00-7a01-8f01-ff0000000001';
const selfUserId = '01a24d16-8716-731e-b6bc-b55bcc6e9470';
const colleagueUserId = '01a24d16-8716-7a22-9d33-b55bcc6e9471';

final monday = DateTime(2026, 12, 21, 12);

Map<String, Object?> hkObject(String name) =>
    apiFixture('agency/housekeeping/$name')! as Map<String, Object?>;

Map<String, Object?> hkData(String name) =>
    hkObject(name)['data']! as Map<String, Object?>;

List<Map<String, Object?>> hkList(String name) =>
    (hkObject(name)['data']! as List<Object?>).cast<Map<String, Object?>>();
