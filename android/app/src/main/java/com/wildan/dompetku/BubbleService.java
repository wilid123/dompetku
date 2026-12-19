package com.wildan.dompetku;

import android.app.*;
import android.content.*;
import android.graphics.Color;
import android.graphics.PixelFormat;
import android.graphics.drawable.GradientDrawable;
import android.os.*;
import android.provider.Settings;
import android.util.DisplayMetrics;
import android.view.*;
import android.widget.*;
import java.util.HashMap;
import java.util.Map;

public class BubbleService extends Service {
    private static BubbleService active;
    private WindowManager windows;
    private WindowManager.LayoutParams layout;
    private ImageButton button;
    private TextView close;
    private LinearLayout menu;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private boolean capturing, dragging;
    private int size, maxX, maxY;
    private float x0, y0;
    private int startX, startY;

    static void toggle(Context context, boolean enable) {
        Intent i = new Intent(context, BubbleService.class);
        if (!enable) {
            context.stopService(i);
            return;
        }
        if (!Settings.canDrawOverlays(context)) throw new SecurityException();
        if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(i);
        else context.startService(i);
    }

    static Map<String, Object> status(Context context) {
        SharedPreferences p = context.getSharedPreferences("scan", 0);
        Map<String,Object> data = new HashMap<>();
        data.put("allowed", Settings.canDrawOverlays(context));
        data.put("enabled", active != null);
        data.put("api", Build.VERSION.SDK_INT);
        data.put("capture", CaptureService.lastStatus);
        data.put("ocr", MainActivity.ocrStatus);
        data.put("opacity", (double)p.getFloat("opacity", .6f));
        data.put("size", p.getInt("size", 48));
        data.put("snap", p.getBoolean("snap", true));
        return data;
    }

    static void refresh() {
        BubbleService s = active;
        if (s == null || s.button == null) return;
        boolean hide = MainActivity.visible || s.capturing;
        s.button.setVisibility(hide ? View.GONE : View.VISIBLE);
        if (hide) s.dismissExtras();
    }

    static void captureDone() {
        if (active != null) active.capturing = false;
        refresh();
    }

    static Notification notification(Service service, String message) {
        String channel = "quick_scan";
        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= 26) {
            service.getSystemService(NotificationManager.class).createNotificationChannel(
                new NotificationChannel(channel, "Quick Scan", NotificationManager.IMPORTANCE_LOW));
            builder = new Notification.Builder(service, channel);
        } else builder = new Notification.Builder(service);
        Intent stop = new Intent(service, service.getClass()).setAction("stop");
        PendingIntent action = PendingIntent.getService(service, 1, stop,
            PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        return builder.setSmallIcon(R.drawable.ic_scan).setContentTitle("Dompetku · Quick Scan")
            .setContentText(message).setOngoing(true)
            .addAction(new Notification.Action.Builder(null,"Hentikan",action).build()).build();
    }

