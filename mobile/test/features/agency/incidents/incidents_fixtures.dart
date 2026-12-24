import '../../../helpers/api_fixtures.dart';

const pendingIncidentId = '01a29e43-94ab-70d4-9cef-f114ddafc3ea';
const resolvedIncidentId = '01a29e43-94ac-7295-a0bf-7addca89d4a0';
const createdIncidentId = '01a29e43-94c4-71b8-b222-8a0bda06c2bc';
const firstElementId = '01a29e43-94fa-7121-a4d6-97fec289ba47';
const lotId = '01a29e43-94a8-7344-98b1-a5f90c8e3d63';
const firstTaskId = '01a29e43-94ca-72e4-bc0c-972f98becd89';

final monday = DateTime(2026, 12, 21, 12);

Map<String, Object?> incObject(String name) =>
    apiFixture('agency/incidents/$name')! as Map<String, Object?>;

List<Map<String, Object?>> incList(String name) =>
    (incObject(name)['data']! as List<Object?>).cast<Map<String, Object?>>();
