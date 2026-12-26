/// How numbers, dates and names from the API are written on a page.
library;

import 'package:material_ui/material_ui.dart' show DayPeriod, TimeOfDay;

import 'json.dart';

const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String formatCurrency(num amount) {
  final isNegative = amount < 0;
  final rounded = amount.abs().round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < rounded.length; i++) {
    if (i > 0 && (rounded.length - i) % 3 == 0) buf.write(',');
    buf.write(rounded[i]);
  }
  return '${isNegative ? '-' : ''}\$$buf';
}

String formatRelativeTime(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return iso;
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes} m ago';
  if (diff.inDays < 1) return '${diff.inHours} h ago';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 30) return '${diff.inDays} days ago';
  return '${monthNames[dt.month - 1]} ${dt.day}, ${dt.year}';
}

String formatShortDate(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return iso;
  return '${monthNames[dt.month - 1]} ${dt.day}, ${dt.year}';
}

String initialsFromName(String? name) {
  final trimmed = (name ?? '').trim();
  if (trimmed.isEmpty) return '?';
  final parts = trimmed.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.length == 1) {
    final w = parts.first;
    return w.substring(0, w.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

String humanizeRole(String? role) {
  return switch (role) {
    'school_director' => 'School Director',
    'branch_manager' => 'Branch Manager',
    'teacher' => 'Teacher',
    'staff' => 'Staff',
    'student' => 'Student',
    final other => other ?? '—',
  };
}

String humanizeStatus(String? status) {
  return switch (status) {
    'on_track' => 'On track',
    'at_risk' => 'At risk',
    'on_leave' => 'On leave',
    'watch' => 'Watch',
    'needs_attention' => 'Needs attention',
    'needs_info' => 'Needs info',
    'pending' => 'Pending',
    'approved' => 'Approved',
    'rejected' => 'Rejected',
    'active' => 'Active',
    'upcoming' => 'Upcoming',
    'completed' => 'Completed',
    'sent' => 'Sent',
    'scheduled' => 'Scheduled',
    'paid' => 'Paid',
    'partial' => 'Partial',
    'unpaid' => 'Unpaid',
    'overdue' => 'Overdue',
    final other => other ?? '—',
  };
}

/// "88.5%", or a dash when there is nothing to average yet.
String percentText(dynamic value) {
  final n = asNum(value);
  if (n == null) return '—';
  return '${n == n.roundToDouble() ? n.toInt() : n.toStringAsFixed(1)}%';
}

String moneyText(dynamic value) => formatCurrency(asNum(value) ?? 0);

/// "$49.50", for a single invoice or payment. Totals are rounded to whole dollars instead.
String exactMoneyText(dynamic value) {
  final cents = ((asNum(value) ?? 0) * 100).round();
  final dollars = formatCurrency(cents ~/ 100);
  return cents % 100 == 0 ? dollars : '$dollars.${_two(cents.abs() % 100)}';
}

/// A date without a time ("Nov 17, 2026"). It is not shifted to the local time zone.
String dateText(dynamic value) {
  final text = '${value ?? ''}';
  return formatShortDate(text.length >= 10 ? text.substring(0, 10) : text);
}

String _two(int n) => n.toString().padLeft(2, '0');

String isoDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// "14:05"
String clockTime(int hour, int minute) => '${_two(hour)}:${_two(minute)}';

/// "08:00 AM", the way class times are stored whatever the browser's language.
String apiTime(TimeOfDay t) =>
    '${clockTime(t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod, t.minute)} ${t.period == DayPeriod.am ? 'AM' : 'PM'}';

String plural(int count, String one, [String? many]) => '$count ${count == 1 ? one : many ?? '${one}s'}';
