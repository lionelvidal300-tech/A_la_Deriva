# Compilación de A la Deriva [Origen]

Instala Godot 4.7.2 estable y sus plantillas de exportación de la misma versión. El proyecto usa el renderizador Compatibility y guarda los perfiles en el directorio `user://` de Godot. No necesita servicios externos.

## Windows de 64 bits

1. Abre `project.godot`.
2. Instala las plantillas desde **Editor → Administrar plantillas de exportación**.
3. Usa el preset **Windows**. El ejecutable lleva los recursos embebidos.
4. Marca **Exportar con depuración** para incluir el panel de pruebas.

```sh
mkdir -p build
godot --headless --editor --path . --import
godot --headless --path . --export-debug Windows build/A-la-Deriva-Origen.exe
```

El ejecutable de prueba se distribuye sin firma de código.

## Android

1. Instala un JDK 21 y Android SDK Command-line Tools.
2. En la versión de SDK usada en la prueba, ejecuta `sdkmanager "platform-tools" "build-tools;35.0.0" "platforms;android-35"`. Godot puede usar herramientas de compilación posteriores si están instaladas.
3. Configura **Editor → Ajustes del editor → Exportar → Android** con las rutas del JDK y del SDK.
4. Configura una clave de depuración local o usa las variables de entorno `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `GODOT_ANDROID_KEYSTORE_DEBUG_USER` y `GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD`. Guarda la clave fuera del repositorio.
5. Exporta el preset **Android** con depuración. Es una aplicación nativa, horizontal, con bibliotecas de Android para ARMv7, ARM64 y x86-64.

```sh
mkdir -p build
godot --headless --editor --path . --import
godot --headless --path . --export-debug Android build/A-la-Deriva-Origen-x0.2.0-Android.apk
apksigner verify --verbose build/A-la-Deriva-Origen-x0.2.0-Android.apk
```

La clave de depuración de la prueba es local. La revisión x0.2.0 utiliza el mismo identificador y la clave de prueba de x0.1.1. El código de versión pasó a 3. Android requiere el permiso de red para el cooperativo local.

## Pruebas automáticas

Ejecuta la prueba con un directorio de datos nuevo para proteger la identidad personal y los mazos que ya hayas guardado.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script tests/smoke.gd -- --test-ui
```

Para verificar los recursos pintados y las poses de combate, ejecuta `godot --headless --path . --script tests/sprites.gd -- --touch-preview`.


Prueba la campaña completa y sus guardados con datos temporales.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script tests/expedition.gd
```

Para probar LAN, ejecuta el anfitrión en una terminal y el invitado en otra. Cada proceso conserva sus datos en una ruta temporal independiente.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script tests/expedition_lan.gd -- --host
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script tests/expedition_lan.gd
```
