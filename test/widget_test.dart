import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:communex/core/widgets/user_avatar.dart';

void main() {
  testWidgets('UserAvatar renders initial when photoUrl is null',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: UserAvatar(displayName: 'Alice'),
        ),
      ),
    );

    expect(find.text('A'), findsOneWidget);
  });
}
