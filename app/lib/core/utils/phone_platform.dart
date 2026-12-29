import 'package:flutter/foundation.dart';

bool get runsOnPhone =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android);

bool get runsOnIOS => defaultTargetPlatform == TargetPlatform.iOS;
