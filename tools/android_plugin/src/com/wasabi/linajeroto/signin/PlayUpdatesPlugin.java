package com.wasabi.linajeroto.signin;

import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.net.Uri;
import android.os.Build;
import android.util.Log;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.util.HashSet;
import java.util.Set;

/**
 * Actualizaciones dentro de la app de Google Play (singleton "PlayUpdates").
 * Usa la librería com.google.android.play:app-update por reflexión (la suma el exportador de Godot),
 * así el plugin no depende de su versión exacta. Si algo falla, avisa con update_failed y el juego sigue.
 *
 * Señales:
 *   update_checked(available: bool, version_code: int)
 *   update_downloaded()          la versión nueva ya bajó: llamar completeUpdate() para reiniciar con ella
 *   update_failed(message: String)
 */
public class PlayUpdatesPlugin extends GodotPlugin {
    private static final String TAG = "PlayUpdates";
    // Constantes de Play (AppUpdateType, UpdateAvailability, InstallStatus)
    private static final int FLEXIBLE = 0;
    private static final int UPDATE_AVAILABLE = 2;
    private static final int STATUS_DOWNLOADED = 11;
    private static final int STATUS_FAILED = 5;
    private static final int REQUEST_CODE = 4711;

    private Object manager;
    private Object lastInfo;
    private boolean listening;

