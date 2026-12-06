import 'package:flutter/foundation.dart';

bool get isIOSPlatform => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
bool get isAndroidPlatform => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
