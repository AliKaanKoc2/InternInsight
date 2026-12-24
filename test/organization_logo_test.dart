import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/widgets/organization_logo.dart';

void main() {
  testWidgets('shows an icon when the organization has no logo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: OrganizationLogo(url: ' ')),
    );

    expect(find.byIcon(Icons.business_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a logo that fails to load has an icon fallback', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            final image =
                const OrganizationLogo(
                      url: 'https://example.com/logo.png',
                    ).build(context)
                    as Image;
            return image.errorBuilder!(context, 'offline', null);
          },
        ),
      ),
    );

    expect(find.byIcon(Icons.business_outlined), findsOneWidget);
  });
}
