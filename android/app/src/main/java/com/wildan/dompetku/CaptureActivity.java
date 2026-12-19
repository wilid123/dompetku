package com.wildan.dompetku;

import android.app.Activity;
import android.content.Intent;
import android.media.projection.MediaProjectionManager;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.widget.Toast;

// A separate translucent task leaves the receipt visible behind Android's consent prompt.
public class CaptureActivity extends Activity {
    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        if (saved != null) return;
        if ("toggle".equals(getIntent().getAction())) {
            if (Settings.canDrawOverlays(this)) {
                boolean enabled = Boolean.TRUE.equals(BubbleService.status(this).get("enabled"));
                BubbleService.toggle(this,!enabled);
            } else {
                Toast.makeText(this,"Aktifkan izin di Lainnya → Quick Scan",Toast.LENGTH_LONG).show();
            }
            finishAndRemoveTask();
            return;
        }
        try {
            CaptureService.lastStatus = "menunggu izin";
            MediaProjectionManager manager = getSystemService(MediaProjectionManager.class);
            startActivityForResult(manager.createScreenCaptureIntent(), 42);
        } catch (RuntimeException e) {
            CaptureService.lastStatus = "izin tidak tersedia";
            BubbleService.captureDone();
            finishAndRemoveTask();
        }
    }

    @Override protected void onActivityResult(int code, int result, Intent data) {
        super.onActivityResult(code,result,data);
        if (code != 42) return;
        if (result == RESULT_OK && data != null) {
            Intent i = new Intent(this,CaptureService.class).putExtra("session",data);
            try {
                if (Build.VERSION.SDK_INT >= 26) startForegroundService(i); else startService(i);
            } catch (RuntimeException e) {
                CaptureService.lastStatus = "layanan tidak tersedia";
                BubbleService.captureDone();
                Toast.makeText(this,"Pemindaian tidak tersedia",Toast.LENGTH_SHORT).show();
            }
        } else {
            CaptureService.lastStatus = "dibatalkan";
            BubbleService.captureDone();
        }
        finishAndRemoveTask();
    }
}
