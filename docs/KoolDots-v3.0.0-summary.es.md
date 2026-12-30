# 💫 Resumen del Lanzamiento de KoolDots v3.0.0

> **Un lanzamiento mayor transformador que introduce el ecosistema gráfico nativo en Quickshell, editores visuales de diseño y fuentes para Waybar, rotación automática para convertibles, gestión de redes con contenedores y Tailscale, y compatibilidad total con la configuración en Lua de Hyprland 0.57.**

---

## 🌟 Visión General

**KoolDots v3.0.0** representa el hito arquitectónico y funcional más grande en la historia del proyecto. Completa la transición total a la **API nativa de configuración en Lua de Hyprland 0.57** (`hl.config()`, `hl.get_config()` y `hl.dsp.*`), abandona definitivamente los archivos heredados `.conf`, y establece una **suite unificada y reactiva de applets de escritorio en Quickshell** impulsada por tematización dinámica en vivo con Wallust.

```
  ╦╔═┌─┐┌─┐╦    ╔╦╗┌─┐┌┬┐┌─┐
  ╠╩╗│ ││ │║     ║║│ │ │ └─┐  v3.0.0 (2026)
  ╩ ╩└─┘└─┘╩═╝  ═╩╝└─┘ ┴ └─┘  Ecosistema Lua Hyprland 0.57+
```

---

## 🚀 Aspectos Destacados y Actualizaciones Funcionales

### 🎛️ Centro de Control de KoolDots (Control Center)
* **Aplicación Gráfica Nativa en Quickshell** (`SUPER + SHIFT + E` / `KoolControlCenter.sh`): Una suite centralizada con múltiples pestañas que reemplaza el clásico menú Rofi, incorporando validación previa de sintaxis (`luac`), detección de colisiones de atajos duplicados e historial de respaldo y reversión instantánea.
* **Panel Unificado**: Accesos directos de gestión rápida para Atajos de Teclado, Reglas de Ventanas y Capas, Configuración del Sistema, Interruptores Rápidos (Toggles), Aplicaciones de Inicio, Perfiles de Pantalla y Tematización de Bloqueo.
* **Editor de Variables de Entorno**: Inspecciona, añade, comenta y gestiona variables `hl.env()` en tiempo real a través de `user_env.lua` y `system_env.lua`.

### 📊 Organizador y Editor Visual de Diseños de Waybar
* **Organizador Visual en 3 Columnas**: Reordenamiento interactivo de módulos en tiempo real (`modules-left`, `modules-center`, `modules-right`) con soporte para arrastrar y soltar (drag-and-drop), desplazamientos laterales (`←`/`→`) e inspección directa de módulos en tu editor (`$EDITOR`).
* **Preajustes Clonados Automáticos**: Flujo de trabajo seguro que protege los valores predeterminados del sistema clonándolos a `[Custom-#]-<nombre>`, manteniendo las configuraciones del usuario agrupadas al inicio del menú.
* **Gestión de Diseños**: Renombrado en línea y eliminación no destructiva con preservación automática de enlaces simbólicos.

### 🔤 Modificador Global de Fuentes y Escala para Waybar
* **Applet Interactivo con Vista Previa en Vivo** (`WaybarFont.sh`): Selector dinámico de familias tipográficas y escalador de tamaño de fuente en tiempo real que ajusta la tipografía y dimensiones de la barra en todos los estilos de Waybar simultáneamente.

### 📱 Rotación Automática para Pantallas Convertibles
* **Automatización para Portátiles 2 en 1 y Convertibles**: Detección automática de orientación para pantalla, superficie táctil y lápiz óptico mediante `iio-sensor-proxy` o controladores directos sysfs del acelerómetro.
* **Controles por Hardware**: Botón interruptor dedicado en Waybar, atajo rápido (`SUPER + ALT + T`) y herramienta de diagnóstico integrada (`AutoRotate-diags.sh`).

### 🌐 Panel de Redes y Bluetooth en Quickshell
* **Applet Unificado de Estado y Conexiones**: Menú desplegable con pestañas dedicadas para:
  - 󰌘 **Ethernet**: Resumen de múltiples interfaces de red e IP con soporte para interfaces no gestionadas.
  - 󰤨 **Wi-Fi**: Gráficos de intensidad de señal en tiempo real, escaneo de redes y autenticación por contraseña.
  - 󰂯 **Bluetooth**: Lista de dispositivos con porcentaje de batería, conexión/desconexión y **botones dedicados de Desvincular (`󰌹`) y Eliminar (`󰆴`)** para resolver desincronizaciones de claves de emparejamiento al compartir dispositivos con Windows.
  - 󰖂 **Tailscale**: Explorador de pares (peers), selector de nodos de salida (exit nodes), lanzador de terminal SSH e importación/exportación de configuraciones.
  - 󰏗 **Docker y Podman**: Control del ciclo de vida de contenedores (Iniciar, Detener, Reiniciar, transmisión de registros en vivo mediante `$EDITOR`/`lnav` y terminal interactiva).

