import 'api.dart';

// ── Reading JSON ─────────────────────────────────────────────────────────────

int? asInt(Object? value) => value is num ? value.toInt() : int.tryParse('${value ?? ''}');

/// Laravel can send a decimal as a string and an exists() flag as 0 or 1.
num? asNum(Object? value) => value is num ? value : num.tryParse('${value ?? ''}');

bool asBool(Object? value) => value == true || value == 1 || value == '1';

String textOr(Object? value, [String fallback = '']) {
  final text = '${value ?? ''}'.trim();
  return text.isEmpty ? fallback : text;
}

/// An empty JSON object arrives as a list from PHP, so anything that is not a map is empty.
Json asMap(Object? value) => value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

List<Json> asMaps(Object? value) => value is List ? value.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];

// ── Showing it ───────────────────────────────────────────────────────────────

String plural(int count, String one, [String? many]) => '$count ${count == 1 ? one : many ?? '${one}s'}';

String numberText(Object? value) {
  final n = asNum(value);
  if (n == null) return '–';
  return n == n.roundToDouble() ? '${n.toInt()}' : n.toStringAsFixed(1);
}

/// The parts that aren't empty, such as "Lab 402 · 24 students".
String joinText(Iterable<Object?> parts, [String separator = ' · ']) =>
    parts.map((p) => textOr(p)).where((p) => p.isNotEmpty).join(separator);

/// Whether what was typed in a search field is in one of these [texts].
bool matches(String search, Iterable<Object?> texts) =>
    joinText(texts, ' ').toLowerCase().contains(search.trim().toLowerCase());

/// "46/50".
String scoreText(Object? score, Object? points) => '${numberText(score)}/${numberText(points)}';

String percentText(Object? value) => asNum(value) == null ? '–' : '${numberText(value)}%';

String initials(Object? name) {
  final parts = '${name ?? ''}'.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return (parts.length == 1 ? parts.first.substring(0, 1) : parts.first[0] + parts.last[0]).toUpperCase();
}

const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

DateTime? parseTime(Object? value) => DateTime.tryParse('${value ?? ''}')?.toLocal();

String isoDate(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

String dayText(DateTime d) => '${weekdays[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';

/// "08:00 AM", the way the API stores class and event times.
String clockText(int hour, int minute) =>
    '${'${hour % 12 == 0 ? 12 : hour % 12}'.padLeft(2, '0')}:${'$minute'.padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';

/// Minutes after midnight for a time such as "08:00 AM", or null.
int? clockMinutes(Object? text) {
  final match = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*([AaPp])?').firstMatch('${text ?? ''}');
  if (match == null) return null;
  var hour = int.parse(match[1]!);
  if (match[3] != null) hour = hour % 12 + (match[3]!.toUpperCase() == 'P' ? 12 : 0);
  return hour * 60 + int.parse(match[2]!);
}

String timeRange(Object? start, Object? end) => joinText([start, end], ' – ');

bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// "Today, 11:59 PM", "Tomorrow, …" or "Fri, Nov 13, …".
String momentText(DateTime at) {
  final now = DateTime.now();
  final day = isSameDay(at, now)
      ? 'Today'
      : isSameDay(at, DateTime(now.year, now.month, now.day + 1))
          ? 'Tomorrow'
          : isSameDay(at, DateTime(now.year, now.month, now.day - 1))
              ? 'Yesterday'
              : dayText(at);
  return '$day, ${clockText(at.hour, at.minute)}';
}

String dueText(Object? dueAt) {
  final due = parseTime(dueAt);
  return due == null ? 'No due date' : 'Due ${midSentence(momentText(due))}';
}

/// "Today" and the like in lower case, for use inside a sentence. Names of days and months keep theirs.
String midSentence(String text) =>
    text.replaceFirstMapped(RegExp('^(Today|Tomorrow|Yesterday|Just now)'), (m) => m[0]!.toLowerCase());

String agoText(Object? value) {
  final at = parseTime(value);
  if (at == null) return '';
  final passed = DateTime.now().difference(at);
  if (passed.inMinutes < 1) return 'Just now';
  if (passed.inMinutes < 60) return '${passed.inMinutes} min ago';
  if (passed.inHours < 24) return '${passed.inHours} h ago';
  if (passed.inDays < 7) return plural(passed.inDays, 'day ago', 'days ago');
  return '${months[at.month - 1]} ${at.day}';
}

// ── School rules shared by several screens ───────────────────────────────────

/// "ABC-123": easier to read out loud. The API accepts it with or without the dash.
String codeText(Object? code) {
  final text = textOr(code);
  return text.length == 6 ? '${text.substring(0, 3)}-${text.substring(3)}' : text;
}

/// Students added without an email get a stand-in address that nobody should see.
String ownEmail(Json? user) {
  final email = textOr(user?['email']);
  return email.endsWith('.invalid') ? '' : email;
}

/// The student's own submission, which the API sends as a list of at most one.
Json? ownSubmission(Json assignment) => asMaps(assignment['submissions']).firstOrNull;

/// "Due today, …", or how long it is overdue for its student.
String workDueText(Json assignment) => workStatus(assignment) == 'missing'
    ? 'Overdue · was ${dueText(assignment['due_at']).replaceFirst('Due', 'due')}'
    : dueText(assignment['due_at']);

/// How an assignment looks to its student: graded, turned_in, late, missing or to_do.
String workStatus(Json assignment) {
  final submission = ownSubmission(assignment);
  if (submission != null) return textOr(submission['status'], 'turned_in');
  final due = parseTime(assignment['due_at']);
  return due != null && due.isBefore(DateTime.now()) ? 'missing' : 'to_do';
}

/// Whether the class meets on [day], from its repeat days ("Mon", "Wednesday", …).
bool meetsOn(Json schoolClass, DateTime day) {
  final days = schoolClass['repeat_days'];
  return days is List && days.any((d) => '$d'.toLowerCase().startsWith(weekdays[day.weekday - 1].toLowerCase()));
}

/// "Mon, Wed", from its repeat days.
String daysText(Json schoolClass) {
  final days = schoolClass['repeat_days'];
  if (days is! List) return '';
  return days.length == 7 ? 'Every day' : days.join(', ');
}

/// "Mon, Wed · 08:00 AM – 09:30 AM".
String scheduleText(Json schoolClass) =>
    joinText([daysText(schoolClass), timeRange(schoolClass['starts_at'], schoolClass['ends_at'])]);

/// The classes in the order of the day. Those without a time come last.
List<Json> byStartTime(Object? classes) {
  int start(Json c) => clockMinutes(c['starts_at']) ?? 24 * 60;
  return asMaps(classes)..sort((a, b) => start(a).compareTo(start(b)));
}

/// The Appearance slider goes from 0 (small) through 0.5 (default) to 1 (large).
double textScaleFor(num? choice) => 0.85 + 0.3 * (choice ?? 0.5);
