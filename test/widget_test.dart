import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doc_converter/main.dart';
import 'package:doc_converter/screens/home_screen.dart';
import 'package:doc_converter/screens/document_converter_screen.dart';
import 'package:doc_converter/screens/image_resizer_screen.dart';
import 'package:doc_converter/screens/photo_to_document_screen.dart';

void setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
}

Future<void> pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  // ═══════════════════════════════════════════════════════
  // GROUP 1: App launch
  // ═══════════════════════════════════════════════════════
  group('QA ✅ App launch', () {
    testWidgets('App renders without crash', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const DocConverterApp());
      await pump(tester);
      expect(find.byType(MaterialApp), findsOneWidget);
    });

    testWidgets('HomeScreen shows on launch', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const DocConverterApp());
      await pump(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════
  // GROUP 2: Home screen
  // ═══════════════════════════════════════════════════════
  group('QA ✅ Home screen', () {
    testWidgets('DocConverter title is visible', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await pump(tester);
      expect(find.textContaining('DocConverter'), findsWidgets);
    });

    testWidgets('"Document Converter" tile visible', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await pump(tester);
      expect(find.text('Document Converter'), findsOneWidget);
    });

    testWidgets('"Photo to Document" tile visible', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await pump(tester);
      expect(find.text('Photo to Document'), findsOneWidget);
    });

    testWidgets('"Image Resizer" tile visible', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await pump(tester);
      expect(find.text('Image Resizer'), findsOneWidget);
    });

    testWidgets('Home screen is scrollable', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await pump(tester);
      expect(find.byType(CustomScrollView), findsOneWidget);
    });

    testWidgets('Tapping "Document Converter" navigates to DocumentConverterScreen', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await pump(tester);
      await tester.tap(find.text('Document Converter'));
      await pump(tester);
      expect(find.byType(DocumentConverterScreen), findsOneWidget);
    });

    testWidgets('Tapping "Image Resizer" navigates to ImageResizerScreen', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await pump(tester);
      await tester.tap(find.text('Image Resizer'));
      await pump(tester);
      expect(find.byType(ImageResizerScreen), findsOneWidget);
    });

    testWidgets('Tapping "Photo to Document" navigates to PhotoToDocumentScreen', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await pump(tester);
      await tester.tap(find.text('Photo to Document'));
      await pump(tester);
      expect(find.byType(PhotoToDocumentScreen), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════
  // GROUP 3: Document Converter screen
  // ═══════════════════════════════════════════════════════
  group('QA ✅ Document Converter screen', () {
    testWidgets('Renders without crash', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: DocumentConverterScreen()));
      await pump(tester);
      expect(find.byType(DocumentConverterScreen), findsOneWidget);
    });

    testWidgets('Screen is scrollable', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: DocumentConverterScreen()));
      await pump(tester);
      expect(find.byType(SingleChildScrollView), findsWidgets);
    });
  });

  // ═══════════════════════════════════════════════════════
  // GROUP 4: Image Resizer screen
  // ═══════════════════════════════════════════════════════
  group('QA ✅ Image Resizer screen', () {
    testWidgets('Renders without crash', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: ImageResizerScreen()));
      await pump(tester);
      expect(find.byType(ImageResizerScreen), findsOneWidget);
    });

    testWidgets('Scaffold renders', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: ImageResizerScreen()));
      await pump(tester);
      expect(find.byType(Scaffold), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════
  // GROUP 5: Photo to Document screen
  // ═══════════════════════════════════════════════════════
  group('QA ✅ Photo to Document screen', () {
    testWidgets('Renders without crash', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: PhotoToDocumentScreen()));
      await pump(tester);
      expect(find.byType(PhotoToDocumentScreen), findsOneWidget);
    });

    testWidgets('Scaffold renders', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: PhotoToDocumentScreen()));
      await pump(tester);
      expect(find.byType(Scaffold), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════
  // GROUP 6: Navigation
  // ═══════════════════════════════════════════════════════
  group('QA ✅ Navigation', () {
    testWidgets('Document Converter → back returns to HomeScreen', (tester) async {
      setPhoneSize(tester);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await pump(tester);
      await tester.tap(find.text('Document Converter'));
      await pump(tester);
      expect(find.byType(DocumentConverterScreen), findsOneWidget);

      final NavigatorState navigator = tester.state(find.byType(Navigator));
      navigator.pop();
      await pump(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });
}
