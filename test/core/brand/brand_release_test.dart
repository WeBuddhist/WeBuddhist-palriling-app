// What a released app says about itself: its own store page, name and first
// language, never WeBuddhist's in a community app.
import 'package:flutter_pecha/core/brand/brand.dart';
import 'package:flutter_pecha/core/constants/app_config.dart';
import 'package:flutter_pecha/core/l10n/tolgee/tolgee_bridge.dart';
import 'package:flutter_pecha/core/services/app_share/app_share_service.dart';
import 'package:flutter_pecha/core/services/share_url/share_url_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeShortener implements ShareUrlService {
  @override
  Future<String> shorten(String longUrl) async => 'short:$longUrl';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('the store page is the app\'s own', () {
    expect(AppConfig.playStoreUrl, endsWith('?id=${Brand.packageName}'));
  });

  test('sharing the app sends friends to the same app', () async {
    final message = await AppShareService(
      shareUrlService: _FakeShortener(),
    ).buildShareMessage('Hi');
    expect(
      message,
      Brand.id == 'webuddhist'
          ? 'Hi\n\nshort:${AppConfig.airbridgeTrackingLink}'
          : 'Hi\n\n${AppConfig.playStoreUrl}',
    );
  });

  test('a fresh install starts in the first language listed', () {
    expect(Brand.defaultLanguage, Brand.languagesSetting.split(',').first);
  });

  group('texts naming WeBuddhist', () {
    String branded(
      String key, {
      String brandId = 'example',
      Map<String, Object> args = const {},
    }) => TolgeeBridge.branded(
      key,
      'On WeBuddhist',
      args: args,
      brandId: brandId,
      appName: 'Example',
    );

    test('name the community app', () {
      expect(branded('share_plan_subject'), 'On Example');
    });

    test('stay as they are in WeBuddhist', () {
      expect(
        branded('share_plan_subject', brandId: 'webuddhist'),
        'On WeBuddhist',
      );
    });

    test('stay when they are about the shared account or team', () {
      expect(branded('email_login_subtitle'), 'On WeBuddhist');
      expect(branded('help_contact_footer'), 'On WeBuddhist');
    });

    test('keep a space\'s own name', () {
      expect(
        branded('community_about', args: {'name': 'WeBuddhist'}),
        'On WeBuddhist',
      );
    });
  });
}
