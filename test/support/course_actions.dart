import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

Future<void> chooseCatalogueSource(WidgetTester tester, String language) async {
  if (find
      .byKey(ValueKey('course.selected-source.$language'))
      .evaluate()
      .isNotEmpty) {
    return;
  }
  await _tap(tester, find.byKey(const ValueKey('course.source')));
  await _tap(tester, find.byKey(ValueKey('course.source.$language')));
}

Future<void> openCourseCatalogue(WidgetTester tester, String source) async {
  await _tap(tester, find.byKey(AppKeys.course));
  await _tap(tester, find.byKey(const ValueKey('course.add')));
  await chooseCatalogueSource(tester, source);
}

/// Select a visible target, optionally change its level, and confirm.
Future<void> applyCourse(
  WidgetTester tester,
  String courseId, {
  CefrLevel? level,
}) async {
  await _tap(tester, find.byKey(ValueKey('course.$courseId')));
  if (level != null) {
    await _tap(tester, find.byKey(ValueKey('course.level.${level.name}')));
  }
  await _tap(tester, find.byKey(const ValueKey('course.apply')));
}

/// Follow the same shortcut a returning learner sees, or add the direction.
Future<void> chooseCourse(WidgetTester tester, String courseId) async {
  await _tap(tester, find.byKey(AppKeys.course));
  final recent = find.byKey(ValueKey('course.$courseId'));
  if (recent.evaluate().isNotEmpty) {
    await _tap(tester, recent);
    return;
  }
  await _tap(tester, find.byKey(const ValueKey('course.add')));
  await chooseCatalogueSource(tester, courseId.split('-').first);
  await applyCourse(tester, courseId);
}
