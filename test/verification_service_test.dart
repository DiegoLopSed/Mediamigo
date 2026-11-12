import 'package:flutter_test/flutter_test.dart';
import 'package:mediamigo/models/enums/verification_channel.dart';
import 'package:mediamigo/services/verification/local_dev_verification_api.dart';
import 'package:mediamigo/services/verification/verification_config.dart';
import 'package:mediamigo/services/verification_service.dart';

void main() {
  setUp(() {
    VerificationConfig.useLocalDev = true;
    VerificationService.instance.clear();
  });

  tearDown(() {
    VerificationConfig.clearOverrides();
    VerificationService.instance.clear();
  });

  test('sendCode + verifyCode acepta 123456 con la misma instancia de API', () async {
    final send = await VerificationService.instance.sendCode('5512345678');
    expect(send.success, isTrue);
    expect(send.sessionId, isNotNull);

    final verify = await VerificationService.instance.verifyCode(
      LocalDevVerificationApi.devCode,
      phone: '5512345678',
    );
    expect(verify.isVerified, isTrue);
    expect(verify.contact, '5512345678');
  });

  test('sendCodeForChannel rechaza canales distintos a SMS', () async {
    final send = await VerificationService.instance.sendCodeForChannel(
      contact: 'test@ejemplo.com',
      channel: VerificationChannel.email,
    );
    expect(send.success, isFalse);
    expect(send.message, contains('SMS'));
  });

  test('verifyCode rechaza código incorrecto', () async {
    await VerificationService.instance.sendCodeForChannel(
      contact: '5512345678',
      channel: VerificationChannel.sms,
    );

    final verify = await VerificationService.instance.verifyCode(
      '000000',
      phone: '5512345678',
    );
    expect(verify.success, isFalse);
    expect(verify.isVerified, isFalse);
  });
}