    public PlayUpdatesPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "PlayUpdates";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("update_checked", Boolean.class, Integer.class));
        signals.add(new SignalInfo("update_downloaded"));
        signals.add(new SignalInfo("update_failed", String.class));
        return signals;
    }

    /** Código de versión instalado (el "Código" del preset de exportación). */
    @UsedByGodot
    public int getVersionCode() {
        Activity activity = getActivity();
        if (activity == null) {
            return 0;
        }
        try {
            PackageInfo info = activity.getPackageManager().getPackageInfo(activity.getPackageName(), 0);
            if (Build.VERSION.SDK_INT >= 28) {
                return (int) info.getLongVersionCode();
            }
            return info.versionCode;
        } catch (Exception e) {
            return 0;
        }
    }

    /** Abre la ficha del juego en Play Store. */
    @UsedByGodot
    public void openStore() {
        Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        String pkg = activity.getPackageName();
        try {
            activity.startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=" + pkg)));
        } catch (Exception e) {
            activity.startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=" + pkg)));
        }
    }

    /** Le pregunta a Play si hay una versión nueva. Responde con update_checked. */
    @UsedByGodot
    public void checkForUpdate() {
        Activity activity = getActivity();
        if (activity == null) {
            emitSignal("update_failed", "No hay actividad de Android");
            return;
        }
        try {
            if (manager == null) {
                Class<?> factory = Class.forName("com.google.android.play.core.appupdate.AppUpdateManagerFactory");
                manager = factory.getMethod("create", android.content.Context.class).invoke(null, activity);
            }
            Object task = manager.getClass().getMethod("getAppUpdateInfo").invoke(manager);
            onTask(task, info -> {
                lastInfo = info;
                int availability = (int) call(info, "updateAvailability");
                int status = (int) call(info, "installStatus");
                int version = (int) call(info, "availableVersionCode");
                if (status == STATUS_DOWNLOADED) {
                    // Ya se había bajado antes: solo falta reiniciar
                    emitSignal("update_downloaded");
                    return;
                }
                boolean available = availability == UPDATE_AVAILABLE
                        && (boolean) info.getClass().getMethod("isUpdateTypeAllowed", int.class).invoke(info, FLEXIBLE);
                emitSignal("update_checked", available, version);
            });
        } catch (Throwable t) {
            fail("No se pudo consultar a Play", t);
        }
    }

    /** Empieza a bajar la versión nueva en segundo plano (actualización flexible). */
    @UsedByGodot
    public void startUpdate() {
        final Activity activity = getActivity();
        if (activity == null || manager == null || lastInfo == null) {
            emitSignal("update_failed", "Primero hay que llamar a checkForUpdate");
            return;
        }
        activity.runOnUiThread(() -> {
            try {
                listenInstallState();
                Class<?> optionsClass = Class.forName("com.google.android.play.core.appupdate.AppUpdateOptions");
                Object options = optionsClass.getMethod("defaultOptions", int.class).invoke(null, FLEXIBLE);
                Method start = manager.getClass().getMethod("startUpdateFlowForResult",
                        Class.forName("com.google.android.play.core.appupdate.AppUpdateInfo"), Activity.class, optionsClass, int.class);
                start.invoke(manager, lastInfo, activity, options, REQUEST_CODE);
            } catch (Throwable t) {
                fail("No se pudo empezar la actualización", t);
            }
        });
    }

    /** Reinicia el juego con la versión nueva (después de update_downloaded). */
    @UsedByGodot
    public void completeUpdate() {
        try {
            if (manager != null) {
                manager.getClass().getMethod("completeUpdate").invoke(manager);
            }
        } catch (Throwable t) {
            fail("No se pudo instalar la actualización", t);
        }
    }

    private void listenInstallState() throws Exception {
        if (listening) {
            return;
        }
        Class<?> listenerClass = Class.forName("com.google.android.play.core.install.InstallStateUpdatedListener");
        Object listener = Proxy.newProxyInstance(listenerClass.getClassLoader(), new Class<?>[]{listenerClass}, (proxy, method, args) -> {
            switch (method.getName()) {
                case "onStateUpdate":
                    int status = (int) call(args[0], "installStatus");
                    if (status == STATUS_DOWNLOADED) {
                        emitSignal("update_downloaded");
                    } else if (status == STATUS_FAILED) {
                        emitSignal("update_failed", "Falló la descarga de la actualización");
                    }
                    return null;
                case "hashCode":
                    return System.identityHashCode(proxy);
                case "equals":
                    return proxy == args[0];
                case "toString":
                    return "PlayUpdatesListener";
            }
            return null;
        });
        manager.getClass().getMethod("registerListener", listenerClass).invoke(manager, listener);
        listening = true;
    }

    private interface Callback {
        void run(Object result) throws Exception;
    }

    // Task de Play: addOnSuccessListener / addOnFailureListener, con proxies de sus interfaces
    private void onTask(Object task, Callback onSuccess) throws Exception {
        Class<?> successClass = Class.forName("com.google.android.gms.tasks.OnSuccessListener");
        Class<?> failureClass = Class.forName("com.google.android.gms.tasks.OnFailureListener");
        Object success = Proxy.newProxyInstance(successClass.getClassLoader(), new Class<?>[]{successClass}, (proxy, method, args) -> {
            if ("onSuccess".equals(method.getName())) {
                try {
                    onSuccess.run(args[0]);
                } catch (Throwable t) {
                    fail("Respuesta inesperada de Play", t);
                }
                return null;
            }
            return objectMethod(proxy, method, args);
        });
        Object failure = Proxy.newProxyInstance(failureClass.getClassLoader(), new Class<?>[]{failureClass}, (proxy, method, args) -> {
            if ("onFailure".equals(method.getName())) {
                fail("Play no respondió", (Throwable) args[0]);
                return null;
            }
            return objectMethod(proxy, method, args);
        });
        task.getClass().getMethod("addOnSuccessListener", successClass).invoke(task, success);
        task.getClass().getMethod("addOnFailureListener", failureClass).invoke(task, failure);
    }

    private static Object objectMethod(Object proxy, Method method, Object[] args) {
        switch (method.getName()) {
            case "hashCode":
                return System.identityHashCode(proxy);
            case "equals":
                return proxy == args[0];
            case "toString":
                return "PlayUpdatesTaskListener";
        }
        return null;
    }

    private static Object call(Object target, String name) throws Exception {
        return target.getClass().getMethod(name).invoke(target);
    }

    private void fail(String message, Throwable t) {
        Log.w(TAG, message, t);
        String detail = t != null && t.getMessage() != null ? ": " + t.getMessage() : "";
        emitSignal("update_failed", message + detail);
    }
}
