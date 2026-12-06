# 🐱 MollyPeka Terminal (`mpt`)

🇧🇷 Português · 🇺🇸 English · 🇪🇸 Español: the terminal follows your phone's language (`mpt language en`). Commands work in any language: `mpt install` = `mpt instalar`.

Terminal do Android baseado no Termux, com visual preto e rosa, comandos em português e o Claude dentro.

## Instalar (no Termux)

```bash
pkg install -y unzip
termux-setup-storage            # libera acesso à pasta Download (aceite a permissão)
cd ~ && unzip -o /sdcard/Download/mollypeka-terminal.zip
bash mollypeka-terminal/instalar.sh
exec bash
```

Depois:

```bash
mpt chave       # cola a chave da API do Claude
mpt ajuda       # lista de comandos
```

## Claude Code com a sua conta

```bash
mpt claude instalar   # 1ª vez: baixa um Ubuntu leve e o Claude Code oficial (~150 MB, use Wi-Fi)
mpt claude            # abre o Claude Code na pasta atual; na 1ª vez faça login com sua conta Claude
```

Cada pessoa que instala o pacote entra com a própria conta (Pro ou Max). Depois disso,
`mpt ia` e `mpt chat` usam essa conta automaticamente, sem chave de API.
O Claude Code oficial não roda direto no Android, por isso ele fica num Ubuntu (proot-distro)
que enxerga as mesmas pastas do Termux.

Para o Claude mexer em mais coisas do celular (notificações, câmera, SMS, bateria...):
instale o app **Termux:API** (F-Droid) e rode `pkg install termux-api`. O Claude Code
sempre pede sua permissão antes de rodar um comando.

## 🐱 Molly, sua assistente

```bash
pkg install termux-api      # + app Termux:API (F-Droid) para voz, bateria e notificações
mpt molly                   # conversa (digite "voz" para falar com ela)
mpt molly "organiza minha pasta Download"
mpt cuidar                  # ela confere e conserta o celular
mpt cuidar agendar 08:00    # todo dia
mpt molly atalho            # rosto dela na tela inicial (app Termux:Widget)
```

Ela pensa com o Claude (sua conta, via `mpt claude`), aprende com o tempo (`mpt molly memoria`)
e nunca roda comandos sem sua confirmação. Comandos destrutivos são bloqueados.
Para mudar a aparência dela, troque `arte/folha.png` (ajuste as caixas das expressões em `arte/molly_da_imagem.py`) e rode `python3 arte/molly_da_imagem.py`.

## Comandos

| Comando | O que faz |
|---|---|
| `mpt instalar node 20` | instala linguagem (versão opcional) |
| `mpt remover python` | remove linguagem |
| `mpt versoes` | o que está instalado |
| `mpt novo site loja` | cria projeto (site, node, python, vazio) com Git |
| `mpt salvar "msg"` | add + commit + push |
| `mpt puxar` | git pull |
| `mpt conectar <url>` | liga a pasta ao GitHub |
| `mpt ia "pergunta"` | pergunta rápida ao Claude |
| `comando 2>&1 \| mpt ia` | manda a saída/erro pro Claude |
| `mpt chat` | conversa com o Claude |
| `mpt rodar <cmd>` | roda e, se der erro, o Claude explica |
| `mpt chave [modelo <nome>]` | chave da API e modelo |
| `mpt ext lista/loja/instalar/criar/remover` | extensões |
| `mpt tema [nome]` | cores (mollypeka, noite) |
| `mpt status` | resumo |
| `mpt atualizar` | atualiza terminal e pacotes |

Atalhos: `i`=instalar, `s`=salvar, `p`=puxar, `c`=chat, `r`=rodar.

## Extensões

Uma extensão é uma pasta com um executável `run`. Instalada, vira comando: `mpt <nome>`.
Crie uma com `mpt ext criar meu-comando` e edite `~/.mpt/ext/meu-comando/run`.
Para publicar: coloque num repositório do GitHub e adicione uma linha em `extensoes/indice.txt`.

## Traduzir para um idioma novo

1. Copie `idiomas/en.sh` para `idiomas/<código>.sh` (ex.: `fr.sh`)
2. Traduza só o texto da direita de cada linha (mantenha os `%s`)
3. Adicione o código em `MPT_IDIOMAS` (`lib/i18n.sh`) e os nomes dos comandos em `idiomas/comandos.txt`
4. Mande um pull request

## Estrutura

```
bin/mpt          comando principal
lib/             visual, config, pacotes, conexão com o Claude, prompt
comandos/        um arquivo por comando (fácil de criar novos)
tema/            cores e teclas extras do Termux
extensoes/       índice da loja de extensões
```

Para criar um comando novo do próprio terminal: crie `comandos/<nome>.sh` com uma função `principal()`.

## Desinstalar

```bash
bash ~/mollypeka-terminal/desinstalar.sh
```

Veja `FASE2-APK.md` para o plano do app próprio.
