import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

abstract interface class PhotoSource {
  /// 앱에서 바로 사진을 찍을 수 있는 기기인지.
  bool get hasCamera;

  /// 사용자가 취소하면 null. 사진을 가져오지 못하면 [PhotoException]을 던진다.
  Future<Uint8List?> pick({required bool fromCamera});
}

/// 사용자에게 보여줄 메시지를 담은 사진 오류.
class PhotoException implements Exception {
  const PhotoException(this.message);

  final String message;
}

class DevicePhotoSource implements PhotoSource {
  const DevicePhotoSource();

  static const _failed = '사진을 가져오지 못했어요.';

  @override
  bool get hasCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<Uint8List?> pick({required bool fromCamera}) async {
    try {
      final file = await ImagePicker().pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        // 화면에 보기 충분한 크기로 줄여 올리는 시간과 저장 공간을 아낀다.
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      return await file?.readAsBytes();
    } on PlatformException catch (e) {
      throw PhotoException(
        e.code.contains('access_denied')
            ? '사진 권한이 꺼져 있어요. 설정에서 허용해 주세요.'
            : _failed,
      );
    } catch (_) {
      // 웹에서는 브라우저 오류가 Exception이 아닌 값으로 오기도 한다.
      throw const PhotoException(_failed);
    }
  }
}
