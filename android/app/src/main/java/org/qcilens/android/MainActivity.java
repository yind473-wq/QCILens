package org.qcilens.android;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.content.Context;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.net.ConnectivityManager;
import android.net.NetworkCapabilities;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.telephony.TelephonyManager;
import android.telephony.SubscriptionManager;
import android.view.View;
import android.widget.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import org.json.*;

public final class MainActivity extends Activity {
    private TextView network, values, status, history;
    private Button rootButton;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final AtomicBoolean reading = new AtomicBoolean(false);
    private boolean destroyed;
    private JSONArray records = new JSONArray();
    private final Runnable tick = new Runnable() {
        public void run() {
            refreshNetwork();
            handler.postDelayed(this, 5000);
        }
    };

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        try { records = new JSONArray(getPreferences(MODE_PRIVATE).getString("history", "[]")); }
        catch (JSONException ignored) {}
        ScrollView scroll = new ScrollView(this);
        LinearLayout panel = new LinearLayout(this);
        panel.setOrientation(LinearLayout.VERTICAL);
        panel.setPadding(dp(20), dp(20), dp(20), dp(20));
        panel.setBackgroundColor(Color.rgb(245,249,251));
        scroll.addView(panel);
        scroll.setOnApplyWindowInsetsListener((v, insets) -> {
            v.setPadding(insets.getSystemWindowInsetLeft(), insets.getSystemWindowInsetTop(),
                insets.getSystemWindowInsetRight(), insets.getSystemWindowInsetBottom());
            return insets;
        });
        setContentView(scroll);
        scroll.requestApplyInsets();
        text(panel, "QCI Lens · Android", 30);
        text(panel, "实验性蜂窝 QoS 观测器", 15);
        network = text(panel, "网络：检测中", 20);
        values = text(panel, "QCI / 5QI：未获取", 26);
        status = text(panel, "普通 Android API 不提供通用 QCI/5QI 查询。", 15);
        button(panel, "刷新网络状态", v -> refreshNetwork());
        button(panel, "授权读取网络制式（可选）", v -> {
            if (checkSelfPermission(Manifest.permission.READ_PHONE_STATE) != PackageManager.PERMISSION_GRANTED)
                requestPermissions(new String[]{Manifest.permission.READ_PHONE_STATE}, 1);
            else refreshNetwork();
        });
        button(panel, "导入脱敏 QoS 文本", v -> importText());
        rootButton = button(panel, "Root 诊断读取（实验性）", v -> new AlertDialog.Builder(this)
            .setTitle("只读系统诊断")
            .setMessage("仅适用于已经 Root 且你有权管理的设备。将请求 su 授权，运行固定 dumpsys 命令；不会修改系统或保存原始日志。结果可能包含非当前承载或历史会话，不能证明实时默认承载。")
            .setNegativeButton("取消", null).setPositiveButton("继续", (d,w) -> rootRead()).show());
        button(panel, "分享结构化历史 JSON", v -> {
            Intent share = new Intent(Intent.ACTION_SEND).setType("text/plain")
                .putExtra(Intent.EXTRA_TEXT, records.toString());
            startActivity(Intent.createChooser(share, "分享 JSON"));
        });
        button(panel, "清除历史", v -> new AlertDialog.Builder(this)
            .setMessage("清除本地全部历史记录？").setNegativeButton("取消", null)
            .setPositiveButton("清除", (d,w) -> { records = new JSONArray(); save(); }).show());
        text(panel, "历史（最多 100 条）", 20);
        history = text(panel, "", 14);
        text(panel, "无联网权限；不读取 IMSI、ICCID、电话号码或位置。QCI 和 5QI 分开显示，不根据网速推断。", 14);
        renderHistory();
    }
    @Override protected void onResume() { super.onResume(); handler.removeCallbacks(tick); tick.run(); }
    @Override protected void onPause() { handler.removeCallbacks(tick); super.onPause(); }
    @Override protected void onDestroy() { destroyed = true; handler.removeCallbacks(tick); super.onDestroy(); }
    @Override public void onRequestPermissionsResult(int code, String[] p, int[] grants) {
        super.onRequestPermissionsResult(code,p,grants); refreshNetwork();
    }
    private int dp(int n) { return (int)(n * getResources().getDisplayMetrics().density + .5f); }
    private TextView text(LinearLayout p, String s, int size) {
        TextView t = new TextView(this); t.setText(s); t.setTextSize(size);
        t.setTextColor(Color.rgb(20,42,55)); t.setPadding(0,dp(9),0,dp(9)); p.addView(t); return t;
    }
    private Button button(LinearLayout p, String s, View.OnClickListener l) {
        Button b = new Button(this); b.setText(s); b.setAllCaps(false); b.setOnClickListener(l); p.addView(b); return b;
    }
    private void refreshNetwork() {
        String transport = "无活动网络";
        String radio = "未知/未授权";
        try {
            ConnectivityManager cm = (ConnectivityManager)getSystemService(Context.CONNECTIVITY_SERVICE);
            NetworkCapabilities caps = cm == null ? null : cm.getNetworkCapabilities(cm.getActiveNetwork());
            if (caps != null) {
                if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) transport = "VPN（底层未判定）";
                else if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) transport = "Wi-Fi";
                else if (caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) transport = "蜂窝";
                else transport = "其他";
            }
        } catch (RuntimeException ignored) {}
        try {
            TelephonyManager tm = (TelephonyManager)getSystemService(Context.TELEPHONY_SERVICE);
            int sub = SubscriptionManager.getDefaultDataSubscriptionId();
            if (tm != null && SubscriptionManager.isValidSubscriptionId(sub)) {
                int type = tm.createForSubscriptionId(sub).getDataNetworkType();
                switch (type) {
                    case TelephonyManager.NETWORK_TYPE_NR: radio = "NR (5G)"; break;
                    case TelephonyManager.NETWORK_TYPE_LTE: radio = "LTE (4G，可能含 NSA)"; break;
                    case TelephonyManager.NETWORK_TYPE_UNKNOWN: radio = "未知"; break;
                    default: radio = "Android radio type " + type;
                }
            }
        } catch (RuntimeException ignored) {}
        network.setText("活动网络：" + transport + "\n默认数据 SIM 制式：" + radio);
    }
    private void importText() {
        EditText input = new EditText(this); input.setMinLines(4);
        input.setHint("qci=6 或 5qi:9（只粘贴脱敏字段）");
        input.setFilters(new android.text.InputFilter[]{new android.text.InputFilter.LengthFilter(262144)});
        new AlertDialog.Builder(this).setTitle("导入 QoS 字段")
            .setView(input).setNegativeButton("取消",null)
            .setPositiveButton("解析",(d,w) -> showObservation(QosParser.parse(input.getText().toString()),"手动导入")).show();
    }
    private void rootRead() {
        if (!reading.compareAndSet(false,true)) return;
        rootButton.setEnabled(false); values.setText("QCI / 5QI：未获取"); status.setText("正在请求只读诊断授权…");
        new Thread(() -> {
            Process process = null;
            String error = null;
            QosParser.Observation result = null;
            try {
                process = new ProcessBuilder("su","-c","dumpsys phone; dumpsys telephony.registry")
                    .redirectErrorStream(true).start();
                final Process p = process;
                ByteArrayOutputStream buffer = new ByteArrayOutputStream();
                Thread drain = new Thread(() -> {
                    try (InputStream in = p.getInputStream()) {
                        byte[] chunk = new byte[8192]; int n;
                        while ((n = in.read(chunk)) != -1) {
                            synchronized (buffer) {
                                int limit = Math.max(0, 1048576 - buffer.size());
                                if (limit > 0) buffer.write(chunk,0,Math.min(n,limit));
                            }
                        }
                    } catch (IOException ignored) {}
                });
                drain.setDaemon(true); drain.start();
                if (!p.waitFor(15,TimeUnit.SECONDS)) {
                    p.destroyForcibly(); error = "诊断超时或授权未完成";
                } else {
                    drain.join(1000);
                    if (drain.isAlive()) error = "诊断输出未完整返回";
                    else if (p.exitValue()!=0) error = "诊断读取失败，退出码 " + p.exitValue();
                    else synchronized (buffer) { result = QosParser.parse(new String(buffer.toByteArray(),StandardCharsets.UTF_8)); }
                }
            } catch (Exception ex) { error = "Root 不可用、未授权或读取失败"; }
            finally { if (process != null) process.destroy(); }
            final String failure = error; final QosParser.Observation observation = result;
            runOnUiThread(() -> {
                reading.set(false);
                if (destroyed || isFinishing()) return;
                rootButton.setEnabled(true);
                if (failure != null || observation == null) {
                    values.setText("QCI / 5QI：未获取"); status.setText(failure == null ? "读取失败" : failure);
                } else showObservation(observation,"Root 系统诊断（可能含历史）");
            });
        },"qci-read").start();
    }
    private void showObservation(QosParser.Observation obs, String source) {
        values.setText("QCI："+(obs.qci.isEmpty()?"未获取":obs.qci)+"\n5QI："+(obs.fiveQi.isEmpty()?"未获取":obs.fiveQi));
        status.setText(source+" · "+(obs.isEmpty()?"未发现明确字段":"日志候选值，不代表已确认的当前默认承载"));
        if (obs.isEmpty()) return;
        try {
            JSONObject item = new JSONObject();
            item.put("timestamp_ms", System.currentTimeMillis()); item.put("source",source);
            item.put("qci", new JSONArray(obs.qci)); item.put("5qi", new JSONArray(obs.fiveQi));
            JSONArray updated = new JSONArray(); updated.put(item);
            for (int i=0;i<Math.min(99,records.length());i++) updated.put(records.get(i));
            records=updated; save();
        } catch (JSONException ignored) {}
    }
    private void save() { getPreferences(MODE_PRIVATE).edit().putString("history",records.toString()).apply(); renderHistory(); }
    private void renderHistory() {
        StringBuilder b = new StringBuilder();
        for (int i=0;i<Math.min(10,records.length());i++) {
            JSONObject row=records.optJSONObject(i); if (row==null) continue;
            b.append(new java.util.Date(row.optLong("timestamp_ms"))).append("\n")
                .append(row.optString("source")).append(" · QCI ").append(row.opt("qci"))
                .append(" / 5QI ").append(row.opt("5qi")).append("\n\n");
        }
        history.setText(b.length()==0?"暂无历史":b.toString());
    }
}
