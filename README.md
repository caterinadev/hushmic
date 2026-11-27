# hushmic 🤫🎙️

*hush* = callar. **hushmic** pausa tu música cuando empiezas a hablar por el micro y la reanuda cuando terminas.

Está pensado para dictar con **OpenWhispr** o hablar con **Claude Code** sin tener que pausar Spotify a mano cada vez.

## Cómo funciona

1. Cada 0,25 s pregunta a CoreAudio (macOS 14+) **qué procesos están grabando del micro**.
2. Si alguno coincide con un *trigger* (`openwhispr`, `claude`…) y hay música sonando en **Spotify** o **Apple Music**, la pausa y apunta que la ha pausado él.
3. Cuando el micro lleva ~1 s libre, reanuda **solo lo que pausó él**. Si tenías la música parada, no la toca.

Las llamadas, el navegador u otras apps que usen el micro se ignoran.

El trigger se compara con el nombre, la ruta y el bundle ID del proceso **y de sus procesos padre**. Así se detecta también Claude Code aunque el audio lo capture un proceso hijo dentro de la terminal.

## Requisitos

- macOS 14 Sonoma o posterior
- Xcode Command Line Tools: `xcode-select --install` (gratis)
- Spotify y/o Apple Music (la app de escritorio; Spotify Free sirve)

No hace falta ninguna suscripción ni cuenta de Apple Developer.

## Instalación

```bash
git clone https://github.com/caterinadev/hushmic.git
cd hushmic
./scripts/install.sh
```

Esto compila el binario, lo copia a `~/.local/bin/hushmic` y crea un LaunchAgent que lo arranca al iniciar sesión.

La primera vez que pause la música, macOS te pedirá **permiso de Automatización** para controlar Spotify/Música. Acéptalo. Si algo falla, revisa *Ajustes del Sistema → Privacidad y seguridad → Automatización*.

Logs:

```bash
tail -f ~/Library/Logs/hushmic.log
```

Desinstalar:

```bash
./scripts/uninstall.sh
```

## Ajustar los triggers

Para ver qué procesos usan el micro y si coinciden con tus triggers:

```bash
swift run hushmic --who
```

Ejecútalo y empieza a dictar con OpenWhispr o a hablar con Claude Code. Verás algo así:

```
● pid 4242  OpenWhispr Helper  com.openwhispr.helper  ✅ coincide con "openwhispr"
```

Si algo no coincide, añade un texto de su nombre o ruta a la configuración en `~/.config/hushmic/config.json` (hay un ejemplo en `config.example.json`):

```json
{
  "triggers": ["openwhispr", "claude"],
  "resumeDelay": 1.0,
  "pollInterval": 0.25
}
```

| Campo | Qué hace |
|---|---|
| `triggers` | Textos (sin distinguir mayúsculas) que activan la pausa |
| `resumeDelay` | Segundos de micro libre antes de reanudar (evita cortes entre frases) |
| `pollInterval` | Cada cuántos segundos se comprueba el micro |

Tras cambiar la config, reinicia el servicio:

```bash
launchctl kickstart -k gui/$(id -u)/io.github.caterinadev.hushmic
```

## Desarrollo

```bash
swift build
swift run hushmic          # vigilante en primer plano
swift run hushmic --who    # diagnóstico
```

## Licencia

MIT
