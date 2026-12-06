# Fase 2: APK próprio do MollyPeka Terminal

## A pegadinha técnica

Todos os pacotes do Termux (node, python, git...) são compilados com o caminho
`/data/data/com.termux/files/usr` gravado dentro deles. Se o app tiver outro nome de pacote
(ex.: `com.mollypeka.terminal`), esse caminho muda e **todos os pacotes precisam ser recompilados**.
Isso exige manter um repositório de pacotes próprio, que é um trabalho enorme.

## Caminhos possíveis

1. **Fork que mantém `com.termux`** (recomendado no início)
   - Muda nome visível, ícone, tela inicial, tema, teclas e já vem com o `mpt` instalado.
   - Usa os pacotes oficiais do Termux sem recompilar nada.
   - Limite: substitui o Termux no celular (não dá para ter os dois) e não pode ir para a Play Store com esse nome de pacote.
   - É o caminho usado por forks conhecidos da comunidade.

2. **Fork com nome próprio + pacotes recompilados**
   - App 100% seu, pode coexistir com o Termux.
   - Precisa recompilar os pacotes com o `termux-packages` mudando `TERMUX_APP_PACKAGE`,
     e hospedar o repositório (GitHub Releases/Pages servem).
   - Dá para automatizar no GitHub Actions, mas leva horas de build.

## Build sem PC

O APK pode ser compilado no **GitHub Actions**: o código fica no repositório, o Actions gera
o APK e você baixa direto no celular pela aba Actions/Releases.

## Licença

O app do Termux é GPLv3. Um fork precisa continuar GPLv3, com o código aberto no GitHub e o
aviso de que deriva do Termux.

## O que muda no fork (checklist)

- [ ] `app_name` e ícone (gato pixel rosa)
- [ ] Tela de boas-vindas própria
- [ ] Bootstrap já com `git curl jq` e o `mpt` instalado
- [ ] Tema MollyPeka e teclas extras por padrão
- [ ] Botão "Perguntar ao Claude" na barra de teclas extras (atalho para `mpt chat`)
