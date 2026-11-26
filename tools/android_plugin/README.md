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

Para que Google acepte la app hacen falta clientes OAuth de tipo Android en Google Cloud con el
paquete `com.wasabi.linajeroto` y el SHA-1 de cada clave que firma la app (la de Play y la de carga).
