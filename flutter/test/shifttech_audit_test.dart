import 'package:energycore_flutter/app/localization/app_strings.dart';
import 'package:energycore_flutter/notifications/application/notification_controller.dart';
import 'package:energycore_flutter/notifications/domain/notification_models.dart';
import 'package:energycore_flutter/notifications/domain/notification_repository.dart';
import 'package:energycore_flutter/notifications/presentation/notifications_page.dart';
import 'package:energycore_flutter/workplace/application/workplace_controller.dart';
import 'package:energycore_flutter/workplace/domain/workplace_models.dart';
import 'package:energycore_flutter/workplace/domain/workplace_repository.dart';
import 'package:energycore_flutter/workplace/presentation/workplace_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _WorkplaceRepository extends Fake implements WorkplaceRepository {}

class _NotificationRepository extends Fake implements NotificationRepository {}

Future<void> showPage(WidgetTester tester, double width, Widget page) async {
  tester.view.physicalSize = Size(width, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('es'),
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: page),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final width in [360.0, 430.0]) {
    testWidgets('M-01: Habitaciones is readable and opens rooms at $width', (
      tester,
    ) async {
      final controller = WorkplaceController(_WorkplaceRepository())
        ..locations = const [
          WorkplaceLocation(
            id: 1,
            name: 'Sede de prueba',
            address: 'Lima',
            type: 'HOME',
          ),
        ]
        ..rooms = const [
          WorkplaceRoom(id: 1, locationId: 1, name: 'Laboratorio', floor: '1'),
        ];
      await showPage(
        tester,
        width,
        WorkplacePage(
          controller: controller,
          devices: const [],
          canCreateMultipleLocations: true,
        ),
      );
      final label = find.text('Habitaciones').first;
      await tester.ensureVisible(label);
      final paragraph = tester.renderObject<RenderParagraph>(label);
      expect(paragraph.didExceedMaxLines, isFalse);
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(find.text('Laboratorio'), findsOneWidget);
    });
    testWidgets('M-02: last notification stays above the action at $width', (
      tester,
    ) async {
      final controller = NotificationController(_NotificationRepository())
        ..preferences = const NotificationPreference(
          emailEnabled: false,
          pushEnabled: false,
          inAppEnabled: true,
          criticalOnly: false,
          quietHoursEnabled: false,
          dailySummaryEnabled: false,
          weeklySummaryEnabled: false,
          monthlyReportEnabled: false,
        )
        ..alerts = List.generate(
          8,
          (i) => EnergyAlert(
            id: i,
            title: 'Alerta de prueba ${i + 1}',
            message: 'Lectura del laboratorio',
            level: 'INFO',
            sourceLabel: 'Sensor',
            read: true,
            active: true,
            resolved: true,
            createdAt: null,
            recommendedAction: '',
          ),
        );
      await showPage(
        tester,
        width,
        NotificationsPage(controller: controller, canCreateAlert: true),
      );
      final last = find.text('Alerta de prueba 8');
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      final list = find
          .ancestor(of: last, matching: find.byType(SingleChildScrollView))
          .first;
      final action = find.text('Nueva alerta');
      expect(
        tester.getRect(list).bottom,
        lessThanOrEqualTo(tester.getRect(action).top),
      );
      expect(tester.getRect(last).bottom, lessThan(tester.getRect(action).top));
    });
  }
}
