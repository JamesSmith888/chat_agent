import 'dart:convert';
import 'dart:io';

import 'package:chat_agent/core/services/desktop_tool_executor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DesktopToolExecutor.httpRequest', () {
    test('fetches a text json response', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'value': 'uat-config'}));
        await request.response.close();
      });

      final result = await DesktopToolExecutor.httpRequest({
        'url':
            'http://${server.address.host}:${server.port}/apollo?key=feature',
      });

      expect(result['ok'], isTrue);
      final data = result['data'] as Map<String, dynamic>;
      expect(data['status'], 200);
      expect(data['body'], contains('uat-config'));
      expect(data['bytes'], greaterThan(0));
    });

    test('rejects sensitive request headers before network access', () async {
      final result = await DesktopToolExecutor.httpRequest({
        'url': 'http://127.0.0.1:9/apollo',
        'headers': {'Authorization': 'Bearer secret'},
      });

      expect(result['ok'], isFalse);
      expect(result['error'], contains('sensitive header'));
    });

    test('accepts request headers encoded as a json object string', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({'accept': request.headers.value('x-test-accept')}),
        );
        await request.response.close();
      });

      final result = await DesktopToolExecutor.httpRequest({
        'url': 'http://${server.address.host}:${server.port}/graylog',
        'headers': jsonEncode({'X-Test-Accept': 'json-string-ok'}),
      });

      expect(result['ok'], isTrue);
      final data = result['data'] as Map<String, dynamic>;
      expect(data['body'], contains('json-string-ok'));
    });

    test('rejects env-backed auth when the desktop env var is missing', () async {
      final result = await DesktopToolExecutor.httpRequest({
        'url': 'http://127.0.0.1:9/graylog',
        'allowed_hosts': ['127.0.0.1'],
        'auth_from_env': {
          'type': 'bearer',
          'token_env': 'CHAT_AGENT_TEST_MISSING_TOKEN_FOR_GRAYLOG',
        },
      });

      expect(result['ok'], isFalse);
      expect(result['error'], contains('missing env var'));
      expect(result['error'], isNot(contains('Bearer')));
    });
  });

  group('DesktopToolExecutor.checkEnvironment', () {
    test('reports missing env vars without values', () async {
      final result = await DesktopToolExecutor.checkEnvironment({
        'names': ['CHAT_AGENT_TEST_MISSING_TOKEN_FOR_GRAYLOG'],
      });

      expect(result['ok'], isTrue);
      final data = result['data'] as Map<String, dynamic>;
      expect(data['source'], 'desktop_process_env');
      final items = data['items'] as List<dynamic>;
      expect(items.single['name'], 'CHAT_AGENT_TEST_MISSING_TOKEN_FOR_GRAYLOG');
      expect(items.single['present'], isFalse);
      expect(items.single.containsKey('value'), isFalse);
    });
  });
}