### 🧮 Applet de Calculadora en Quickshell
* **Calculadora de Escritorio Multimodo** (`SUPER + ALT + C` / `QsCalculator.sh`): Construida con un analizador léxico y sintáctico descendente recursivo propio (sin `eval`):
  - **Modo Estándar y Científico**: Trigonometría, logaritmos, potencias, raíces y factoriales con selector de radianes/grados (`DEG`/`RAD`).
  - **Modo Programador**: Lecturas simultáneas e instantáneas en HEX, DEC, OCT y BIN con operaciones a nivel de bits (`AND`, `OR`, `XOR`, `NOT`, desplazamientos de bits).
  - **Conversor de Unidades**: Conversiones de longitud, masa, velocidad, temperatura, volumen, área y almacenamiento de datos.
  - **Selector de Tema**: Alterna fluidamente entre el tema del sistema con Wallust (adaptativo al fondo de pantalla) y la paleta oscura Catppuccin Mocha.

### 🖼️ Carrusel de Fondos de Pantalla y Selector Multiobjetivo en Quickshell
* **Baraja Flotante en Modo Retrato** (`SUPER + W` / `QsWallpaper.sh`): Carrusel centrado de tarjetas con filtrado de texto en tiempo real, vista previa a pantalla completa (`Ctrl + P`) y gestión de papelera (`Ctrl + D`).
* **Tematización Multiobjetivo**: Atajos directos y modos dedicados para:
  - **Pantalla de Inicio SDDM** (`Ctrl + S` / `select-sddm`): Establece el fondo del gestor de inicio de sesión.
  - **Bloqueo Hyprlock** (`Ctrl + H` / `select-hyprlock`): Establece el fondo de la pantalla de bloqueo.
  - **Menú de Apagado Wlogout** (`Ctrl + W` / `select-wlogout`): Establece el fondo del menú de energía.

### 󰐥 Applet de Preajustes de Temas de Wlogout en Quickshell
* **Selector Visual de Temas** (`SUPER + CTRL + W` / `QsWlogoutTheme.sh`): Menú nativo en Quickshell con tarjetas descriptivas de preajustes (`Default`, `Sekiro`, `Silvia`, `Kurenai`, `Fuji`, `Hadi493` y `BlueBerries`), vista previa instantánea (`Ctrl + P`), respaldos de configuración (`Ctrl + B`) y navegación por teclado, conservando `RofiWlogoutTheme.sh --rofi` como respaldo funcional.

### 🌦️ Applet del Clima en Quickshell
* **Widget Meteorológico con Geolocalización**: Pronóstico para múltiples ciudades respaldado por Open-Meteo y geocodificación de Nominatim, integrado con el módulo `custom/qs-weather` de Waybar en todos los estilos.

### ⌨️ Visor de Atajos de Teclado y Rastreador de Distribución
* **Superficie Visual de Teclas** (`SUPER + SHIFT + K`): Interfaz gráfica interactiva que lista cada combinación y comando activo en Hyprland directamente desde `keybind_index.lua`.
* **Rastreador de Distribución por Ventana** (`Tak0-Layout-Tracker.py`): Demonio en segundo plano que recuerda y restaura la distribución de teclado específica de cada aplicación según el foco de la ventana.

### ⚙️ Arquitectura Lua de Hyprland 0.57
* **Núcleo del Compositor Totalmente en Lua**: Configuración exclusiva mediante `hl.config()` y `hl.dsp.*` cargados desde `hyprland.lua`.
* **Variantes de Desenfoque (Blur)**: Atajo dedicado (`SUPER + ALT + SHIFT + O`) para alternar entre 11 algoritmos de desenfoque (`kawase`, `frost`, `ripple`, `drops`, `water`, `fluid_jar`, `prism`, etc.).
* **Física de Ventana Temblorosa (Wobble)**: Alternador de física elástica en vivo (`SUPER + SHIFT + X`) con parámetros ajustables de malla, rigidez y amortiguación.

