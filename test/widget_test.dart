import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_mobile/main.dart';

void main() {
  testWidgets('iPhone preview displays its child', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: IPhone15Preview(child: Text('Reloop preview'))),
    );

    expect(find.text('Reloop preview'), findsOneWidget);
  });
}
