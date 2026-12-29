library;

const String appointmentIdMark = '@';

const String _inbox = 'inbox|';
const String _answered = 'answered|';

String appointmentItemKey(String circleId, String appointmentId) =>
    '$circleId|appointment|$appointmentId';

String inboxItemKey(String id) => '$_inbox$id';

String answeredItemKey(String id) => '$_answered$id';

bool isAnsweredItem(String? key) => key?.startsWith(_answered) ?? false;

String? itemCircleId(String? key) =>
    key == null || key.startsWith(_inbox) || key.startsWith(_answered)
    ? null
    : key.split('|').first;
