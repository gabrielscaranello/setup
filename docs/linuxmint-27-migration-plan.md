# Plano de Ação — Migração para Linux Mint 27 ("Adrien")

> **Branch**: `feat/linuxmint-27`
> **Referências oficiais**:
>
> - [New Features in Linux Mint 27 "Adrien"](https://www.linuxmint.com/rel_adrien_whatsnew.php)
> - [Linux Mint 27 Release Notes](https://www.linuxmint.com/rel_adrien.php)
>
> **Resumo técnico da nova versão**: Base **Ubuntu 26.04 LTS (`resolute`)**, **Linux kernel 7.0**, **Cinnamon 6.8** com suporte completo a **Wayland**, CJS em **SpiderMonkey 140**, novo screensaver integrado, novos XApps nativos (**Velocitty**, **Superlight**, **Unfold**, **Xepub**, **Clockenstein/Clocks**) e suporte LTS até 2031.

---

## Decisões Arquiteturais Definidas

- **Terminal padrão**: Remover `velocitty` via debloat e usar **Kitty** como em todas as demais distribuições (mantendo `gnome-terminal` na lista de debloat para preservar compatibilidade com **LMDE 7**).
- **Novos XApps preservados**: Manter **Xepub**, **Clockenstein** (Calendar & Clocks), **Superlight** e **Unfold**.
- **Desktop Apps no Mint 27**: Usar **Unfold** (no lugar de `file-roller` / `nemo-fileroller`) e **Superlight** (no lugar de `baobab`) no `linuxmint`, mantendo `file-roller`, `nemo-fileroller` e `baobab` para **LMDE 7** e demais sistemas Cinnamon.
- **Screenshot**: Manter **Flameshot** no Cinnamon, garantindo compatibilidade tanto em sessões **Wayland** quanto **X11**.
- **Escopo de versão e governança**: Migrar o ambiente de testes, specs e documentação diretamente do Mint 22.x para **Linux Mint 27 (Adrien)**, com aprovação explícita para atualizar também os arquivos protegidos (`AGENTS.md` e `CONTRIBUTING.md`).

---

## Etapa 1 — Especificações OpenSpec (SDD)

Atualizar as especificações antes das mudanças em código, conforme a política de Spec-Driven Development do repositório:

- [x] **`openspec/specs/system/linuxmint.md`**:
  - Atualizar referências de Mint 22.x (`noble`) para **Linux Mint 27 ("Adrien")** (`resolute` / Ubuntu 26.04 LTS).
  - Atualizar cenários de `get_linuxmint_base_codename` e política no-snap.
- [x] **`openspec/specs/system/debloat.md`**:
  - Adicionar `velocitty` na seção de debloat do Cinnamon (substituído por Kitty).
  - Documentar explicitamente a preservação de `xepub`, `clockenstein`, `superlight` e `unfold` no Linux Mint 27 (mantendo `thingy` no debloat).
- [x] **`openspec/specs/desktop/desktop-apps.md`**:
  - Documentar a seção de aplicativos do Cinnamon (`_install_cinnamon_apps`), diferenciando **Linux Mint** (usa **Unfold** e **Superlight** nativos; instala `gnome-calculator`, `gnome-disk-utility` e `vlc`) de **LMDE / Cinnamon genérico** (instala `file-roller`, `nemo-fileroller`, `gnome-calculator`, `gnome-disk-utility`, `baobab` e `vlc`).
- [x] **`openspec/specs/apps/screenshot-tool.md`**:
  - Atualizar versão listada de Linux Mint 22.3 para **Linux Mint 27 (Adrien)** mantendo Flameshot + permissões de portal.
- [x] **`openspec/specs/desktop/cinnamon.md`**:
  - Documentar compatibilidade do atalho do Flameshot com **Cinnamon 6.8 Wayland/X11** e notas sobre Cinnamon 6.8 (screensaver integrado, gestos 1:1).
- [x] **`openspec/specs/core/test-runner.md`**:
  - Atualizar referência do container de testes de `Linux Mint 22.x` para `Linux Mint 27 (Adrien)`.

---

## Etapa 2 — Ambiente de Testes Docker e Helper de Repositórios

Preparar a base Ubuntu 26.04 (`resolute`) e o repositório oficial `adrien` para permitir validação real em container:

- [x] **`tests/docker/linuxmint.Dockerfile`**:
  - Alterar imagem base `FROM ubuntu:24.04` → `FROM ubuntu:26.04`.
  - Atualizar `/etc/os-release` para:
    - `VERSION="27 (Adrien)"`
    - `PLATFORM_ID="platform:mint27"`
    - `VERSION_ID="27"`
    - `VERSION_CODENAME=adrien`
    - `UBUNTU_CODENAME=resolute`
  - Atualizar o APT source oficial do Mint de `wilma` → `adrien` (`http://packages.linuxmint.com adrien main upstream import backport`).
  - Validar build da imagem (`setup-test-linuxmint`), instalação de `ubuntu-system-adjustments` e preservação de `/etc/apt/preferences.d/nosnap.pref`.
- [x] **`scripts/system/linuxmint/_repositories.sh`**:
  - Atualizar o fallback de `get_linuxmint_base_codename` de `noble` para `resolute` (Mint 27 base).
- [x] **Auditoria de pacotes no Ubuntu 26.04 (`scripts/packages.conf`)**:
  - Verificado no container `setup-test-linuxmint` (`ubuntu:26.04` + `adrien`): todos os pacotes da coluna `DEBIAN` resolvem normalmente (`docker-compose` resolve via pacote virtual para `docker-compose-v2`; `velocitty`, `unfold`, `superlight`, `xepub`, `clockenstein-*`, `flameshot` 13.3 e `firefox` nativo confirmados). Nenhuma alteração necessária em `scripts/packages.conf`.

---

## Etapa 3 — Debloat e Desktop Apps (Velocitty, Unfold e Superlight)

Adaptar remoção de pacotes e instalação de aplicativos desktop às mudanças do Mint 27 sem quebrar o LMDE 7:

- [x] **`scripts/system/_debloat_packages.sh`**:
  - Adicionar `velocitty` em `COMMON_CINNAMON_DEBLOAT_PACKAGES` (mantendo `gnome-terminal` para LMDE 7).
  - Garantir que `xepub`, `clockenstein`, `superlight` e `unfold` **não** estejam na lista de remoção.
- [x] **`scripts/utils/_terminal.sh`**:
  - Avaliado: o Cinnamon/Nemo usa `org.cinnamon.desktop.default-applications.terminal exec` (já configurado para `kitty`), e o GLib usa `xdg-terminal-exec` / `x-terminal-emulator` / `gnome-terminal`. Nenhum symlink extra para `velocitty` é necessário.
- [x] **`scripts/desktop/setup-desktop-apps.sh`**:
  - Atualizar `_install_cinnamon_apps`:
    - Quando `get_distro_id` for `linuxmint`: instalar apenas `gnome-calculator`, `gnome-disk-utility` e `vlc` (evitando instalar `file-roller`, `nemo-fileroller` e `baobab` em duplicidade com **Unfold** e **Superlight**).
    - Para `lmde` e demais distros com Cinnamon: manter `file-roller`, `nemo-fileroller`, `gnome-calculator`, `gnome-disk-utility`, `baobab` e `vlc`.

---

## Etapa 4 — Cinnamon 6.8, Wayland e Flameshot

Garantir compatibilidade dos scripts de desktop e `dconf` com Cinnamon 6.8 (Wayland e X11):

- [x] **Atalho do Flameshot para Wayland/X11**:
  - Atualizado o comando do atalho customizado em `scripts/desktop/setup-cinnamon.sh` (`_configure_cinnamon_keybindings`) e `config/cinnamon/window-manager.dconf` com despacho session-aware (`case $XDG_SESSION_TYPE in wayland) exec env QT_QPA_PLATFORM=wayland flameshot gui;; *) exec flameshot gui;; esac`).
  - Confirmado que `scripts/apps/setup-screenshot-tool.sh` pré-autoriza `org.flameshot.Flameshot` em `org.freedesktop.impl.portal.PermissionStore`.
- [x] **Revisão dos arquivos `config/cinnamon/*.dconf`**:
  - **`config/cinnamon/shell.dconf`**:
    - Validado `[org/cinnamon/desktop/screensaver]` no `cinnamon-desktop-data 6.8.4+mint27`: todas as chaves permanecem idênticas e compatíveis.
    - Validado `[org/cinnamon/gestures]` no `cinnamon-common 6.8.7+mint27`: adicionado `_configure_cinnamon_gestures` em `scripts/desktop/setup-cinnamon.sh` aplicando `::follow` no `linuxmint` para habilitar animações 1:1 sem quebrar o `::end` no LMDE 7.
  - **`config/cinnamon/apps.dconf`**:
    - Validado no `mintupdate 7.1.14`: `hide-kernel-update-warning` foi removida do schema (inofensiva via `dconf load` e preservada para LMDE 7); demais chaves de `com.linuxmint.updates` permanecem válidas.
- [x] **Cinnamon Spices (`scripts/desktop/setup-cinnamon-spices.sh`)**:
  - Auditados metadados e código-fonte dos Spices: `transparent-panels-reloaded@marcelovbcfilho` usa APIs nativas do Shell (compatível com Wayland; validar em VM com CJS/SpiderMonkey 140), enquanto `color-picker@fmete` depende de `python-xlib` (`cp.py`, X11-only — limitação documentada para validação em Wayland).

---

## Etapa 5 — Testes Unitários e de Integração

Atualizar e expandir a cobertura de testes Bats para validar o comportamento específico do Mint 27 e preservar LMDE 7:

- [x] **`tests/unit/system/linuxmint/repositories.bats`**:
  - Atualizar/adicionar testes para Linux Mint 27 (`VERSION="27 (Adrien)"`, `VERSION_CODENAME=adrien`, `UBUNTU_CODENAME=resolute`) e novo fallback `resolute`.
- [x] **`tests/integration/system/linuxmint/repositories.bats`**:
  - Atualizar asserção de `get_linuxmint_base_codename` para esperar `resolute` no container Linux Mint 27.
- [x] **`tests/unit/system/debloat.bats`**:
  - Adicionar teste garantindo que `velocitty` é incluído no debloat do Cinnamon e que `xepub`, `clockenstein`, `superlight` e `unfold` não são removidos.
- [x] **`tests/unit/desktop/desktop-apps.bats`**:
  - Adicionar testes verificando que `_install_cinnamon_apps` pula `file-roller`, `nemo-fileroller` e `baobab` em `linuxmint`, mas continua instalando-os em `lmde`.
- [x] **`tests/unit/desktop/cinnamon.bats` e `tests/integration/desktop/cinnamon.bats`**:
  - Atualizar asserções do atalho do Flameshot caso o comando seja adaptado para detecção de Wayland/X11.

---

## Etapa 6 — Documentação e Arquivos de Governança

Sincronizar toda a documentação do repositório (incluindo arquivos protegidos previamente aprovados):

- [x] **`README.md` e `README-pt-br.md`**:
  - Atualizar a tabela de distribuições suportadas de `Linux Mint 22.x` para `Linux Mint 27 (Adrien)`.
- [x] **`AGENTS.md`** _(aprovado pelo mantenedor)_:
  - Atualizar versão suportada na lista inicial (`Linux Mint 27 (Adrien)`) e exemplo de `get_linuxmint_base_codename` (`resolute`, etc.).
- [x] **`CONTRIBUTING.md`** _(aprovado pelo mantenedor)_:
  - Atualizar versão suportada de `Linux Mint 22.x` para `Linux Mint 27 (Adrien)`.

---

## Etapa 7 — Validação Completa (Quality Gates)

Executar todas as validações obrigatórias (nunca rodar scripts de setup diretamente no host):

- [x] **Lint e formatação**:
  - `make format` (`exit 0`)
  - `make lint` (`yarn lint:sh` e `yarn lint:bats`, `exit 0`)
- [x] **Testes unitários**:
  - `make test-unit` (**826/826** passaram)
- [x] **Rebuild e testes de integração no Docker**:
  - Imagem `setup-test-linuxmint` reconstruída com `ubuntu:26.04` / `adrien`.
  - `./tests/run-tests.sh --integration --distro=linuxmint` (**149/149** passaram)
  - `./tests/run-tests.sh --integration --distro=lmde` (**149/149** passaram — zero regressão no LMDE 7)
- [ ] **Validação pós-migração em VM / Bare-Metal (manual, fora do Docker)**:
  - Testar sessão **Cinnamon 6.8 Wayland** (e X11): atalhos do Flameshot, portal de screenshot, `color-picker@fmete` (lembrar que depende de `python-xlib` / X11), `transparent-panels-reloaded`, novo screensaver, gestos 1:1 (`::follow`) e aplicativos nativos (**Unfold**, **Superlight**, **Xepub**, **Clockenstein**).
  - Em testes via VMware, lembrar da nota de lançamento: remover `xserver-xorg-video-vmware` para habilitar Wayland.
  - Caso deseje usar **Hibernação / Sleep Modes** no _System Administration_, avaliar posteriormente em `scripts/system/setup-swap.sh` se o tamanho do `/swapfile` (atualmente `RAM / 2`) precisa ser ajustado.