### 🎨 Tematización Ampliada y Optimización Multimedia
* **Integración con Butterpal**: Motor de extracción de paletas de alta fidelidad junto con Wallust.
* **Tematización para Btop**: Generación automática de paletas para el monitor del sistema `btop` basadas en el fondo de pantalla.
* **Corrección del Retardo al Alternar Pantalla Completa**: Script opcional (`Toggle-FullScreen-delay.sh`) y parche que elimina el retardo de varios segundos en el compositor al reproducir vídeo a pantalla completa.
* **Aislamiento de Destino en el Repositorio**: `copy.sh` ahora aplica todas las personalizaciones y detecciones de hardware estrictamente en `${XDG_CONFIG_HOME:-$HOME/.config}/hypr/`, dejando el repositorio de Git completamente limpio.

---

## 🛠️ Resumen de Correcciones de Errores (Bug Fixes)

Se implementaron más de **72 correcciones de errores específicas** en v3.0.0, abordando áreas críticas en todo el sistema:

* 📊 **Waybar**: Se corrigió el truncado de la barra, instancias duplicadas en arranques de portátiles, importaciones obsoletas de CSS de Wallust, migración de módulos entre columnas en el editor y gestión no bloqueante en `WaybarStartup.sh`.
* 🌐 **Redes y Bluetooth**: Filtrado de tarjetas de red no gestionadas, orden de capas en el visor de registros de contenedores, respaldos ante la ausencia de `nmcli` y fallos de reemparejamiento de Bluetooth mediante la eliminación de claves en BlueZ.
* 📋 **Portapapeles y Capturas**: Solucionadas regresiones en el guardado de imágenes en `ClipboardWatcher.sh`, añadido el tipo MIME `image/png` explícito y corregida la limpieza del historial con `ALT + DEL` en compilaciones de rofi con `libxkbcommon` 1.8.
* 🖥️ **Pantallas y Monitores**: Corrección de importaciones de VRR en `nwg-displays` v0.5.0+, reinicio de frecuencias de refresco altas en HDMI y detección de cambios de archivo en `MonitorWatcher.sh`.
* ❄️ **NixOS y Distribuciones**: Eliminadas rutas fijas a `/bin/true` y `/usr/bin` en las pruebas, reparado `copy.sh` en perfiles de solo lectura de Home Manager y corregida la asignación de logotipos de distribuciones en `fastfetch` y el Centro de Control.

---

## 📈 Resumen de Actividad de Git (Noviembre – Diciembre 2026)

| Métrica | Total / Agregado |
| :--- | :--- |
| **Total de Commits** | **141** |
| **Archivos Únicos Modificados** | **406 archivos** |
| **Líneas Netas Modificadas** | **+49.770 / -4.703** (+45.067 netas) |
| **Puntos de Contacto Agregados** | **970 modificaciones de archivo** |
| **Variación Total de Líneas** | **46.522 adiciones (+) / 8.696 eliminaciones (-)** |

### 📅 Desglose Mensual

#### 🍂 Noviembre 2026
* **Commits**: `96`
* **Archivos Modificados**: `640`
* **Adiciones**: `30.978`
* **Eliminaciones**: `3.996`
* **Enfoque Principal**: Arquitectura del Centro de Control, applets de red, clima y fondo de pantalla en Quickshell, motor de escala de fuentes para Waybar y rastreador de distribución de teclado.

#### ❄️ Diciembre 2026 (hasta la fecha)
* **Commits**: `45`
* **Archivos Modificados**: `330`
* **Adiciones**: `15.544`
* **Eliminaciones**: `4.700`
* **Enfoque Principal**: Rotación automática para convertibles, organizador visual de Waybar, applet de calculadora en Quickshell, applet de temas de Wlogout en Quickshell, integración de SDDM/Hyprlock en el carrusel, diagnóstico de desvinculación/eliminación de Bluetooth y limpieza del repositorio en el instalador.

---

## 📚 Documentación y Referencia

* **Guía de Arquitectura del Centro de Control**: [`docs/KoolDots-Control-Center.md`](KoolDots-Control-Center.md)
* **Guía del Usuario en Inglés**: [`docs/KoolDots-UserGuide.md`](KoolDots-UserGuide.md)
* **Guía del Usuario en Español**: [`docs/KoolDots-UserGuide.es.md`](KoolDots-UserGuide.es.md)
* **Catálogo de Atajos de Teclado**: [`docs/Keybinds.md`](Keybinds.md)
* **Registro de Cambios Técnico Detallado**: [`docs/Detailed.Changelog.md`](Detailed.Changelog.md)
