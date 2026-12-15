import 'dart:convert'; import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
void main() { test('bank >=200, tracks, valid answers', () {
  final j = jsonDecode(File('assets/questions.json').readAsStringSync());
  final qs = j['questions'] as List;
  expect(qs.length, greaterThanOrEqualTo(200));
  for (final t in ['smsts','sssts','refresher'])
    expect(qs.where((q) => (q['tracks'] as List).contains(t)).length, greaterThanOrEqualTo(100));
  for (final q in qs) { expect((q['options'] as List).length, 4);
    expect(q['answer'], inInclusiveRange(0,3)); expect(q['explanation'], isNotEmpty); }
});}
