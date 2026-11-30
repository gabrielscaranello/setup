# 🚀 Desktop Setup

Bem-vindo! Este repositório automatiza a configuração de um ambiente de desenvolvimento desktop Linux, funcionando em várias distribuições (Debian, Linux Mint, LMDE, Fedora, Arch Linux, openSUSE Leap & Tumbleweed).

🇺🇸 **English Documentation:** [README.md](README.md)

> [!WARNING]
> Este projeto está em fases iniciais de desenvolvimento e estudo. Ele **não está completo** e muita coisa **pode mudar**. Use por sua conta e risco.

✨ O que é
--------

Uma coleção de scripts modulares e idempotentes (`scripts/**/*.sh`) organizados por domínios para instalar e configurar ferramentas de desenvolvimento, runtimes, fontes e ambientes gráficos em várias distribuições Linux.

💡 Motivação e Contexto
-----------------------

Este projeto nasceu para unificar e centralizar diversos repositórios isolados de configuração em uma única base de código, facilitando meu fluxo diário de [distro-hopping](https://en.wiktionary.org/wiki/distro-hopping) (o hábito comum de testar e alternar frequentemente entre diferentes distribuições Linux):

- 🌀 [gabrielscaranello/debian](https://github.com/gabrielscaranello/debian)
- 🌿 [gabrielscaranello/mint-setup](https://github.com/gabrielscaranello/mint-setup)
- 🎩 [gabrielscaranello/fedora-setup](https://github.com/gabrielscaranello/fedora-setup)
- 🐧 [gabrielscaranello/arch-setup](https://github.com/gabrielscaranello/arch-setup)
- 🔷 [gabrielscaranello/zorin-setup](https://github.com/gabrielscaranello/zorin-setup)
- 🦎 [gabrielscaranello/opensuse](https://github.com/gabrielscaranello/opensuse)

---

> [!NOTE]
> **Setup Pessoal vs. Utilitário Geral**: Este repositório foi construído sob medida para atender ao meu fluxo de trabalho, preferências e opiniões pessoais. Ele é compartilhado abertamente com a comunidade como referência e inspiração para scripts multi-distro modulares.
>
> Caso procure um utilitário pós-instalação completo e de propósito geral voltado para a comunidade em geral, confira o [Linux Toys](https://github.com/psygreg/linuxtoys).
>
> Minhas configurações de usuário e dotfiles são mantidas separadamente em [gabrielscaranello/dotfiles](https://github.com/gabrielscaranello/dotfiles) (com uma possível integração futura planejada por aqui).

🎯 Objetivos
-----------

- Centralizar e automatizar a provisão de um ambiente dev desktop.
- Manter scripts genéricos, reutilizáveis e distribuídos por gerenciador de pacotes.
- Facilitar testes e manutenção com scripts modulares.

🐧 Distribuições & Ambientes Gráficos Suportados
------------------------------------------------

| Distribuição                 | Gerenciador de Pacotes | Ambientes Gráficos (DE) | Runner Dedicado                                                              |
| :--------------------------- | :--------------------- | :---------------------- | :--------------------------------------------------------------------------- |
| **Debian 13 (Trixie)**       | `apt`                  | GNOME, KDE Plasma       | `runners/debian.sh` (`./main.sh debian`)                                     |
| **Linux Mint 22.x**          | `apt`                  | Cinnamon                | `runners/linuxmint.sh` (`./main.sh linuxmint`)                               |
| **LMDE 7 (Gigi)**            | `apt`                  | Cinnamon                | `runners/lmde.sh` (`./main.sh lmde`)                                         |
| **Fedora 45**                | `dnf`                  | GNOME, KDE Plasma       | `runners/fedora.sh` (`./main.sh fedora`)                                     |
| **Arch Linux**               | `pacman`               | GNOME, KDE Plasma       | `runners/arch.sh` (`./main.sh arch`)                                         |
| **openSUSE Leap/Tumbleweed** | `zypper`               | GNOME, KDE Plasma       | `runners/opensuse.sh` (`./main.sh opensuse`)                                 |
| **WSL (Debian 13)**          | `apt`                  | CLI / WSLg              | `runners/wsl.sh` (`./main.sh wsl`) — [Guia de Instalação](docs/wsl-pt-br.md) |

⚡️ Começando (rápido)
---------------------

Execute o setup completo com detecção automática de distribuição, dispare pipelines específicos ou execute módulos isolados:

```sh
# Setup completo com autodetecção (Debian, Linux Mint, LMDE, Fedora, Arch, openSUSE Leap/Tumbleweed):
make all # Ou: ./main.sh all / ./main.sh

# Pipelines explícitos por distribuição:
./main.sh debian    # Executa o pipeline completo do Debian 13
./main.sh linuxmint # Executa o pipeline completo do Linux Mint
./main.sh lmde      # Executa o pipeline completo do LMDE 7
./main.sh fedora    # Executa o pipeline completo do Fedora 45
./main.sh arch      # Executa o pipeline completo do Arch Linux
./main.sh opensuse  # Executa o pipeline completo do openSUSE (Leap / Tumbleweed)
./main.sh wsl       # Executa o pipeline de desenvolvimento para WSL (CLI, Zsh, Docker, Gitflow, gh, Python, Go, NVM, Lazygit, Lazydocker, Neovim)

# Módulos ou ferramentas individuais:
make neovim   # Ou: ./main.sh neovim
make docker   # Ou: ./main.sh docker
make firewall # Ou: ./main.sh firewall

# Desenvolvimento, testes e inspeção:
make help             # Ver todos os comandos e módulos disponíveis (./main.sh help)
make lint             # Executa shellcheck nos scripts e testes bats (yarn lint:sh & yarn lint:bats)
make format           # Formata markdown e shell scripts via Prettier (yarn format)
make test             # Executa todos os testes (ex: DISTRO=debian FILTER=nvm)
make test-unit        # Executa apenas testes unitários rápidos
make test-integration # Executa apenas testes de integração em containers
make test-coverage    # Executa testes e gera relatórios de cobertura (kcov)
make clean            # Limpa artefatos temporários
```

📂 Arquitetura & Estrutura de Diretórios
---------------------------------------

- `main.sh` — Ponto de entrada central que redireciona para `runners/main.sh`
- `runners/` — Pipelines de instalação específicos por distribuição, registro declarativo de módulos e despachante CLI (`arch.sh`, `debian.sh`, `fedora.sh`, `linuxmint.sh`, `lmde.sh`, `opensuse.sh`, `wsl.sh`, `main.sh`, `_modules.sh`, `_utils.sh`)
- `Makefile` — Runner e alias de conveniência para `./main.sh`, testes e ferramentas de qualidade de código
- `scripts/` — Scripts modulares organizados por domínios (`apps/`, `desktop/`, `security/`, `system/`, `terminal/`, `toolchain/`, `utils/`)
- `scripts/_utils.sh` — Abstrações de sistema e gerenciadores de pacotes (carregadas de `scripts/utils/*.sh`)
- `scripts/packages.conf` — Mapeamento declarativo de pacotes entre distros
- `docs/` — Guias e documentações complementares (ex: [Guia de Instalação e Provisionamento do WSL](docs/wsl-pt-br.md))
- `openspec/` — Especificações de capacidades orientadas a testes (Spec-Driven Development / SDD)
- `tests/` — Testes unitários (Bats) e de integração multi-distro (Docker)
- `.husky/` — Git hooks (`pre-commit` executando `lint-staged`, `commit-msg` validando Conventional Commits)

🛠 Requisitos
------------

- **Setup do Sistema**: `sudo`, `git`, `bash`
- **Desenvolvimento & Qualidade de Código** (opcional): `node` e `yarn` (`corepack enable && yarn install` para habilitar hooks do Husky, Prettier e ShellCheck)
- **Suíte de Testes** (opcional): `docker` (para executar `make test` em containers isolados de cada distro)

## 📖 Mais informações

- Consulte o [docs/wsl-pt-br.md](docs/wsl-pt-br.md) para o guia oficial de instalação do WSL 3 (Debian 13, `systemd`, JetBrains Mono Nerd Font e disco persistente `.vhdx` `ext4`).
- Consulte o arquivo [CONTRIBUTING.md](CONTRIBUTING.md) para o template de scripts e o fluxo de contribuição.
- Consulte o arquivo [AGENTS.md](AGENTS.md) para regras operacionais de IA e governança de arquitetura.

Made with ❤️ — happy hacking!
