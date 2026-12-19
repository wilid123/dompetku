package com.wildan.dompetku;

import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Rect;
import android.net.Uri;
import android.provider.Settings;
import android.widget.Toast;
import com.google.mlkit.vision.common.InputImage;
import com.google.mlkit.vision.text.Text;
import com.google.mlkit.vision.text.TextRecognition;
import com.google.mlkit.vision.text.TextRecognizer;
import com.google.mlkit.vision.text.latin.TextRecognizerOptions;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import org.json.JSONArray;
import java.util.HashMap;
import java.util.Map;

public class MainActivity extends FlutterActivity {
    // The exported activity never accepts image data or commands from Intent extras.
    private static Map<String, Object> pending;
    static boolean visible;
    static volatile String ocrStatus = "belum dicoba";

    static void open(Context context, String action, byte[] image) {
        Map<String, Object> item = new HashMap<>();
        item.put("action", action);
        if (image != null) item.put("image", image);
        pending = item;
        new android.os.Handler(context.getMainLooper()).postDelayed(() -> {
            if (pending == item) pending = null;
            item.clear();
        }, 30000);
        context.startActivity(new Intent(context, QuickEntryActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK));
    }

    @Override protected void onStart() {
        super.onStart();
        visible = true;
        BubbleService.refresh();
    }

    @Override protected void onStop() {
        super.onStop();
        visible = false;
        BubbleService.refresh();
    }

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "dompetku/scan")
            .setMethodCallHandler((call, result) -> {
                try {
                    switch (call.method) {
                        case "recognize":
                            recognize((byte[]) call.arguments, result);
                            break;
                        case "status":
                            result.success(BubbleService.status(this));
                            break;
                        case "permission":
                            startActivity(new Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:" + getPackageName())));
                            result.success(null);
                            break;
                        case "configure":
                            getSharedPreferences("scan", 0).edit()
                                .putInt("size", (int) call.argument("size"))
                                .putFloat("opacity", ((Number) call.argument("opacity")).floatValue())
                                .putBoolean("snap", (boolean) call.argument("snap")).apply();
                            BubbleService.toggle(this, (boolean) call.argument("enabled"));
                            result.success(null);
                            break;
                        case "take":
                            if (!(this instanceof QuickEntryActivity)) {
                                result.success(null);
                                break;
                            }
                            result.success(pending);
                            if (pending != null) pending.clear();
                            pending = null;
                            break;
                        case "saved":
                            Toast.makeText(this, "Transaksi tersimpan", Toast.LENGTH_SHORT).show();
                            result.success(null);
                            break;
                        case "return":
                            result.success(null);
                            if (this instanceof QuickEntryActivity) finishAndRemoveTask();
                            break;
                        default:
                            result.notImplemented();
                    }
                } catch (RuntimeException e) {
                    result.error("scan", e.getClass().getSimpleName(), null);
                }
            });
    }

    private void recognize(byte[] data, MethodChannel.Result result) {
        ocrStatus = "memproses";
        new Thread(() -> {
            try {
                Bitmap bitmap = BitmapFactory.decodeByteArray(data, 0, data.length);
                if (bitmap == null) throw new IllegalArgumentException();
                double w = bitmap.getWidth(), h = bitmap.getHeight();
                TextRecognizer reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS);
                reader.process(InputImage.fromBitmap(bitmap, 0)).addOnCompleteListener(task -> {
                    try {
                        Text text = task.getResult();
                        JSONArray lines = new JSONArray();
                        for (Text.TextBlock block : text.getTextBlocks()) {
                            for (Text.Line line : block.getLines()) {
                                JSONArray row = new JSONArray();
                                for (Text.Element word : line.getElements()) {
                                    Rect box = word.getBoundingBox();
                                    if (box == null) continue;
                                    row.put(new JSONArray().put(word.getText())
                                        .put(box.left/w).put(box.top/h).put(box.right/w).put(box.bottom/h));
                                }
                                lines.put(row);
                            }
                        }
                        ocrStatus = lines.length() == 0 ? "tanpa teks" : "berhasil";
                        result.success(lines.toString());
                    } catch (Exception e) {
                        ocrStatus = "gagal";
                        result.error("ocr", "Teks tidak terbaca", null);
                    } finally {
                        reader.close();
                        bitmap.recycle();
                    }
                });
            } catch (RuntimeException e) {
                ocrStatus = "gambar tidak terbaca";
                result.error("ocr", "Gambar tidak terbaca", null);
            }
        }, "receipt-ocr").start();
    }
}
