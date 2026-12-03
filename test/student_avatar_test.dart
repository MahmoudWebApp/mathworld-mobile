import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mathworld_mobile/config/math_avatar_artwork.dart';
import 'package:mathworld_mobile/widgets/student_customization.dart';

void main() {
  test('default is the first approved math character', () {
    expect(mathAvatarArtwork.keys.first, defaultMathAvatarKey);
    expect(resolveMathAvatarKey(null), defaultMathAvatarKey);
    expect(resolveMathAvatarKey('invalid'), defaultMathAvatarKey);
    expect(resolveMathAvatarKey('pi'), 'pi');
  });
  testWidgets('renders default and explicit avatars as bundled SVGs', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:Row(children:[
      StudentAvatar(), StudentAvatar(avatarKey:'pi'), StudentAvatar(avatarKey:'invalid'),
    ]))));
    expect(find.byKey(const ValueKey('math-avatar-circle')), findsNWidgets(2));
    expect(find.byKey(const ValueKey('math-avatar-pi')), findsOneWidget);
    expect(find.byType(SvgPicture), findsNWidgets(3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
