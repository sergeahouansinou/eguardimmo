import '../../../helpers/api_fixtures.dart';

const eventId = '01a29877-4db0-70c8-96e1-754286bd6a39';
const allDayEventId = '01a29877-50a6-712b-81b9-3a62f0c615c6';
const taskId = '01a29877-5388-71b3-bfa2-feea986c5fba';
const selfUserId = '01a24d16-8716-731e-b6bc-b55bcc6e9470';
const colleagueUserId = '01a24d16-8716-7a22-9d33-b55bcc6e9471';

final monday = DateTime(2026, 12, 21, 12);

Map<String, Object?> fixtureData(String name) =>
    apiFixture('agency/planning/$name')! as Map<String, Object?>;
