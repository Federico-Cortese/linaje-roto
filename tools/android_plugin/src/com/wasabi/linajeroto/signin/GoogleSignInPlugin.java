package com.wasabi.linajeroto.signin;

import android.app.Activity;
import android.os.CancellationSignal;
import android.util.Log;

import androidx.credentials.ClearCredentialStateRequest;
import androidx.credentials.Credential;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.CustomCredential;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.exceptions.ClearCredentialException;
import androidx.credentials.exceptions.GetCredentialCancellationException;
import androidx.credentials.exceptions.GetCredentialException;
import androidx.credentials.exceptions.NoCredentialException;

import com.google.android.libraries.identity.googleid.GetGoogleIdOption;
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * Inicio de sesión nativo con Google para Linaje Roto (singleton "GoogleSignIn").
 * Muestra la ventanita de cuentas de Google dentro del juego (Credential Manager)
 * y le devuelve al juego el ID token, que el server verifica en /api/auth/google/token.
 *
 * Señales:
 *   sign_in_success(id_token: String, email: String, name: String)
 *   sign_in_failed(code: String, message: String)
 *     code = cancelled | no_accounts | busy | no_activity | error
 */
public class GoogleSignInPlugin extends GodotPlugin {
    private static final String TAG = "GoogleSignIn";
    private final AtomicBoolean busy = new AtomicBoolean(false);

    public GoogleSignInPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "GoogleSignIn";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("sign_in_success", String.class, String.class, String.class));
        signals.add(new SignalInfo("sign_in_failed", String.class, String.class));
        return signals;
    }

    /**
     * Abre la ventanita de cuentas.
     * @param serverClientId client ID web del server (el "aud" del ID token)
     * @param silent true: solo cuentas que ya entraron antes, sin ofrecer otras (para entrar solo al abrir el juego)
     */
    @UsedByGodot
    public void signIn(String serverClientId, boolean silent) {
        final Activity activity = getActivity();
        if (activity == null) {
            emitSignal("sign_in_failed", "no_activity", "No hay actividad de Android");
            return;
        }
        if (!busy.compareAndSet(false, true)) {
            emitSignal("sign_in_failed", "busy", "Ya hay un inicio de sesión en curso");
            return;
        }
        activity.runOnUiThread(() -> request(activity, serverClientId, true, silent));
    }

    /** Olvida la cuenta elegida (al cerrar sesión o borrar la cuenta), para que no entre sola. */
    @UsedByGodot
    public void signOut() {
        final Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        activity.runOnUiThread(() -> {
            try {
                CredentialManager.create(activity).clearCredentialStateAsync(
                        new ClearCredentialStateRequest(), new CancellationSignal(), Runnable::run,
                        new CredentialManagerCallback<Void, ClearCredentialException>() {
                            @Override
                            public void onResult(Void result) {
                                Log.d(TAG, "Sesión olvidada");
                            }

                            @Override
                            public void onError(ClearCredentialException e) {
                                Log.w(TAG, "No se pudo olvidar la sesión: " + e.getMessage());
                            }
                        });
            } catch (Throwable t) {
                Log.w(TAG, "signOut falló", t);
            }
        });
    }

    // Primero intenta con las cuentas que ya usaron el juego (entra con un toque o solo);
    // si no hay, muestra todas las cuentas del celular.
    private void request(Activity activity, String clientId, boolean onlyAuthorized, boolean silent) {
        try {
            GetGoogleIdOption option = new GetGoogleIdOption.Builder()
                    .setFilterByAuthorizedAccounts(onlyAuthorized)
                    .setServerClientId(clientId)
                    .setAutoSelectEnabled(onlyAuthorized)
                    .build();
            GetCredentialRequest request = new GetCredentialRequest.Builder()
                    .addCredentialOption(option)
                    .build();
            CredentialManager.create(activity).getCredentialAsync(activity, request, new CancellationSignal(), Runnable::run,
                    new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                        @Override
                        public void onResult(GetCredentialResponse response) {
                            handleCredential(response.getCredential());
                        }

                        @Override
                        public void onError(GetCredentialException e) {
                            if (e instanceof NoCredentialException && onlyAuthorized && !silent) {
                                activity.runOnUiThread(() -> request(activity, clientId, false, false));
                                return;
                            }
                            String code = "error";
                            if (e instanceof GetCredentialCancellationException) {
                                code = "cancelled";
                            } else if (e instanceof NoCredentialException) {
                                code = "no_accounts";
                            }
                            fail(code, String.valueOf(e.getMessage()));
                        }
                    });
        } catch (Throwable t) {
            Log.e(TAG, "No se pudo abrir el inicio de sesión", t);
            fail("error", String.valueOf(t.getMessage()));
        }
    }

    private void handleCredential(Credential credential) {
        try {
            if (credential instanceof CustomCredential
                    && GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL.equals(credential.getType())) {
                GoogleIdTokenCredential google = GoogleIdTokenCredential.createFrom(credential.getData());
                busy.set(false);
                String name = google.getDisplayName() != null ? google.getDisplayName() : "";
                emitSignal("sign_in_success", google.getIdToken(), google.getId(), name);
                return;
            }
            fail("error", "Credencial inesperada: " + credential.getType());
        } catch (Throwable t) {
            Log.e(TAG, "No se pudo leer la cuenta de Google", t);
            fail("error", String.valueOf(t.getMessage()));
        }
    }

    private void fail(String code, String message) {
        busy.set(false);
        Log.w(TAG, "Inicio de sesión fallido (" + code + "): " + message);
        emitSignal("sign_in_failed", code, message);
    }
}
