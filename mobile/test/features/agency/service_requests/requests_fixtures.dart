import '../../../helpers/api_fixtures.dart';

const reportedId = '01a29e4b-7060-7062-b291-54f6adf04769';
const qualifiedId = '01a29e4b-7076-7365-a209-fb8ba21f20af';
const declinedId = '01a29e4b-707e-7031-b8c6-ec6ddc4faa1e';
const cancelledId = '01a29e4b-7085-70cc-baf1-131e599bec27';
const inProgressId = '01a29e4b-708c-73d4-b096-709917735dbc';
const completedId = '01a29e4b-7094-71c9-a5df-c23ece225d04';
const plumbingId = '01a29e4b-7006-7015-86c7-e7637bd80a6d';
const unitId = '01a29e4b-702d-70a7-8923-53f881377391';
const createdId = '01a29e4b-7119-71bc-bdc9-ea29ba9b4f3a';

final monday = DateTime(2026, 12, 21, 12);

Map<String, Object?> reqObject(String name) =>
    apiFixture('agency/service_requests/$name')! as Map<String, Object?>;
