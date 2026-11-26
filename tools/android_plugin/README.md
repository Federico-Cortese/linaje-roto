# Plugin de Android: GoogleSignIn

Inicio de sesión nativo con Google (la ventanita de cuentas dentro del juego), con
Credential Manager. Godot lo carga como singleton `GoogleSignIn` (plugin v2).

- Código: `src/com/wasabi/linajeroto/signin/GoogleSignInPlugin.java`
- Se empaqueta en `addons/google_sign_in/bin/GoogleSignIn.aar` con `build.sh`.
- `addons/google_sign_in/export_plugin.gd` lo suma al exportar y declara las dependencias de Maven
  (Credential Manager y googleid); por eso el preset de Android usa compilación de Gradle.

Flujo: el juego pide `/api/auth/google/config` (client ID web), llama a
`GoogleSignIn.signIn(client_id, silent)`, recibe `sign_in_success(id_token, email, nombre)` y
lo manda a `POST /api/auth/google/token`, que lo verifica y devuelve el JWT del juego.

Para que Google acepte la app hacen falta clientes OAuth de tipo Android en Google Cloud (proyecto
Linaje-roto, el mismo del client ID web) con el paquete `com.wasabi.linajeroto` y el SHA-1 de CADA
clave que firma la app. Hoy hay tres: la clave de firma de Play actual, la anterior (con la que Play
sigue firmando las descargas) y la de carga.

Si el login dice `[28444] Developer console is not set up correctly`, la app instalada está firmada con
una clave que no tiene cliente. Para ver su SHA-1 con el celular conectado:
`adb shell pm path com.wasabi.linajeroto`, `adb pull <ruta> app.apk` y leer el certificado del bloque de
firma v2 (por ejemplo con `apksigner verify --print-certs app.apk`).
