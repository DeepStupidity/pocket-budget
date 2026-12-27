package com.raman.pocket_budget

import android.content.pm.ActivityInfo
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Lock phones (smallest width < 600dp) to portrait so they don't flip
        // horizontally; allow full portrait/landscape/split-screen on tablets.
        requestedOrientation =
            if (resources.configuration.smallestScreenWidthDp < 600) {
                ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            } else {
                ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
            }
    }
}
