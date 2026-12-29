import 'package:app/core/media/photo_crop_actions.dart';
import 'package:app/core/media/photo_crop_page.dart';
import 'package:app/core/utils/phone_platform.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

// The new photo or none when the person removes the one there
typedef PhotoChoice = ({Uint8List? bytes});

// Null when nothing changes
Future<PhotoChoice?> choosePhoto(
  BuildContext context, {
  required String title,
  required bool canRemove,
  bool circle = false,
  bool frontCamera = false,
}) async {
  final XFile? recovered = await _photoAndroidLost();
  if (!context.mounted) return null;
  final PhotoSource? source = await showPhotoSourceSheet(
    context,
    title: title,
    canRemove: canRemove,
    canRecover: recovered != null,
  );
  if (source == null || !context.mounted) return null;
  if (source == PhotoSource.remove) return (bytes: null);
  final Uint8List? bytes;
  try {
    final XFile? photo = source == PhotoSource.recovered
        ? recovered
        : await _pick(source, frontCamera: frontCamera);
    bytes = await photo?.readAsBytes();
  } on Exception catch (error) {
    debugPrint('The photo was not read: $error');
    if (context.mounted) {
      AppToast.show(context, 'photos.access_failed', kind: ToastKind.error);
    }
    return null;
  }
  if (bytes == null || !context.mounted) return null;
  final Uint8List? cropped = await _crop(context, bytes, circle: circle);
  return cropped == null ? null : (bytes: cropped);
}

// Android may close the app while the camera is open
Future<XFile?> _photoAndroidLost() async {
  if (!runsOnPhone || runsOnIOS) return null;
  try {
    return (await ImagePicker().retrieveLostData()).file;
  } on Exception catch (error) {
    debugPrint('The lost photo was not read: $error');
    return null;
  }
}

Future<XFile?> _pick(PhotoSource source, {required bool frontCamera}) =>
    ImagePicker().pickImage(
      source: source == PhotoSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      preferredCameraDevice: frontCamera
          ? CameraDevice.front
          : CameraDevice.rear,
      maxWidth: 2048,
      imageQuality: 85,
    );

Future<Uint8List?> _crop(
  BuildContext context,
  Uint8List bytes, {
  required bool circle,
}) => Navigator.of(context).push<Uint8List>(
  CupertinoPageRoute<Uint8List>(
    fullscreenDialog: true,
    builder: (_) => PhotoCropPage(bytes: bytes, circle: circle),
  ),
);

Future<PhotoSource?> showPhotoSourceSheet(
  BuildContext context, {
  required String title,
  required bool canRemove,
  required bool canRecover,
}) => showGlassSheet<PhotoSource>(
  context,
  title: title,
  builder: (_) => Column(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      if (canRecover)
        const _SourceTile(
          source: PhotoSource.recovered,
          icon: CupertinoIcons.arrow_counterclockwise,
          label: 'photos.recovered',
        ),
      const _SourceTile(
        source: PhotoSource.camera,
        icon: CupertinoIcons.camera,
        label: 'photos.camera',
      ),
      const _SourceTile(
        source: PhotoSource.library,
        icon: CupertinoIcons.photo,
        label: 'photos.library',
      ),
      if (canRemove)
        const _SourceTile(
          source: PhotoSource.remove,
          icon: CupertinoIcons.trash,
          label: 'photos.remove',
        ),
    ],
  ),
);

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.source,
    required this.icon,
    required this.label,
  });

  final PhotoSource source;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(context.tr(label)),
    onTap: () => Navigator.pop(context, source),
  );
}
