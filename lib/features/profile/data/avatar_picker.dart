import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class PickedAvatar {
  const PickedAvatar({required this.bytes, required this.filename});

  final List<int> bytes;
  final String filename;
}

/// Narrow contract so avatar flows are testable without the platform channel.
abstract interface class AvatarPicker {
  Future<PickedAvatar?> pick();
}

class ImagePickerAvatarPicker implements AvatarPicker {
  ImagePickerAvatarPicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedAvatar?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (file == null) return null;
    return PickedAvatar(bytes: await file.readAsBytes(), filename: file.name);
  }
}

final avatarPickerProvider = Provider<AvatarPicker>((ref) {
  return ImagePickerAvatarPicker();
});
