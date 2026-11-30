# Paseo como reemplazo de Scion

Fecha: 2026-11-27. Estado: **decidido por JP el 28-11 («cambiemos a paseo»)**; el código está listo, pero JP pidió seguir con scion y hacer el cambio el 29-11.

## Qué es

Paseo (getpaseo/paseo, Apache-2.0, v0.18.1, un mantenedor). Un daemon local (`127.0.0.1:6767`) lanza y administra
los CLI de agentes que ya tenemos instalados (pi, claude, codex, opencode y otros), con CLI, app web, móvil y de
escritorio, y un servidor MCP para que un agente lance a otros. Instalación: `npm install -g @getpaseo/cli`;
configuración en `~/.paseo/config.json`.

## Prueba en robocop (27-11)

- Detecta pi, claude y opencode sin configurar nada. Usa la configuración propia de pi (`deepseek/deepseek-flash`).
- `paseo run --provider pi --new-workspace worktree --new-branch fix/suma "..."`: creó el worktree, pi arregló el
  bug, corrió los tests e hizo commit, en 15 s.
- Tester en el mismo workspace con `--output-schema` (JSON con `veredicto` y `motivo`): devolvió
  `{"veredicto": "aprobado", ...}` ya validado.
- Además tiene `send` (con cola, `steer` o `interrupt`), `wait`, `ls --json`, `delete`, `schedule create --every`
  y `--host ssh://...` para correr en otra máquina.

## Contra scion

| | scion | Paseo |
|---|---|---|
| Aislamiento | un contenedor por agente, credenciales propias | **ninguno**: el agente corre como robocop en el host, con acceso a `~/.aws`, gh y los clones base |
| Lo nuestro encima | `deskops/dispatch.py` (768 líneas) + `runtime/scion.py` (~1.100), plantillas, harness-configs, imagen de pi | `paseo run --no-wait --json --cwd <worktree> --label task=...`, `paseo ls --json`, `paseo delete` |
| Veredicto del tester | se lee del run-dir | `--output-schema`, validado por Paseo |
| Agentes | por harness-config con imagen | los CLI instalados, tal como están |
| Seguir desde el teléfono | no | sí (relay E2EE opcional, o Tailscale) |

## Si se adopta

1. `deskops dispatch` llama a `paseo` en lugar de `scion`: el worktree lo sigue creando deskops/`wt` en el SSD y se
   pasa con `--cwd` (los de Paseo caen por omisión en `~/.paseo/worktrees`, en el disco duro).
2. El veredicto del tester con `--output-schema`.
3. Se retiran `runtime/scion.py`, las plantillas `.scion/`, la imagen de pi y el hub de scion.
4. Aislamiento, si se exige: el daemon de Paseo en su contenedor (imagen oficial `ghcr.io/getpaseo/paseo`), un
   contenedor para todos los agentes y no uno por agente.

## Hecho (28-11)

- Dormir agentes, probado: con el daemon reiniciado el proceso de pi murió (`closed`) y `paseo send` lo retomó con
  la conversación. Paseo libera un agente inactivo tras una hora (`agents.idleRuntimeCleanup`).
- deskops: `dispatch.runtime: paseo` (jpcosec/deskops#13, merge `cbcf3b75e`); `~/herramientas/deskops` está en ese
  commit. Prueba real con pi: ejecutor en su worktree → reap integra → tester PASA → reap deja paseo vacío.
- Los desks de SLDB_1 (deskops, sldb, IR, graph_ui) se pasaron a paseo y se revirtieron el mismo día: siguen con
  scion hasta el cambio. Para hacerlo, revertir los commits «desk: dispatch vuelve a scion hasta el cambio a paseo».
- El daemon corre como `systemctl --user` `paseo.service` (127.0.0.1:6767, sin relay).

## Falta

- Retirar scion: `runtime/scion.py`, plantillas `.scion/`, imagen de pi, hub, y los espacios `mepu-scion` y
  `ftcourier-scion`. Esperar unos despachos reales con paseo antes.
- La identidad que despierta un desk (`identity.command`) sigue con `scion message --wake`: pasa a
  `paseo send --no-wait {agent} ...` cuando se use.

## scion actualizado mientras tanto (28-11)

- Fork `jpruizAntonIA/scion` con merge de upstream `v0.4.0-preview.4`; `main` del fork en `1318fb842`. Se conservaron
  los parches propios: el listener de la API del hub para agentes, los hooks deskops-tools, el build por stdin y las
  plantillas de deskops. El harness de pi es el de upstream, con DeepSeek como modelo por omisión y `DEEPSEEK_API_KEY`
  como única clave (con la lista de upstream, el secreto del proyecto terminaba como `ANTHROPIC_API_KEY`).
- Binario: `~/.local/bin/scion` = `/mnt/ssd/herramientas/scion-fork/1318fb842/scion`. El anterior quedó en
  `~/.local/bin/scion-27ea36b8`, con el respaldo de `hub.db` y la configuración en `~/.scion/backup-27ea36b8/`.
- Web: `~/scion-build/web-v0.4.0-preview.4/web/dist/client`.
- `sciontool` nuevo en los contenedores sin rehacer imágenes: el server corre con
  `SCION_DEV_BINARIES=/mnt/ssd/herramientas/scion-fork/1318fb842/container-bin` (montado en `/opt/scion/bin`, primero
  en el PATH). Un `scion server restart` sin esa variable vuelve al `sciontool` de la imagen (f6e623c69).
- Al arrancar, el server reescribe `~/.scion/harness-configs/*` con los harness que trae embebidos.
- Probado: agentes pi (deepseek-flash) y claude (oauth) en mepu-scion responden.

## UI web en la tailnet (30-11-2026)

- El daemon trae su UI web (`features.webUi.enabled: true` en `~/.paseo/config.json`). Sigue escuchando solo en
  127.0.0.1:6767.
- `paseo-tailnet.service` (unidad de usuario, `~/.local/share/paseo-tailnet/forward.js`) reenvía
  100.98.206.22:6767 → 127.0.0.1:6767. Abrir `http://server:6767` desde cualquier equipo de la tailnet.
- `daemon.hostnames`: `server`, `server.tail21161f.ts.net`, `100.98.206.22` (si no, el daemon rechaza el Host).
- Sin contraseña: la tailnet es la autenticación. Si hace falta, `paseo daemon set-password`.
- HTTPS con `tailscale serve` queda pendiente: Serve está desactivado en la tailnet y se activa en la consola de
  admin.
