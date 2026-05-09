import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chat_agent/features/chat/domain/chat_message.dart';
import 'package:chat_agent/features/chat/presentation/widgets/generated_images_gallery.dart';
import 'package:chat_agent/l10n/app_localizations.dart';

void main() {
  Future<void> pumpGallery(
    WidgetTester tester, {
    required List<GeneratedImageItem> images,
    String markdownContent = '',
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('zh'), Locale('en')],
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: GeneratedImagesGallery(
                  images: images,
                  markdownContent: markdownContent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('renders generated images in a horizontal gallery', (
    tester,
  ) async {
    await pumpGallery(
      tester,
      images: const [
        GeneratedImageItem(imageUrl: 'file:///tmp/generated-1.png'),
        GeneratedImageItem(imageUrl: 'file:///tmp/generated-2.png'),
      ],
    );

    expect(find.text('已生成的图片'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ListView && widget.scrollDirection == Axis.horizontal,
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('查看大图'), findsNothing);
    expect(find.byTooltip('保存图片'), findsNWidgets(2));
    expect(find.byTooltip('复制图片链接'), findsNWidgets(2));

    final gallerySize = tester.getSize(find.byType(ListView));
    expect(gallerySize.height, lessThanOrEqualTo(164));
  });

  testWidgets('opens fullscreen viewer when tapping an image', (tester) async {
    await pumpGallery(
      tester,
      images: const [
        GeneratedImageItem(imageUrl: 'file:///tmp/generated-1.png'),
      ],
    );

    final galleryRect = tester.getRect(find.byType(ListView));
    await tester.tapAt(galleryRect.centerLeft + const Offset(74, 0));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('deduplicates images that already appear in markdown', (
    tester,
  ) async {
    await pumpGallery(
      tester,
      markdownContent: '![generated](file:///tmp/generated-1.png)',
      images: const [
        GeneratedImageItem(imageUrl: 'file:///tmp/generated-1.png'),
      ],
    );

    expect(find.text('已生成的图片'), findsNothing);
    expect(find.byType(ListView), findsNothing);
  });
}
