import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollless/shared/assets.dart';
import 'package:scrollless/shared/widgets/tracked_app_logo.dart';

void main() {
  test('resolves Instagram and TikTok assets by packageName or appName', () {
    expect(
      TrackedAppLogo.assetFor(packageName: 'com.instagram.android'),
      AppAssets.logoInstagram,
    );
    expect(
      TrackedAppLogo.assetFor(appName: 'Instagram'),
      AppAssets.logoInstagram,
    );
    expect(
      TrackedAppLogo.assetFor(packageName: 'com.zhiliaoapp.musically'),
      AppAssets.logoTikTok,
    );
    expect(
      TrackedAppLogo.assetFor(packageName: 'com.ss.android.ugc.trill'),
      AppAssets.logoTikTok,
    );
    expect(TrackedAppLogo.assetFor(appName: 'TikTok'), AppAssets.logoTikTok);
    expect(TrackedAppLogo.assetFor(packageName: 'com.example.other'), isNull);
  });

  testWidgets(
    'renders brand images for Instagram and TikTok and fallback icon',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                TrackedAppLogo(packageName: 'com.instagram.android'),
                TrackedAppLogo(packageName: 'com.zhiliaoapp.musically'),
                TrackedAppLogo(packageName: 'com.example.other'),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsNWidgets(2));
      expect(find.byIcon(Icons.apps_rounded), findsOneWidget);
    },
  );
}
