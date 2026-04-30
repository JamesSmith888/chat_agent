// Unit tests for the ``generated_image`` SSE event side-channel
// (constraint #16 in chat_agent/AGENTS.md / constraint #116 server-side).
//
// We cover (a) ``GeneratedImageItem`` JSON round-trip — the persisted
// shape that lives in conversation_repository.dart — and (b) the
// markdown-URL extraction regex that drives ``_GeneratedImagesGallery``
// dedup, which guards against double-rendering when the LLM did inline
// the markdown image line.

import 'package:flutter_test/flutter_test.dart';

import 'package:chat_agent/features/chat/domain/chat_message.dart';

void main() {
  group('GeneratedImageItem', () {
    test('round-trips a fully populated payload', () {
      const item = GeneratedImageItem(
        imageUrl: 'file:///tmp/out.png',
        prompt: 'a watercolour fox',
        model: 'image-01',
        aspectRatio: '1:1',
        cached: true,
      );

      final json = item.toJson();
      final restored = GeneratedImageItem.fromJson(json);

      expect(restored.imageUrl, item.imageUrl);
      expect(restored.prompt, item.prompt);
      expect(restored.model, item.model);
      expect(restored.aspectRatio, item.aspectRatio);
      expect(restored.cached, item.cached);
    });

    test('omits empty optional fields in toJson', () {
      const item = GeneratedImageItem(imageUrl: 'file:///tmp/out.png');
      final json = item.toJson();
      expect(json.keys.toSet(), {'image_url'});
    });

    test('parses fromJson with missing optional fields', () {
      final restored = GeneratedImageItem.fromJson({
        'image_url': 'https://cdn.example.com/x.png',
      });
      expect(restored.imageUrl, 'https://cdn.example.com/x.png');
      expect(restored.prompt, '');
      expect(restored.model, '');
      expect(restored.aspectRatio, '');
      expect(restored.cached, false);
    });
  });

  group('markdown image URL extraction (gallery dedup)', () {
    // Mirrors `_generatedImageMarkdownUrlRegex` in chat_page.dart.
    final regex = RegExp(r'!\[[^\]]*\]\(([^)\s]+)');

    Set<String> extract(String text) {
      return {
        for (final m in regex.allMatches(text))
          if (m.group(1) != null && m.group(1)!.isNotEmpty) m.group(1)!,
      };
    }

    test('extracts a single inlined image URL', () {
      const md = 'Done!\n\n![generated](file:///tmp/a.png)\n\nEnjoy.';
      expect(extract(md), {'file:///tmp/a.png'});
    });

    test('extracts multiple inlined URLs', () {
      const md =
          '![one](file:///tmp/1.png) some text ![two](https://cdn/2.png)';
      expect(extract(md), {'file:///tmp/1.png', 'https://cdn/2.png'});
    });

    test('handles markdown with title segment', () {
      const md = '![alt](file:///tmp/3.png "title here")';
      expect(extract(md), {'file:///tmp/3.png'});
    });

    test('returns empty set when LLM dropped the markdown line', () {
      const md = '生成的图片已成功保存到本地…';
      expect(extract(md), isEmpty);
    });
  });
}
