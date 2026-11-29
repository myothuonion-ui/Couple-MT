package com.couplemt.app

import io.flutter.embedding.android.FlutterFragmentActivity

/**
 * Extends FlutterFragmentActivity (instead of FlutterActivity) so `local_auth`
 * biometric / device-credential prompts work properly on Android.
 */
class MainActivity : FlutterFragmentActivity()
