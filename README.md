# CBF Calendário

Aplicação de **console interativa** para explorar o calendário de jogos da CBF
(Confederação Brasileira de Futebol) direto no terminal: você escolhe a data,
o campeonato e o jogo, e vê o **placar**, **quem venceu**, as **estatísticas** e
a **linha do tempo** com o minuto de cada evento da partida.

A interface é construída com o ecossistema [TTY](https://ttytoolkit.org/),
deixando o terminal bonito e fácil de usar (menus com setas, filtros, caixas,
tabelas, spinners e cores).

---

## O que a aplicação faz

O fluxo é dividido em 4 etapas:

1. **Data** — informe a data dos jogos (`dd/mm/aaaa`) ou pressione ENTER para usar hoje.
2. **Campeonatos** — escolha entre os campeonatos/séries disponíveis no dia (com filtro por digitação).
3. **Jogos** — escolha o confronto (mostra placar atual, horário e rodada).
4. **Resultado** — exibe:
   - Cabeçalho com local, data e rodada
   - Caixa de **placar final** e o **vencedor** (inclusive decisão por pênaltis)
   - Tabela de **estatísticas do confronto** (gols e substituições por time)
   - Tabela de **eventos registrados** (gols, cartões, penalidades)
   - **Linha do tempo**: cada evento com período (1º/2º tempo, prorrogação, pênaltis), minuto, tipo, atleta e clube

---

## Stack utilizada

| Camada | Tecnologia |
|---|---|
| Linguagem | **Ruby 3.x** |
| Dados | [`cbf_calendario`](https://rubygems.org/gems/cbf_calendario) — consome a API pública da CBF |
| Interface (TTY) | `tty-prompt` (menus/entradas), `tty-box` (caixas), `tty-table` (tabelas), `tty-spinner` (carregamento), `tty-font` (banner), `pastel` (cores), `tty-screen` / `tty-cursor` |
| Gerenciamento de dependências | **Bundler** (`Gemfile` / `Gemfile.lock`) |
| Empacotamento Windows | [`ocran`](https://rubygems.org/gems/ocran) (gera o `.exe`) + `rcedit` (metadados do executável) |
| CI / Build | **GitHub Actions** (runner Windows) |

---

## Estrutura do projeto

```text
cbf/
├─ cbf_calendario.rb                  # Aplicação principal (interface TTY)
├─ Gemfile / Gemfile.lock             # Dependências do projeto
├─ build_windows.bat                  # Gera o .exe no Windows (com ícone + metadados)
├─ assets/
│  ├─ icon.ico                        # Ícone multi-resolução do executável
│  └─ icon.png                        # Arte-fonte do ícone
├─ .github/workflows/build-windows.yml # Build + Release automático no Windows
├─ .gitignore
└─ README.md
```

---

## Como rodar a partir do código (Ruby)

Funciona em **macOS, Linux e Windows**.

### Pré-requisitos
- Ruby 3.x instalado
- Bundler (`gem install bundler`)

### Passos

```bash
# 1. Instalar as dependências
bundle install

# 2. Executar a aplicação
bundle exec ruby cbf_calendario.rb
```

> Dica: use as **setas** para navegar nos menus, **Enter** para selecionar,
> comece a **digitar** para filtrar a lista de campeonatos e **Ctrl+C** para sair.

---

## Executável para Windows (.exe)

> **Onde está o executável?**
> O `.exe` **não fica versionado no repositório** (ele é gerado no build). Você o
> obtém de uma destas formas:

### Opção 1 — Baixar do GitHub (recomendado, sem precisar de Windows)

O projeto possui um workflow que gera o executável em um runner Windows.

- **Build manual:** aba **Actions → Build Windows EXE → Run workflow**.
  Ao terminar, baixe o arquivo em **Artifacts → `cbf-calendario-windows`**.
- **Release por tag:** ao publicar uma tag `v*`, o `cbf-calendario.exe` é anexado
  automaticamente na página de **Releases**:

  ```bash
  git tag v1.0.0
  git push origin v1.0.0
  ```

  O binário ficará disponível em **Releases → v1.0.0 → Assets → `cbf-calendario.exe`**.

### Opção 2 — Gerar localmente no Windows

Em uma máquina Windows com [RubyInstaller](https://rubyinstaller.org) (Ruby 3.x + MSYS2/DevKit):

```bat
build_windows.bat 1.0.0
```

Isso instala as dependências, empacota com o Ocran (incluindo o ícone) e grava os
metadados com o `rcedit`. O resultado é o arquivo **`cbf-calendario.exe`** na raiz
do projeto.

> Para gravar os metadados (nome do produto, versão etc.) localmente, instale o
> rcedit: `choco install rcedit -y`. Sem ele, o `.exe` é gerado normalmente, apenas
> sem as propriedades preenchidas.

Depois de gerado, basta dar **duplo clique** no `cbf-calendario.exe` (ou rodá-lo
pelo Prompt/PowerShell). Ele é autossuficiente — não precisa ter o Ruby instalado
na máquina que vai executar.

---

## Como funciona por dentro

A aplicação usa três métodos principais do gem `cbf_calendario`:

- `CbfCalendario.jogos_do_dia(data)` — lista todos os jogos do dia (campeonato, série, mandante, visitante, horário, placar, rodada, `id_jogo`).
- `CbfCalendario.jogo_partida(id_jogo)` — detalhes completos da partida (times, gols, pênaltis, `registros` de eventos).
- `CbfCalendario.estatisticas_agregadas(jogo)` — estatísticas derivadas da súmula (gols, cartões, substituições, eventos por tipo).

O código (`cbf_calendario.rb`) está organizado na classe `CbfConsole::App`, separando:
layout/utilidades, coleta de dados (com spinner e tratamento de erros), navegação
entre menus e a tela de resultado (placar, estatísticas e linha do tempo).

> Observação: a aplicação faz requisições à internet (API pública da CBF), então é
> necessário ter conexão ao executar.

---

## Licença e dados

Os dados exibidos são públicos e provenientes da CBF. Este projeto é apenas um
cliente de terminal para consulta.
