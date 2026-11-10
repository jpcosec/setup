# Drawer

Deferred desk work for setup lives here until it is promoted into active execution.

## Routed

- `scion-reemplazo-herdr.md` — propuesta de reemplazar Herdr por Scion conservando SLDB/DeskOps; integración de Pi, evidencia, migración y criterio de adopción. Revisión estática, sin piloto de runtime.
- `herdr-runtime-contract-gaps.md` — `desk/runtime.yaml` read by nobody (open), `herdr/init_opsys.py` duplicating the deskops initializer (resolved 2026-11-10: deleted, `install/init-herdr.sh` now calls `deskops runtime init`), and Herdr's lack of any agent trace or log rotation (open). The deskops-side counterpart lives in that repo's drawer.
- `install-scripts-and-readme-findings.md` — bugs in `install/lazygit.sh` and `install/nvim.sh`, plus a README that contradicts what `install.sh` actually does. Resolved 2026-11-10.
- `hermes-agent-evaluacion.md` — evaluación de Hermes Agent como sustrato de worker (no reemplazo de deskops), choque Kanban vs gobernanza por artefactos, y qué patrones robar. Sin verificar en runtime.
- `gap-sldb-modelos-repo-local.md` — gap dirigido a sldb (skill sin model_ref repo-local + bug hash_b ya corregido); en drawer porque el intake cross-repo está roto.
