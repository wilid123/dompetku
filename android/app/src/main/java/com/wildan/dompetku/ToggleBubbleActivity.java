package com.wildan.dompetku;

import android.app.Activity;
import android.os.Bundle;
import android.provider.Settings;
import android.widget.Toast;

public class ToggleBubbleActivity extends Activity {
    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        if (saved == null) {
            if (Settings.canDrawOverlays(this)) {
                boolean enabled = Boolean.TRUE.equals(BubbleService.status(this).get("enabled"));
                BubbleService.toggle(this, !enabled);
            } else {
                Toast.makeText(this, "Aktifkan izin di Lainnya → Quick Scan", Toast.LENGTH_LONG).show();
            }
        }
        finishAndRemoveTask();
    }
}
