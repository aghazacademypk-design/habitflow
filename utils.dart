import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

const int kMaxActiveHabits = 3;
const int kMaxTotalHabits = 6;

const kMonthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const kMonthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];
const kWeekdaysLong = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const kWeekdaysInitial = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

const kQuotes = <String>[
  'We are what we repeatedly do. Excellence is a habit.',
  'Small steps every day lead to big changes.',
  'Consistency beats intensity.',
  'Don\u2019t break the chain \u2013 show up today.',
  'You don\u2019t have to be great to start, but you have to start to be great.',
  'Progress, not perfection.',
  'Motivation gets you started. Habit keeps you going.',
  'Every tap is a vote for the person you want to become.',
  'Discipline is choosing what you want most over what you want now.',
  'One percent better every day adds up to a remarkable year.',
  'The best time to start was yesterday. The next best time is now.',
  'Success is the sum of small efforts repeated day in and day out.',
];

String _two(int n) => n.toString().padLeft(2, '0');

String dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// The calendar date [n] days before today (local time).
DateTime daysAgo(int n) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - n);
}

String monthPrefix(DateTime m) => '${m.year.toString().padLeft(4, '0')}-${_two(m.month)}-';

String longDate(DateTime d) => '${kWeekdaysLong[d.weekday - 1]}, ${d.day} ${kMonthsLong[d.month - 1]}';

double clamp01(double v) => v < 0 ? 0.0 : (v > 1 ? 1.0 : v);

Color alpha(Color c, double o) => c.withAlpha((clamp01(o) * 255).round());

// ---------------------------------------------------------------------------
// Password hashing: PBKDF2-HMAC-SHA256 (10 000 iterations, random 16-byte salt)
// ---------------------------------------------------------------------------

String randomSalt() {
  final r = Random.secure();
  return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
}

String hashPassword(String password, String salt) {
  final hmac = Hmac(sha256, utf8.encode(password));
  final saltBytes = base64Url.decode(salt);
  var u = hmac.convert([...saltBytes, 0, 0, 0, 1]).bytes;
  final t = List<int>.from(u);
  for (var i = 1; i < 10000; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < t.length; j++) {
      t[j] ^= u[j];
    }
  }
  return base64UrlEncode(t);
}

bool constantTimeEquals(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}
