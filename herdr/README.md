# Herdr runtime contract

Herdr is an external runtime dependency. Setup stores only the declarative
contract and integration defaults; it does not vendor Herdr or persist Herdr
pane, tab, process, or workspace IDs.

## Initialize Opsys

```bash
/home/jp/setup/install/init-herdr.sh
```

The script delegates to `deskops runtime init --root ~/setup`: DeskOps reads
`desk/config.json`, starts the Herdr server when needed, and creates or reuses
the Space labelled with this desk's `project_identity`, with Neovim, Yazi, and
tests. Add `--agents` to start one Pi agent pane per tracked role. The printed
Herdr IDs are runtime references; do not copy them into configuration files.

Opsys/DeskOps owns the semantic desk and execution plan. The adapter materializes
one Herdr workspace per desk, then creates tabs and panes before starting agents
or ordinary processes.

The adapter should capture IDs from Herdr JSON responses and persist them only as
runtime references in the corresponding execution state. A missing workspace is
reconstructible from the durable desk and execution documents.
