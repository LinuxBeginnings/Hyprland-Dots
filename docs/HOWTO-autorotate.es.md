# Rotación automática de pantalla para convertibles y tablets

Un convertible se puede usar como portátil o sostener como una tablet. En modo
tablet la pantalla tiene que girar con el dispositivo, y la pantalla táctil y el
lápiz tienen que girar con ella; si no, los toques caen donde no se ha tocado.

`AutoRotate.py` hace eso en Hyprland. Es **opcional**: un equipo de escritorio o
un portátil normal nunca lo ejecuta.

## Qué hace

- Gira el panel interno, la pantalla táctil y el lápiz a la vez.
- En portátiles con interruptor de modo tablet (Lenovo Yoga y similares) solo gira
  en modo tablet y tienda. Inclinar un portátil normal nunca gira el escritorio.
- Deja quieto el monitor externo cuando hay uno conectado.
- Lee el acelerómetro directamente de `sysfs`, así que la rotación empieza sin la
  espera de `iio-sensor-proxy` a que el dispositivo se quede quieto. El proxy es
  el respaldo, no una dependencia.
- Termina de inmediato en un equipo sin acelerómetro.

## Cómo activarlo

El instalador pregunta. En un Lenovo Yoga la respuesta por defecto es **Sí**; en
cualquier otro equipo es **No**. También se puede responder de antemano:

```bash
./copy.sh --autorotate        # activar sin preguntar
./copy.sh --no-autorotate     # no activar y no preguntar
```

`--no-autorotate` en una actualización también desactiva el servicio que hubiera
activado una instalación anterior.

Para activarlo a mano en un sistema ya instalado:

```bash
python3 ~/.config/hypr/scripts/AutoRotate.py enable
systemctl --user daemon-reload
systemctl --user enable --now autorotate.service
```

La unidad arranca al iniciar sesión y encuentra por sí misma el Hyprland que está
corriendo. Para desactivarlo:

```bash
systemctl --user disable --now autorotate.service
python3 ~/.config/hypr/scripts/AutoRotate.py disable
```

## Congelar y reanudar

Congelar mantiene el demonio en marcha y deja la pantalla como está; reanudar
hace que se ponga al día con la posición actual del dispositivo.

| Dónde | Acción |
|---|---|
| Waybar | Pulsar el icono de rotación en el grupo del portátil |
| Atajo | `SUPER ALT T` |
| Script | `~/.config/hypr/scripts/AutoRotateToggle.sh toggle` |
| CLI | `~/.config/hypr/scripts/AutoRotate.py on`, `off`, `toggle`, `status` |

El módulo de Waybar permanece oculto hasta que la función está activada en ese
equipo, y la página **Toggles** del Centro de Control tiene el mismo interruptor.

`AutoRotate.py status` imprime `on` u `off` y termina con 0 para on y 1 para off.
Los comandos `on`, `off` y `toggle` terminan con 0 cuando funcionan.

## Ajustes

Se definen en el entorno del servicio, por ejemplo con
`systemctl --user edit autorotate.service`:

| Variable | Efecto |
|---|---|
| `AUTOROTATE_ALWAYS=1` | Ignorar el interruptor de modo tablet y seguir siempre el sensor |
| `AUTOROTATE_OUTPUT=eDP-1,DP-2` | Girar estas salidas en vez del panel interno |
| `AUTOROTATE_USE_PROXY=1` | Usar siempre `iio-sensor-proxy` en vez de leer `sysfs` |
| `AUTOROTATE_RETRY=5` | Segundos de espera antes de reintentar una escritura rechazada por Hyprland |

## Solución de problemas

```bash
# ¿Está activado, y qué estado cree que tiene?
~/.config/hypr/scripts/AutoRotate.py status; echo "salida: $?"

# ¿Corre el servicio, y qué dijo?
systemctl --user status autorotate
journalctl --user -u autorotate -n 50
```

- **No gira nada:** comprobar que existe el archivo de activación,
  `ls ~/.config/autorotate/enabled`, y que el servicio está activo.
- **No aparece el icono en Waybar:** el módulo está oculto hasta que existe la
  activación. Recargar la barra después de activarlo.
- **Gira en modo portátil:** no se pudo leer el interruptor de modo tablet. El
  usuario necesita acceso a `/dev/input/event*` (normalmente el grupo `input`, o
  la ACL de logind para la sesión activa). Comprobar con `libinput debug-events`
  si `SW_TABLET_MODE` cambia al plegar el dispositivo.
- **No gira en una tablet sin interruptor:** definir `AUTOROTATE_ALWAYS=1`.
- **Gira hacia el lado equivocado:** la correspondencia de ejes es incorrecta para
  ese modelo. Anotar los valores de
  `/sys/bus/iio/devices/iio:device*/in_accel_*` y la propiedad
  `ACCEL_MOUNT_MATRIX` (`udevadm info -q property -p /sys/bus/iio/devices/iio:device0`)
  y abrir un informe con ellos.
- **También giró un monitor externo:** no debería; revisar `AUTOROTATE_OUTPUT`.
  Por defecto solo gira el panel interno.

**Para informar un problema:** ejecutar `~/.config/hypr/scripts/AutoRotate-diags.sh`.
Escribe `~/Documents/AutoRotate-<datetime>.log` con el acelerómetro, el
interruptor de modo tablet, el estado del servicio y la suite de pruebas, y
`--rotate-test` gira el panel por 0/90/180/270 y lo devuelve, para que una
dirección equivocada quede en el registro. Adjuntar ese archivo al informe.

**Cómo leer la muestra.** `--sample` imprime una fila por cada orientación que
vio. `measured` es el ángulo que forma la gravedad en el plano de la pantalla y
`CENTRE` es el que `AutoRotate.py` espera para esa orientación (`0deg`, `90deg`,
`180deg`, `-90deg`); en una máquina sana coinciden con pocos grados de
diferencia. Una diferencia grande significa que la correspondencia de ejes es
incorrecta para ese modelo, y que solo se alcance una orientación mientras el
dispositivo sí se giró significa que el problema es la matriz de montaje.

El usuario debe poder leer el acelerómetro. Si no puede, instalar
`iio-sensor-proxy` y definir `AUTOROTATE_USE_PROXY=1`; el demonio usará
`monitor-sensor` en vez de `sysfs`.
