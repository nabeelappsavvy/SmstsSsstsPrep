import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:smsts_sssts/main.dart';

void main() {
  final bank = parseBank(File('assets/questions.json').readAsStringSync());

  test('mock shapes match CITB 2026 format (questions/marks/pass/minutes)', () {
    expect(mockShapes['smsts']!.questions, 25);
    expect(mockShapes['smsts']!.totalMarks, 32);
    expect(mockShapes['smsts']!.passMarks, 26);
    expect(mockShapes['smsts']!.minutes, 35);
    expect(mockShapes['smsts']!.twoMark, 7);
    expect(mockShapes['sssts']!.questions, 25);
    expect(mockShapes['sssts']!.totalMarks, 30);
    expect(mockShapes['sssts']!.passMarks, 24);
    expect(mockShapes['sssts']!.minutes, 30);
    expect(mockShapes['refresher']!.totalMarks, 30);
  });

  for (final track in ['smsts', 'sssts', 'refresher']) {
    test('$track mock paper: 25Q, marks sum to shape, two-mark count', () {
      final pool = bank.where((q) => q.tracks.contains(track)).toList();
      for (var seed = 0; seed < 20; seed++) {
        final (qs, marks) = selectMock(pool, track, Random(seed));
        final shape = mockShapes[track]!;
        expect(qs.length, shape.questions);
        expect(marks.fold(0, (a, b) => a + b), shape.totalMarks);
        expect(marks.where((m) => m == 2).length, shape.twoMark);
        expect(qs.map((q) => q.id).toSet().length, qs.length,
            reason: 'no duplicate questions in a paper');
        if (track == 'smsts') {
          // SMSTS two-mark questions are the seven focus areas.
          for (var i = 0; i < qs.length; i++) {
            if (marks[i] == 2) expect(qs[i].focus, isTrue, reason: qs[i].topic);
          }
        }
      }
    });
  }

  test('bank longest-answer bias at chance level (QA P01)', () {
    final qs = (jsonDecode(File('assets/questions.json').readAsStringSync())
        as Map)['questions'] as List;
    var longest = 0;
    for (final q in qs) {
      final opts = (q['options'] as List).cast<String>();
      final maxLen = opts.map((e) => e.length).reduce((a, b) => a > b ? a : b);
      if (opts[q['answer'] as int].length == maxLen) longest++;
    }
    // ignore: avoid_print
    print('longest-answer $longest/${qs.length}');
    expect(longest / qs.length, lessThanOrEqualTo(0.35));
    expect(longest / qs.length, greaterThanOrEqualTo(0.15));
  });
}
