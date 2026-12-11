# Compilación Android

El workflow `android-debug` compila con Godot 3.6.2 y genera un APK ARM32.

## Compilación de pruebas

1. Abre **Actions → android-debug → Run workflow**.
2. Deja `release` en `false`.
3. Usa `lookahead=4` salvo que estés probando otro valor entre 1 y 64.
4. Descarga el artefacto `mother-encore-debug-…`.

Las compilaciones de Pull Request y los cambios directos en `main` usan el modo DEBUG.

## Compilación RELEASE y firma

El modo RELEASE requiere estos secretos en **Settings → Secrets and variables → Actions**:

- `ANDROID_KEYSTORE_BASE64`: contenido Base64 del almacén PKCS#12/JKS.
- `ANDROID_KEYSTORE_PASSWORD`: contraseña del almacén.
- `ANDROID_KEY_ALIAS`: alias del certificado.
- `ANDROID_KEY_PASSWORD`: contraseña de la clave.

No escribas contraseñas ni material de firma en el workflow, en commits, en logs o en archivos de configuración versionados.

### Compatibilidad con instalaciones existentes

Los APK anteriores se firmaban usando la clave de depuración incluida en el repositorio. Si necesitas que un APK RELEASE nuevo pueda actualizar una instalación anterior, los secretos deben contener **exactamente el mismo almacén, alias y contraseñas** que se utilizaron para firmar aquella instalación.

El archivo de firma ya estuvo publicado en el historial del repositorio. Trasladarlo a Secrets evita seguir exponiéndolo en el workflow y en nuevos registros, pero **no revoca la copia histórica ni la convierte en una clave privada no comprometida**. Rotar a una clave nueva puede impedir actualizar APK ya instalados y obligar a desinstalar antes de instalar la nueva versión. No hagas esa rotación sin planificar la transición y la conservación de los datos guardados.

No se debe considerar esta clave histórica una firma segura para distribución pública. Para una distribución estable, genera una clave nueva y planifica explícitamente la transición de usuarios.

## Validaciones del workflow

El proceso verifica:

- Parámetros y archivos de entrada.
- Corrección manual en el repositorio de las rutas `res://` que diferían en mayúsculas/minúsculas. Los nombres de los recursos quedan normalizados en el propio árbol de archivos; `fixcase.pl` se conserva sin modificaciones y no se ejecuta durante la compilación.
- División íntegra de los 31 cuadros de la nube.
- Restauración de caché de recursos importados de Godot 3.6.2 y validación de la importación completa. La primera ejecución sin caché puede tardar más; las siguientes reutilizan los recursos cuando las fuentes y configuraciones no cambian.
- Errores de carga e importación persistentes.
- Código de salida real de la exportación.
- Integridad ZIP del APK.
- Metadatos del paquete Android.
- Firma APK mediante `apksigner`.

Un artefacto solo se publica si todas las validaciones terminan correctamente.
