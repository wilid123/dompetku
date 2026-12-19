package com.wildan.dompetku;

import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode;

public class QuickEntryActivity extends MainActivity {
    @Override protected BackgroundMode getBackgroundMode() {
        return BackgroundMode.transparent;
    }

    @Override public String getDartEntrypointFunctionName() {
        return "floatingEntry";
    }
}
