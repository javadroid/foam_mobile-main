import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foam_mobile/core/Screens/home/home_screen.dart';
import 'package:foam_mobile/core/Screens/profile/profile_image/controller/profile_pic_auth.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/feature/schedule_pickup/views/01_how_to_choose_screen.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

void main() {
  late Directory hiveDirectory;
  setUpAll(() async {
    hiveDirectory = await Directory.systemTemp.createTemp('foam-home-test-');
    Hive.init(hiveDirectory.path);
    await Hive.openBox<dynamic>('foam');
    final fontDirectory = Platform.environment['HOME_LAYOUT_CAPTURE_DIR'];
    if (fontDirectory != null) {
      final fonts = {
        'Alatsi_regular': 'Alatsi.ttf',
        'InstrumentSans_regular': 'InstrumentSans-Regular.ttf',
        'InstrumentSans_500': 'InstrumentSans-Medium.ttf',
        'InstrumentSans_600': 'InstrumentSans-SemiBold.ttf',
        'MaterialIcons': 'MaterialIcons-Regular.otf',
      };
      for (final font in fonts.entries) {
        final file = File('$fontDirectory/${font.value}');
        if (!await file.exists()) continue;
        final loader = FontLoader(font.key)
          ..addFont(
              file.readAsBytes().then((bytes) => ByteData.sublistView(bytes)));
        await loader.load();
      }
    }
  });
  tearDownAll(() async {
    await Hive.close();
    await hiveDirectory.delete(recursive: true);
  });

  Future<void> capture(WidgetTester tester, String name) async {
    final directory = Platform.environment['HOME_LAYOUT_CAPTURE_DIR'];
    if (directory == null) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('home-capture')));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$directory/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> pumpHome(
      WidgetTester tester, double width, double textScale) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => AuthProvider()
              ..firstName = 'Alexandra'
              ..lastName = 'Williams'
              ..addressStreet = '147 Eneka Road, Port Harcourt'),
        ChangeNotifierProvider(create: (_) => ProfilePicAuth()),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            padding: const EdgeInsets.only(top: 32, bottom: 80),
          ),
          child: child!,
        ),
        routes: {
          HowToChooseScreen.id: (_) =>
              const Scaffold(body: Center(child: Text('Pickup destination'))),
        },
        home: const RepaintBoundary(
          key: ValueKey('home-capture'),
          child: HomePage(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  for (final (width, scale) in [
    (320.0, 1.0),
    (360.0, 1.0),
    (375.0, 1.0),
    (390.0, 1.0),
    (390.0, 1.5),
    (320.0, 2.0),
    (1024.0, 1.0),
  ]) {
    testWidgets('Home fits width $width at text scale $scale', (tester) async {
      await pumpHome(tester, width, scale);
      expect(tester.takeException(), isNull);
      expect(find.text('Schedule Pickup'), findsOneWidget);
      if (width == 390 && scale == 1) {
        await capture(tester, 'home-top');
      }
      final scrollable = find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(find.text('House Cleaning'), 240,
          scrollable: scrollable);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (width >= 360 && scale == 1) {
        final dryCard = find.ancestor(
            of: find.text('Dry Cleaning'), matching: find.byType(ClipRRect));
        final houseCard = find.ancestor(
            of: find.text('House Cleaning'), matching: find.byType(ClipRRect));
        final dryButton =
            find.descendant(of: dryCard, matching: find.text('Get Started'));
        final houseButton =
            find.descendant(of: houseCard, matching: find.text('Get Started'));
        expect(tester.getRect(dryCard).height,
            closeTo(tester.getRect(houseCard).height, 0.01));
        expect(tester.getTopLeft(dryButton).dy,
            closeTo(tester.getTopLeft(houseButton).dy, 0.01));
        // CTA is pinned to the card bottom, not floating under the text.
        Rect buttonRect(Finder card, Finder label) => tester.getRect(
            find.descendant(of: card, matching: find.byType(Ink)).first);
        final dryButtonRect = buttonRect(dryCard, dryButton);
        final houseButtonRect = buttonRect(houseCard, houseButton);
        final dryBottomGap =
            tester.getRect(dryCard).bottom - dryButtonRect.bottom;
        final houseBottomGap =
            tester.getRect(houseCard).bottom - houseButtonRect.bottom;
        expect(dryBottomGap, closeTo(houseBottomGap, 0.01));
        expect(dryBottomGap, closeTo(16, 0.01));
        expect(
            tester.getTopLeft(find.text('Delicate care for fine garments.')).dy,
            closeTo(
                tester
                    .getTopLeft(find.text('Home, office & deep sanitation.'))
                    .dy,
                0.01));
      }
      if (width == 390 && scale == 1) {
        await capture(tester, 'home-services');
      }
      await tester.scrollUntilVisible(find.text('Basic Plan A (Heavy)'), 240,
          scrollable: scrollable);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (width == 390 && scale == 1) {
        await capture(tester, 'home-plans');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Pickup CTA still opens the pickup flow', (tester) async {
    await pumpHome(tester, 390, 1);
    await tester.tap(find.text('Schedule Pickup'));
    await tester.pumpAndSettle();
    expect(find.text('Pickup destination'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
