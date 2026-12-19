package com.wildan.dompetku;

import android.app.PendingIntent;
import android.content.Intent;
import android.os.Build;
import android.service.quicksettings.Tile;
import android.service.quicksettings.TileService;

public class QuickScanTile extends TileService {
    @Override public void onStartListening() {
        super.onStartListening();
        Tile tile = getQsTile();
        if (tile == null) return;
        tile.setState(Boolean.TRUE.equals(BubbleService.status(this).get("enabled"))
            ? Tile.STATE_ACTIVE : Tile.STATE_INACTIVE);
        tile.updateTile();
    }
    @Override public void onClick() {
        super.onClick();
        Runnable launch = () -> {
            Intent i = new Intent(this, CaptureActivity.class).setAction("toggle")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            if (Build.VERSION.SDK_INT >= 34) {
                startActivityAndCollapse(PendingIntent.getActivity(this, 0, i, PendingIntent.FLAG_IMMUTABLE));
            } else startActivityAndCollapse(i);
        };
        if (isLocked()) unlockAndRun(launch); else launch.run();
    }
}
