// Downloading reports and invoices: what is asked from the server, and what happens to the file.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_app.dart';

void main() {
  testWidgets('a report is asked for with the chosen format, period and person', (tester) async {
    final files = FakeDelivery();
    final api = await openApp(tester, user: admin, route: '/reports', delivery: files);
    await tester.tapText('Invoice Register');
    expect(find.text('1 Dec 2026 to 31 Dec 2026'), findsOneWidget);
    await tester.tapText('Share');
    expect(
      api.downloads.last,
      '/reports/invoices {"format":"pdf","from":"2026-12-01","to":"2026-12-31"}',
    );
    expect(files.done, ['share invoices.pdf']);

    // Still open after sharing, so the same report can be saved too.
    await tester.tapText('Excel');
    await tester.tapText('Last month');
    await tester.choose('Team', 'Alpha');
    await tester.choose('Person', 'Vikram Patil');
    await tester.tapText('Save');
    // Choosing a person replaces the team.
    expect(
      api.downloads.last,
      '/reports/invoices {"format":"xlsx","from":"2026-11-01","to":"2026-11-30","user_id":"u-exec"}',
    );
    expect(files.done.last, 'save invoices.xlsx');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('invoices.xlsx saved'), findsOneWidget);
  });

  testWidgets('the financial year starts in April', (tester) async {
    final api = await openApp(tester, user: admin, route: '/reports');
    await tester.tapText('Invoice Register');
    await tester.tapText('Financial year');
    await tester.tapText('Share');
    expect(api.downloads.last, contains('"from":"2026-04-01","to":"2026-12-22"'));
  });

  testWidgets('a list screen passes on its search and filter', (tester) async {
    final api = await openApp(tester, user: executive, route: '/payments');
    await tester.enterText(find.byType(TextField).first, 'apex');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tapText('Overdue');
    await tester.tapTip('Download report');
    expect(find.text('Outstanding Payments'), findsOneWidget);
    await tester.tapText('Share');
    expect(
      api.downloads.last,
      '/reports/outstanding {"format":"pdf","status":"overdue","search":"apex"}',
    );
    await tester.tapTip('Remove search');
    await tester.tapText('Share');
    expect(api.downloads.last, '/reports/outstanding {"format":"pdf","status":"overdue"}');
  });

  testWidgets('a status the report does not have is left out', (tester) async {
    final api = await openApp(tester, user: executive, route: '/payments');
    await tester.tapText('Collected');
    await tester.tapTip('Download report');
    await tester.tapText('Share');
    expect(api.downloads.last, '/reports/outstanding {"format":"pdf"}');
  });

  testWidgets('an invoice can be shared from its details', (tester) async {
    final files = FakeDelivery();
    final api = await openApp(tester, user: executive, route: '/invoices', delivery: files);
    final invoice = ((api.answers['/invoices']! as List).first as Map)['invoice_number'];
    await tester.tapOn(find.textContaining('$invoice').first);
    await tester.tapText('Share');
    expect(api.downloads.single, matches(RegExp(r'^/invoices/\w+/pdf \{\}$')));
    expect(files.done, ['share $invoice.pdf']);
  });

  testWidgets('a browser offers one download button', (tester) async {
    final files = FakeDelivery(canShare: false);
    await openApp(tester, size: desktop, user: supervisor, route: '/reports', delivery: files);
    await tester.tapText('Invoice Register');
    expect(find.text('Share'), findsNothing);
    await tester.tapText('Download');
    expect(files.done, ['save invoices.pdf']);
  });

  testWidgets('the reason of a refusal is shown and the dialog stays open', (tester) async {
    final files = FakeDelivery();
    final api = await openApp(tester, user: admin, route: '/reports', delivery: files);
    api.failWith = 'This report has more than 2,000 rows.';
    await tester.tapText('Invoice Register');
    await tester.tapText('Share');
    expect(find.text('This report has more than 2,000 rows.'), findsOneWidget);
    await tester.tapText('OK');
    expect(find.text('Invoice Register'), findsWidgets);
    expect(files.done, isEmpty);
  });
}