    @Override public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent == null || "stop".equals(intent.getAction()) || !Settings.canDrawOverlays(this)) {
            stopSelf();
            return START_NOT_STICKY;
        }
        startForeground(201, notification(this,"Tombol melayang aktif"));
        active = this;
        windows = getSystemService(WindowManager.class);
        try {
            createBubble();
            refresh();
        } catch (RuntimeException e) {
            stopSelf();
            Toast.makeText(this,"Tombol melayang tidak tersedia",Toast.LENGTH_SHORT).show();
        }
        return START_NOT_STICKY;
    }

    private SharedPreferences prefs() { return getSharedPreferences("scan", 0); }
    private int dp(int n) { return Math.round(getResources().getDisplayMetrics().density*n); }
    private WindowManager.LayoutParams params(int w, int h) {
        int type = Build.VERSION.SDK_INT >= 26 ?
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY : WindowManager.LayoutParams.TYPE_PHONE;
        WindowManager.LayoutParams p = new WindowManager.LayoutParams(w, h, type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE, PixelFormat.TRANSLUCENT);
        p.gravity = Gravity.TOP | Gravity.LEFT;
        return p;
    }

    private void createBubble() {
        removeViews();
        DisplayMetrics dm = getResources().getDisplayMetrics();
        size = dp(prefs().getInt("size",48));
        maxX = Math.max(0,dm.widthPixels-size);
        maxY = Math.max(0,dm.heightPixels-size-dp(34));
        layout = params(size,size);
        layout.x = Math.round(maxX*prefs().getFloat("x",1f));
        layout.y = Math.round(maxY*prefs().getFloat("y",.5f));
        button = new ImageButton(this);
        button.setContentDescription("Pindai nominal. Tahan untuk menu.");
        button.setImageResource(R.drawable.ic_scan);
        GradientDrawable bg = new GradientDrawable();
        bg.setShape(GradientDrawable.OVAL);
        bg.setColor(Color.WHITE);
        bg.setStroke(dp(1), Color.rgb(218,223,230));
        button.setColorFilter(Color.rgb(80,91,107));
        button.setBackground(bg);
        button.setAlpha(prefs().getFloat("opacity",.6f));
        button.setOnClickListener(v -> {
            if (menu != null) { dismissExtras(); return; }
            try {
                startActivity(new Intent(this, CaptureActivity.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
                capturing = true;
                refresh();
            } catch (RuntimeException error) {
                captureDone();
                Toast.makeText(this,"Gunakan pilihan gambar di Dompetku",Toast.LENGTH_SHORT).show();
            }
        });
        button.setOnLongClickListener(v -> { toggleMenu(); return true; });
        button.setOnTouchListener((v,e) -> touch(e));
        windows.addView(button, layout);
    }

    private final Runnable hold = () -> button.performLongClick();
    private boolean touch(MotionEvent event) {
        float x = event.getRawX(), y = event.getRawY();
        switch(event.getActionMasked()) {
            case MotionEvent.ACTION_DOWN:
                x0 = x; y0 = y; startX = layout.x; startY = layout.y;
                dragging = false;
                button.setAlpha(1f);
                handler.postDelayed(hold, ViewConfiguration.getLongPressTimeout());
                held = false;
                break;
            case MotionEvent.ACTION_MOVE:
                if (held) break;
                if (!dragging && Math.hypot(x-x0,y-y0) > ViewConfiguration.get(this).getScaledTouchSlop()) {
                    dragging = true;
                    handler.removeCallbacks(hold);
                    dismissExtras();
                    close = new TextView(this);
                    close.setGravity(Gravity.CENTER);
                    close.setText("×  Matikan");
                    close.setTextColor(Color.WHITE);
                    close.setBackgroundColor(Color.rgb(185,28,28));
                    WindowManager.LayoutParams p = params(dp(120),dp(48));
                    p.gravity = Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL;
                    p.flags |= WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE;
                    windows.addView(close,p);
                }
                if (dragging) {
                    layout.x = Math.min(maxX, Math.max(0, startX+Math.round(x-x0)));
                    layout.y = Math.min(maxY, Math.max(0, startY+Math.round(y-y0)));
                    windows.updateViewLayout(button,layout);
                }
                break;
            case MotionEvent.ACTION_CANCEL:
            case MotionEvent.ACTION_UP:
                handler.removeCallbacks(hold);
                button.setAlpha(prefs().getFloat("opacity",.6f));
                boolean up = event.getActionMasked() == MotionEvent.ACTION_UP;
                if (dragging) {
                    int[] location = new int[2];
                    if (close != null) close.getLocationOnScreen(location);
                    boolean drop = close != null && y >= location[1] && x >= location[0] && x <= location[0]+close.getWidth();
                    dismissExtras();
                    if (up && drop) { stopSelf(); break; }
                    if (prefs().getBoolean("snap",true)) layout.x = layout.x < maxX/2 ? 0 : maxX;
                    windows.updateViewLayout(button,layout);
                    prefs().edit().putFloat("x",layout.x/(float)Math.max(1,maxX))
                        .putFloat("y",layout.y/(float)Math.max(1,maxY)).apply();
                } else if (up && !held) button.performClick();
                break;
        }
        return true;
    }

    private boolean held;
    private void toggleMenu() {
        held = true;
        if (menu != null) { dismissExtras(); return; }
        menu = new LinearLayout(this);
        menu.setOrientation(LinearLayout.VERTICAL);
        menu.setBackgroundColor(Color.WHITE);
        menuItem("Pindai nominal", () -> button.performClick());
        menuItem("+ Pemasukan", () -> MainActivity.open(this,"income",null));
        menuItem("− Pengeluaran", () -> MainActivity.open(this,"expense",null));
        menuItem("Buka Dompetku", () -> startActivity(new Intent(this,MainActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)));
        menuItem("Matikan", this::stopSelf);
        WindowManager.LayoutParams p = params(dp(172),WindowManager.LayoutParams.WRAP_CONTENT);
        p.x = layout.x < maxX/2 ? layout.x+size : layout.x-dp(172);
        p.y = Math.max(0,Math.min(maxY-dp(230),layout.y-dp(90)));
        windows.addView(menu,p);
    }

    private void menuItem(String label, Runnable action) {
        TextView item = new TextView(this);
        item.setGravity(Gravity.CENTER);
        item.setTextColor(Color.rgb(15,23,42));
        item.setTextSize(15);
        item.setText(label);
        item.setOnClickListener(v -> { dismissExtras(); action.run(); });
        menu.addView(item, new LinearLayout.LayoutParams(-1, dp(46)));
    }

    private void dismissExtras() {
        if (menu != null && menu.isAttachedToWindow()) windows.removeView(menu);
        if (close != null && close.isAttachedToWindow()) windows.removeView(close);
        menu = null; close = null;
    }

    private void removeViews() {
        handler.removeCallbacks(hold);
        dismissExtras();
        if (button != null && button.getParent() != null) windows.removeView(button);
    }

    @Override public void onConfigurationChanged(android.content.res.Configuration config) {
        super.onConfigurationChanged(config);
        if (active == this) { createBubble(); refresh(); }
    }

    @Override public void onDestroy() {
        active = null;
        removeViews();
        super.onDestroy();
    }
    @Override public IBinder onBind(Intent i) { return null; }
}
