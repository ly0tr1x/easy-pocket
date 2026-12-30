import 'package:easy_pocket/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  testWidgets('MainShell renders Easy Pocket tabs and quick-entry button',
      (WidgetTester tester) async {
    await initializeDateFormatting('es_ES');
    await initializeDateFormatting('es_VE');
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: MainShell()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Easy Pocket'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Cuentas'), findsOneWidget);
    expect(find.text('Planes'), findsOneWidget);
    expect(find.text('Herramientas'), findsOneWidget);
    expect(find.byTooltip('Registrar movimiento'), findsOneWidget);
  });
}
