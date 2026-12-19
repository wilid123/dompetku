package com.wildan.dompetku;

import android.app.Activity;
import android.app.Service;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.PixelFormat;
import android.hardware.display.DisplayManager;
import android.hardware.display.VirtualDisplay;
import android.media.Image;
import android.media.ImageReader;
import android.media.projection.MediaProjection;
import android.media.projection.MediaProjectionManager;
import android.os.*;
import android.util.DisplayMetrics;
import android.view.WindowManager;
import android.widget.Toast;
import java.io.ByteArrayOutputStream;

public class CaptureService extends Service {
    static String lastStatus = "belum dicoba";
    private final Handler handler = new Handler(Looper.getMainLooper());
    private MediaProjection projection;
    private ImageReader reader;
    private VirtualDisplay display;
    private boolean finished;
    private final MediaProjection.Callback callback = new MediaProjection.Callback() {
        @Override public void onStop() { finish(null); }
    };

    @Override public int onStartCommand(Intent intent,int flags,int startId) {
        if (intent == null || "stop".equals(intent.getAction())) {
            finish(null);
            return START_NOT_STICKY;
        }
        if (projection != null || finished) return START_NOT_STICKY;
        lastStatus = "memproses";
        try {
            startForeground(202,BubbleService.notification(this,"Mengambil satu gambar layar"));
            Intent token = intent.getParcelableExtra("session");
            projection = getSystemService(MediaProjectionManager.class)
                .getMediaProjection(Activity.RESULT_OK,token);
            projection.registerCallback(callback, handler);
            // Let the system permission dialog disappear before requesting the frame.
            handler.postDelayed(this::requestFrame, 450);
            handler.postDelayed(() -> finish(null), 9000);
        } catch (RuntimeException e) { finish(null); }
        return START_NOT_STICKY;
    }

    private void requestFrame() {
        try {
            DisplayMetrics dm = new DisplayMetrics();
            getSystemService(WindowManager.class).getDefaultDisplay().getRealMetrics(dm);
            float scale = Math.min(1f,2400f / Math.max(dm.widthPixels,dm.heightPixels));
            int w = Math.round(dm.widthPixels*scale);
            int h = Math.round(dm.heightPixels*scale);
            reader = ImageReader.newInstance(w,h,PixelFormat.RGBA_8888,2);
            reader.setOnImageAvailableListener(this::takeFrame, handler);
            display = projection.createVirtualDisplay("Dompetku",w,h,dm.densityDpi,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,reader.getSurface(),null,handler);
        } catch (RuntimeException e) { finish(null); }
    }

    private void takeFrame(ImageReader source) {
        if (finished || reader == null) return;
        Bitmap image;
        try (Image frame = source.acquireLatestImage()) {
            if (frame == null) return;
            Image.Plane plane = frame.getPlanes()[0];
            int stride = plane.getRowStride()/plane.getPixelStride();
            Bitmap raw = Bitmap.createBitmap(stride,frame.getHeight(),Bitmap.Config.ARGB_8888);
            raw.copyPixelsFromBuffer(plane.getBuffer());
            image = Bitmap.createBitmap(raw,0,0,frame.getWidth(),frame.getHeight());
            if (image != raw) raw.recycle();
        } catch (RuntimeException e) {
            finish(null);
            return;
        }
        releaseProjection();
        new Thread(() -> {
            ByteArrayOutputStream bytes = new ByteArrayOutputStream();
            boolean ok = false;
            try {
                // A protected window can leave only the status bar visible.
                boolean visible = false;
                for (int y=image.getHeight()/8; y<image.getHeight()*7/8 && !visible; y+=8) {
                    for (int x=0; x<image.getWidth(); x+=8) {
                        if ((image.getPixel(x,y) & 0xffffff) != 0) { visible=true; break; }
                    }
                }
                ok = visible && image.compress(Bitmap.CompressFormat.PNG,100,bytes);
            } finally {
                image.recycle();
                byte[] result = ok ? bytes.toByteArray() : null;
                handler.post(() -> finish(result));
            }
        },"receipt-image").start();
    }

    private void releaseProjection() {
        if (display != null) { display.release(); display = null; }
        if (reader != null) { reader.close(); reader = null; }
        if (projection != null) {
            projection.unregisterCallback(callback);
            projection.stop();
            projection = null;
        }
    }

    private void finish(byte[] image) {
        if (finished) return;
        finished = true;
        handler.removeCallbacksAndMessages(null);
        releaseProjection();
        BubbleService.captureDone();
        lastStatus = image == null ? "layar tidak terbaca" : "berhasil";
        if (image == null) {
            Toast.makeText(this,"Layar tidak terbaca. Gunakan gambar bukti atau catat manual.",Toast.LENGTH_LONG).show();
        } else {
            MainActivity.open(this,"scan",image);
        }
        stopSelf();
    }

    @Override public void onDestroy() {
        finished = true;
        handler.removeCallbacksAndMessages(null);
        releaseProjection();
        BubbleService.captureDone();
        super.onDestroy();
    }
    @Override public IBinder onBind(Intent i) { return null; }
}
