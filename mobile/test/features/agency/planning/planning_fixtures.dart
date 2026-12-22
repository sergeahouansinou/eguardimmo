import '../../../helpers/api_fixtures.dart';

const eventId = '01a29877-4db0-70c8-96e1-754286bd6a39';
const allDayEventId = '01a29877-50a6-712b-81b9-3a62f0c615c6';
const taskId = '01a29877-5388-71b3-bfa2-feea986c5fba';
const overdueTaskId = '01a29878-aacd-72b2-83fd-3130e27694c2';
const doneTaskId = '01a29878-ae31-73f7-9b52-1f5cb2239526';
const cancelledTaskId = '01a29878-b6a3-710c-84e4-192f823b9a6b';
const serviceId = '01a2a001-1a00-7b01-8a01-aa0000000001';
const draftServiceId = '01a2a001-1a00-7b02-8a02-aa0000000002';
const assignmentId = '01a2a002-2b00-7c01-8b01-bb0000000001';
const unavailabilityId = '01a2a003-3c00-7d01-8c01-cc0000000001';
const approvedUnavailabilityId = '01a2a003-3c00-7d02-8c02-cc0000000002';
const selfUserId = '01a24d16-8716-731e-b6bc-b55bcc6e9470';
const colleagueUserId = '01a24d16-8716-7a22-9d33-b55bcc6e9471';

final monday = DateTime(2026, 12, 21, 12);

Map<String, Object?> fixtureData(String name) =>
    apiFixture('agency/planning/$name')! as Map<String, Object?>;
