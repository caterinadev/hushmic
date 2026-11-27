# hushmic 🤫🎙️

*hush* = callar. **hushmic** pausa tu música cuando empiezas a hablar por el micro y la reanuda cuando terminas.

Está pensado para dictar con **OpenWhispr** o hablar por voz con **Claude Code** sin tener que pausar Spotify a mano cada vez. Funciona en segundo plano en macOS y arranca solo al iniciar sesión.

## Qué hace

- Detecta **qué app** está usando el micro. Solo reacciona a OpenWhispr y Claude Code; las llamadas, el navegador y otras apps se ignoran.
- Si hay música sonando en **Spotify** o **Apple Music**, la pausa.
- Cuando sueltas el micro, espera **2,5 s** y la reanuda.
- Solo reanuda lo que pausó él: si tenías la música parada, no la toca.

> **¿Por qué 2,5 s?** Con auriculares Bluetooth (AirPods, etc.), macOS los pasa a modo "llamada" (audio de baja calidad) mientras se usa el micro, y tarda un par de segundos en volver a calidad normal al soltarlo. Con 2,5 s la música vuelve cuando el audio ya suena bien.

## Requisitos

- Mac con **macOS 14 Sonoma** o posterior
- **Xcode Command Line Tools** (gratis): `xcode-select --install`
- App de escritorio de **Spotify** y/o **Apple Music** (Spotify Free sirve)

No hace falta ninguna suscripción ni cuenta de Apple Developer.

## Instalación

El archivo a ejecutar es **`scripts/install.sh`**.

```bash
# 1. Clona el repo
git clone https://github.com/caterinadev/hushmic.git
cd hushmic

# 2. Instala (compila, copia el binario y lo deja arrancando al iniciar sesión)
./scripts/install.sh
```

Esto hace tres cosas:

1. Compila hushmic en modo release.
2. Copia el ejecutable a `~/.local/bin/hushmic`.
3. Crea el LaunchAgent `~/Library/LaunchAgents/io.github.caterinadev.hushmic.plist`, que lo arranca ya y en cada inicio de sesión.

**3. Da permiso.** La primera vez que hushmic pause la música, macOS te preguntará si puede controlar Spotify/Música: pulsa **Permitir**. Si lo rechazaste, actívalo en *Ajustes del Sistema → Privacidad y seguridad → Automatización*.

**4. Prueba.** Pon música, dicta algo con OpenWhispr: la música se pausa y vuelve al terminar.

## Comprobar que funciona

Ver lo que hace en directo:

```bash
tail -f ~/Library/Logs/hushmic.log
```

Verás líneas como:

```
[2026-11-27 13:40:12] Micro activo (OpenWhispr Helper) → pausado: Spotify
[2026-11-27 13:40:18] Micro libre → reanudado: Spotify
```

Ver qué procesos usan el micro y si hushmic los reconoce (útil si alguna app no lo activa):

```bash
swift run hushmic --who      # Ctrl+C para salir
```

Cada proceso aparece con `✅ coincide con "…"` si activa la pausa.

## Actualizar

```bash
cd hushmic
git pull
./scripts/install.sh
```

## Desinstalar

```bash
./scripts/uninstall.sh
```

## Configuración (opcional)

Funciona sin configurar nada. Si quieres cambiar algo, crea `~/.config/hushmic/config.json` (hay una plantilla en `config.example.json`). Solo hace falta poner los campos que quieras cambiar:

```json
{
  "triggers": ["openwhispr", "claude"],
  "resumeDelay": 2.5,
  "pollInterval": 0.25
}
```

| Campo | Por defecto | Qué hace |
|---|---|---|
| `triggers` | `["openwhispr", "claude"]` | Textos que, si aparecen en el nombre, ruta o bundle ID del proceso que usa el micro (o de sus procesos padre), activan la pausa |
| `resumeDelay` | `2.5` | Segundos con el micro libre antes de reanudar la música |
| `pollInterval` | `0.25` | Cada cuántos segundos se comprueba el micro |

Este archivo vive solo en tu Mac, fuera del repo. Tras cambiarlo, reinicia hushmic:

```bash
launchctl kickstart -k gui/$(id -u)/io.github.caterinadev.hushmic
```

## Cómo funciona por dentro

- **Detección del micro:** CoreAudio (macOS 14+) expone qué procesos están grabando (`kAudioProcessPropertyIsRunningInput`). hushmic lo consulta cada 0,25 s y compara cada proceso, y sus procesos padre, con los triggers. Así detecta Claude Code aunque el audio lo capture un proceso hijo dentro de la terminal.
- **Control de la música:** AppleScript sobre las apps de Spotify y Música (solo si ya están abiertas).
- **Arranque automático:** LaunchAgent de macOS.

Escrito en Swift, sin dependencias.

```
Sources/hushmic/
├── main.swift          # bucle principal y comandos (--who, --version…)
├── MicMonitor.swift    # qué procesos usan el micro (CoreAudio + libproc)
├── MusicPlayers.swift  # pausar / reanudar Spotify y Música
└── Config.swift        # configuración y logs
scripts/
├── install.sh
└── uninstall.sh
```

## Desarrollo

```bash
swift build
swift run hushmic          # vigilante en primer plano
swift run hushmic --who    # diagnóstico del micro
```

## Licencia

MIT
