/// Reads values from the API safely, whatever type they arrive in.
library;

int? asInt(dynamic value) => value is num ? value.toInt() : int.tryParse('${value ?? ''}');

/// Laravel can send a decimal as a string and an exists() flag as 0 or 1.
num? asNum(dynamic value) => value is num ? value : num.tryParse('${value ?? ''}');

bool asBool(dynamic value) => value == true || value == 1 || value == '1';

String textOr(dynamic value, [String fallback = '—']) {
  final text = '${value ?? ''}'.trim();
  return text.isEmpty ? fallback : text;
}

/// What someone typed, or null when the field was left empty.
String? optionalText(String text) => text.trim().isEmpty ? null : text.trim();

List<Map<String, dynamic>> asMaps(dynamic value) =>
    value is List ? value.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];

List<String> asTexts(dynamic value) => value is List ? [for (final v in value) '$v'] : [];

/// An empty JSON object arrives as a list from PHP, so anything that is not a map is empty.
Map<String, dynamic> asMap(dynamic value) => value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

String relationName(dynamic relation, [String fallback = '—']) =>
    relation is Map ? textOr(relation['name'], fallback) : fallback;

/// The emails come from an address that mail services don't know, so they often take them for spam.
const spamHint = 'If it doesn’t arrive, they should look in their spam folder.';

/// What to say after adding someone, when the server emailed them a link to confirm their address.
String confirmationNote(Map<String, dynamic> person) => person['invited_at'] == null
    ? ''
    : ' We also emailed a link to confirm the address. After that, “Continue with Google” works too. $spamHint';

/// Someone who was emailed an invite but has not used their account yet.
bool isInvitePending(Map<String, dynamic> person) =>
    person['invited_at'] != null && person['email_verified_at'] == null;
