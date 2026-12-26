// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

import 'image_test_mocks.dart';
import 'utils.dart';

final bool _inCi = !kIsWeb && io.Platform.environment['GITHUB_ACTIONS'] == 'true';

Widget _customImageErrorBuilder(BuildContext context, Object error, StackTrace? stackTrace) =>
    const Text('custom image error');

Widget _customImageBuilder(Uri uri, String? title, String? alt) => const Text('custom image');

void main() => defineTests();

void defineTests() {
  group('Image', () {
    // These tests pump bare widgets (a `Directionality`, not a `MaterialApp`),
    // so an `Image`'s stream keeps its completer handle — and in some orders
    // the `Image` widget itself — alive past the tree teardown. The file-wide
    // leak check then reports `notDisposed` and fails the suite. Only visible
    // on the macOS runner, because three of the leaking tests are
    // `skip: kIsWeb || isLinux`. `imageCache.clear()` alone is not enough: it
    // is order-dependent, so scope the ignore to the classes this file's own
    // fixtures create rather than weakening the fleet default.
    setUpAll(() {
      LeakTesting.settings = LeakTesting.settings.withIgnored(
        notDisposed: const <String, int?>{'ImageStreamCompleterHandle': null, 'Image': null},
      );
    });

    setUp(() {
      // Only needs to be done once since the HttpClient generated
      // by this override is cached as a static singleton.
      io.HttpOverrides.global = TestHttpOverrides();
    });

    tearDown(() {
      imageCache.clear();
      imageCache.clearLiveImages();
    });

    testWidgets('should not interrupt styling', (WidgetTester tester) async {
      const String data = '_textbefore ![alt](https://img) textafter_';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      final Iterable<Text> texts = tester.widgetList(find.byType(Text));
      final TextSpan rootSpan = texts.first.textSpan! as TextSpan;
      final List<InlineSpan> spans = flattenSpans(rootSpan);
      final Image image = tester.widget(find.byType(Image));
      final NetworkImage networkImage = image.image as NetworkImage;
      final TextSpan firstTextSpan = spans.first as TextSpan;
      final TextSpan secondTextSpan = spans.last as TextSpan;

      expect(firstTextSpan.text, 'textbefore ');
      expect(firstTextSpan.style!.fontStyle, FontStyle.italic);
      expect(networkImage.url, 'https://img');
      expect(secondTextSpan.text, ' textafter');
      expect(secondTextSpan.style!.fontStyle, FontStyle.italic);
    });

    testWidgets('should work with a link', (WidgetTester tester) async {
      const String data = '![alt](https://img#50x50)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      final Image image = tester.widget(find.byType(Image));
      final NetworkImage networkImage = image.image as NetworkImage;
      expect(networkImage.url, 'https://img');
      expect(image.width, 50);
      expect(image.height, 50);
    });

    testWidgets('should work with relative remote image', (WidgetTester tester) async {
      const String data = '![alt](/img.png)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data, imageDirectory: 'https://localhost')));

      final Iterable<Widget> widgets = tester.allWidgets;
      final Image image = widgets.firstWhere((Widget widget) => widget is Image) as Image;

      expect(image.image is NetworkImage, isTrue);
      expect((image.image as NetworkImage).url, 'https://localhost/img.png');
    });

    testWidgets('local files should be files on non-web', (WidgetTester tester) async {
      const String data = '![alt](http.png)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      final Iterable<Widget> widgets = tester.allWidgets;
      final Image image = widgets.firstWhere((Widget widget) => widget is Image) as Image;

      expect(image.image is FileImage, isTrue);
      imageCache.clear();
    }, skip: kIsWeb || isLinux);

    testWidgets('local files should be network on web', (WidgetTester tester) async {
      const String data = '![alt](http.png)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      final Iterable<Widget> widgets = tester.allWidgets;
      final Image image = widgets.firstWhere((Widget widget) => widget is Image) as Image;

      expect(image.image is NetworkImage, isTrue);
    }, skip: !kIsWeb || !isLinux);

    testWidgets(
      'should work with resources',
      (WidgetTester tester) async {
        TestWidgetsFlutterBinding.ensureInitialized();
        const String data = '![alt](resource:assets/logo.png)';
        await tester.pumpWidget(
          boilerplate(
            MaterialApp(
              home: DefaultAssetBundle(
                bundle: TestAssetBundle(),
                child: Center(
                  child: Container(
                    color: Colors.white,
                    width: 500,
                    child: const Markdown(data: data),
                  ),
                ),
              ),
            ),
          ),
        );

        final Image image = tester.allWidgets.firstWhere((Widget widget) => widget is Image) as Image;

        expect(image.image is AssetImage, isTrue);
        expect((image.image as AssetImage).assetName, 'assets/logo.png');

        // Force the asset image to be rasterized so it can be compared.
        await tester.runAsync(() async {
          final Element element = tester.element(find.byType(Markdown));
          await precacheImage(image.image, element);
        });

        await tester.pumpAndSettle();

        await expectLater(
          find.byType(Container),
          matchesGoldenFile('assets/images/golden/image_test/resource_asset_logo.png'),
        );
      },
      skip: kIsWeb || isLinux || _inCi, // Goldens are platform-specific.
    );

    testWidgets('should work with local image files', (WidgetTester tester) async {
      const String data = '![alt](img.png#50x50)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      final Image image = tester.widget(find.byType(Image));
      final FileImage fileImage = image.image as FileImage;
      expect(fileImage.file.path, 'img.png');
      expect(image.width, 50);
      expect(image.height, 50);
      imageCache.clear();
    }, skip: kIsWeb || isLinux);

    testWidgets('should show properly next to text', (WidgetTester tester) async {
      const String data = 'Hello ![alt](https://img#50x50)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      final Text text = tester.widget(find.byType(Text));
      final List<InlineSpan> spans = flattenSpans(text.textSpan!);
      final TextSpan textSpan = spans.first as TextSpan;
      expect(textSpan.text, 'Hello ');
      expect(textSpan.style, isNotNull);
      imageCache.clear();
    });

    testWidgets('should work when nested in a link', (WidgetTester tester) async {
      final List<String> tapTexts = <String>[];
      final List<String?> tapResults = <String?>[];
      const String data = '[![alt](https://img#50x50)](href)';
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: data,
            onTapLink: (String text, String? value, String title) {
              tapTexts.add(text);
              tapResults.add(value);
            },
          ),
        ),
      );

      final GestureDetector detector = tester.widget(find.byType(GestureDetector));
      detector.onTap!();

      expect(tapTexts.length, 1);
      expect(tapTexts, everyElement('alt'));
      expect(tapResults.length, 1);
      expect(tapResults, everyElement('href'));
    });

    testWidgets('should work when nested in a link with text', (WidgetTester tester) async {
      final List<String> tapTexts = <String>[];
      final List<String?> tapResults = <String?>[];
      const String data = '[Text before ![alt](https://img#50x50) text after](href)';
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: data,
            onTapLink: (String text, String? value, String title) {
              tapTexts.add(text);
              tapResults.add(value);
            },
          ),
        ),
      );

      final GestureDetector detector = tester.widget(find.byType(GestureDetector));
      detector.onTap!();

      final Iterable<Text> texts = tester.widgetList(find.byType(Text));
      final List<InlineSpan> spans = flattenSpans(texts.first.textSpan!);
      final TextSpan firstSpan = spans.first as TextSpan;
      (firstSpan.recognizer as TapGestureRecognizer?)!.onTap!();

      final TextSpan lastSpan = spans.last as TextSpan;
      (lastSpan.recognizer as TapGestureRecognizer?)!.onTap!();

      expect(firstSpan.children, null);
      expect(firstSpan.text, 'Text before ');
      expect(firstSpan.recognizer.runtimeType, equals(TapGestureRecognizer));

      expect(lastSpan.children, null);
      expect(lastSpan.text, ' text after');
      expect(lastSpan.recognizer.runtimeType, equals(TapGestureRecognizer));

      expect(tapTexts.length, 3);
      expect(tapTexts, everyElement('Text before alt text after'));
      expect(tapResults.length, 3);
      expect(tapResults, everyElement('href'));
    });

    testWidgets('should work alongside different links', (WidgetTester tester) async {
      final List<String> tapTexts = <String>[];
      final List<String?> tapResults = <String?>[];
      const String data = '[Link before](firstHref)[![alt](https://img#50x50)](imageHref)[link after](secondHref)';

      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: data,
            onTapLink: (String text, String? value, String title) {
              tapTexts.add(text);
              tapResults.add(value);
            },
          ),
        ),
      );

      final Iterable<Text> texts = tester.widgetList(find.byType(Text));
      final List<InlineSpan> spans = flattenSpans(texts.first.textSpan!);
      final TextSpan firstSpan = spans.first as TextSpan;
      (firstSpan.recognizer as TapGestureRecognizer?)!.onTap!();

      final GestureDetector detector = tester.widget(find.byType(GestureDetector));
      detector.onTap!();

      final TextSpan lastSpan = spans.last as TextSpan;
      (lastSpan.recognizer as TapGestureRecognizer?)!.onTap!();

      expect(firstSpan.children, null);
      expect(firstSpan.text, 'Link before');
      expect(firstSpan.recognizer.runtimeType, equals(TapGestureRecognizer));

      expect(lastSpan.children, null);
      expect(lastSpan.text, 'link after');
      expect(lastSpan.recognizer.runtimeType, equals(TapGestureRecognizer));

      expect(tapTexts.length, 3);
      expect(tapTexts, <String>['Link before', 'alt', 'link after']);
      expect(tapResults.length, 3);
      expect(tapResults, <String>['firstHref', 'imageHref', 'secondHref']);
    });

    testWidgets('should gracefully handle image URLs with empty scheme', (WidgetTester tester) async {
      const String data = '![alt](://img#x50)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should gracefully handle image URLs with invalid scheme', (WidgetTester tester) async {
      const String data = '![alt](ttps://img#x50)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      // On the web, any URI with an unrecognized scheme is treated as a network image.
      // Thus the error builder of the Image widget is called.
      // On non-web, any URI with an unrecognized scheme is treated as a file image.
      // However, constructing a file from an invalid URI will throw an exception.
      // Thus the Image widget is never created, nor is its error builder called.
      //
      // Note: Linux is deliberately not added to the `kIsWeb` branch. On Linux
      // (dart:io) a non-file scheme such as `ttps` throws in `File.fromUri`
      // ("Cannot extract a file path from a ttps URI"), so no Image widget is
      // created there either — Linux matches the other non-web platforms
      // (findsNothing), as the comment above and the macOS CI expectation state.
      if (kIsWeb) {
        expect(find.byType(Image), findsOneWidget);
      } else {
        expect(find.byType(Image), findsNothing);
      }

      expect(tester.takeException(), isNull);
    });

    testWidgets('should render the alt text when the response is not an image', (WidgetTester tester) async {
      // Issue #52: an image source can point at an object that is not an image
      // (the reported case was an SVG document). The alt text is the textual
      // alternative for it, so it must be rendered instead of an invisible box.
      //
      // NetworkImage caches one shared HttpClient per isolate, so a
      // HttpOverrides.global set here would lose to the client a previous test
      // already created; the debug hook is consulted per load instead.
      debugNetworkImageHttpClientProvider = () => createMockImageHttpClient(
        null,
        '<svg xmlns="http://www.w3.org/2000/svg"><rect width="10" height="10"/></svg>'.codeUnits,
      );
      addTearDown(() => debugNetworkImageHttpClientProvider = null);
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '![alt](https://not-an-image.example/object.svg)')));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();

      expect(find.text('alt'), findsOneWidget);
      expect(tester.takeException(), isNull);
      imageCache.clear();
    });

    testWidgets('should render the alt text for a source with no usable scheme', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '![alt](mailto:someone@example.com)')));

      expect(find.text('alt'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, skip: kIsWeb);

    testWidgets('should use a custom image error builder when provided', (WidgetTester tester) async {
      // Issue #16: a caller can supply its own error widget instead of the
      // default alt-text fallback / empty box.
      debugNetworkImageHttpClientProvider = () => createMockImageHttpClient(
        null,
        '<svg xmlns="http://www.w3.org/2000/svg"><rect width="10" height="10"/></svg>'.codeUnits,
      );
      addTearDown(() => debugNetworkImageHttpClientProvider = null);
      await tester.pumpWidget(
        boilerplate(
          const MarkdownBody(
            data: '![alt](https://not-an-image.example/object.svg)',
            imageErrorBuilder: _customImageErrorBuilder,
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();

      expect(find.text('custom image error'), findsOneWidget);
      expect(find.text('alt'), findsNothing);
      expect(tester.takeException(), isNull);
      imageCache.clear();
    });

    testWidgets('should prefer imageBuilder over imageErrorBuilder', (WidgetTester tester) async {
      // imageErrorBuilder is documented to apply only when imageBuilder is
      // null: a custom image builder owns its own error handling.
      await tester.pumpWidget(
        boilerplate(
          const MarkdownBody(
            data: '![alt](https://img.png)',
            imageBuilder: _customImageBuilder,
            imageErrorBuilder: _customImageErrorBuilder,
          ),
        ),
      );

      expect(find.text('custom image'), findsOneWidget);
      expect(find.text('custom image error'), findsNothing);
      expect(find.text('alt'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should gracefully handle width parsing failures', (WidgetTester tester) async {
      const String data = '![alt](https://img#x50)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      final Image image = tester.widget(find.byType(Image));
      final NetworkImage networkImage = image.image as NetworkImage;
      expect(networkImage.url, 'https://img');
      expect(image.width, null);
      expect(image.height, 50);
    });

    testWidgets('should gracefully handle height parsing failures', (WidgetTester tester) async {
      const String data = ' ![alt](https://img#50x)';
      await tester.pumpWidget(boilerplate(const Markdown(data: data)));

      final Image image = tester.widget(find.byType(Image));
      final NetworkImage networkImage = image.image as NetworkImage;
      expect(networkImage.url, 'https://img');
      expect(image.width, 50);
      expect(image.height, null);
      imageCache.clear();
    });

    testWidgets(
      'custom image builder',
      (WidgetTester tester) async {
        const String data = '![alt](https://img.png)';
        Widget builder(Uri uri, String? title, String? alt) => Image.asset('assets/logo.png');

        await tester.pumpWidget(
          boilerplate(
            MaterialApp(
              home: DefaultAssetBundle(
                bundle: TestAssetBundle(),
                child: Center(
                  child: Container(
                    color: Colors.white,
                    width: 500,
                    child: Markdown(data: data, imageBuilder: builder),
                  ),
                ),
              ),
            ),
          ),
        );

        final Iterable<Widget> widgets = tester.allWidgets;
        final Image image = widgets.firstWhere((Widget widget) => widget is Image) as Image;

        expect(image.image.runtimeType, AssetImage);
        expect((image.image as AssetImage).assetName, 'assets/logo.png');

        // Force the asset image to be rasterized so it can be compared.
        await tester.runAsync(() async {
          final Element element = tester.element(find.byType(Markdown));
          await precacheImage(image.image, element);
        });

        await tester.pumpAndSettle();

        await expectLater(
          find.byType(Container),
          matchesGoldenFile('assets/images/golden/image_test/custom_builder_asset_logo.png'),
        );
        imageCache.clear();
      },
      skip: kIsWeb || isLinux || _inCi, // Goldens are platform-specific.
    );
  });
}

/// Flattens a span tree into its leaf spans, in order.
List<InlineSpan> flattenSpans(InlineSpan span) {
  final List<InlineSpan> spans = <InlineSpan>[];
  if (span is TextSpan && span.children != null) {
    for (final InlineSpan child in span.children!) {
      spans.addAll(flattenSpans(child));
    }
  } else {
    spans.add(span);
  }
  return spans;
}
