// Basic app boot test.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:city_courierapp/main.dart';

void main() {
  testWidgets('App smoke test - boots without crashing & enforces neutral white M3 surfaces', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.canvasColor, Colors.white);
    expect(app.theme?.colorScheme.surface, Colors.white);
    expect(app.theme?.colorScheme.surfaceContainer, Colors.white);
    expect(app.theme?.popupMenuTheme.color, Colors.white);
    expect(app.theme?.dialogTheme.backgroundColor, Colors.white);
    expect(app.theme?.bottomSheetTheme.backgroundColor, Colors.white);
  });
}
