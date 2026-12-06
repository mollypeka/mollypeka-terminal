# Novidades do MollyPeka Terminal

## 0.8.0
- Multiplataforma: Android (Termux), Linux, Mac, Windows (Git Bash) e WSL
- Instalação com um comando (instalar-web.sh e instalar.ps1) direto do GitHub; mpt atualizar puxa a versão nova
- Instala pacotes com o gerenciador de cada sistema: pkg, apt, dnf, pacman, zypper, apk, brew e winget
- Claude Code nativo fora do Android (instalador oficial); no Android continua no Ubuntu (proot)
- Voz da Molly no computador: say (Mac), voz do Windows, spd-say/espeak (Linux) ou a voz neural
- Manutenção agendada com cron (Linux/Mac/WSL) e Agendador de Tarefas (Windows)
- Correções de compatibilidade com o Mac (stat, sed, date, timeout)

## 0.7.0
- Ponte com o app da Molly (Android): mpt app libera o Termux para o app
- mpt molly --json / --confirmar: respostas em JSON para o app
- mpt molly servidor: mantém o Claude aberto e responde o app em frações de segundo
- Correção: saída dos comandos às vezes vinha vazia

## 0.6.1
- mpt molly microfone: testa o microfone e mostra como resolver (permissão, app Google, bateria)
- Modo sempre ligada mostra "ouvindo..." e o que ela ouviu, e avisa quando o microfone não pega nada
- Cérebro alternativo: mpt molly cerebro omniroute <chave> usa IAs gratuitas pelo OmniRoute; se falhar, volta para o Claude
- mpt omniroute instalar | iniciar | painel | parar
- mpt molly cerebro url <url> <modelo> [chave]: qualquer API compatível com OpenAI

## 0.6.0
- Molly sempre ligada: mpt molly sempre. Ela escuta o tempo todo e responde quando você chama "Molly, ..."; "Molly, pode descansar" desliga
- Muito mais rápida: o Claude fica aberto durante a conversa (não reinicia a cada pergunta), usa o modelo rápido (Haiku) e manda só o necessário
- Voz em streaming: começa a falar em cerca de 1 segundo; o texto aparece na hora
- Mais liberdade: mpt molly liberdade 1|2|3. No nível 2 (padrão) comandos seguros rodam sozinhos
- Mensagens, ligações, contatos, câmera e localização sempre pedem confirmação; comandos perigosos sempre bloqueados
- Ela conhece as ferramentas do celular (lanterna, volume, brilho, wi-fi, área de transferência, abrir apps por link, SMS, fotos...)
- No modo voz, confirma por voz ("sim", "pode") e conta o resultado falando
- mpt molly modelo rapido|normal|esperto
- Atalho "Molly sempre" na tela inicial

## 0.5.6
- Corrigido: "Não consegui pensar agora" ao conversar com a Molly (a opção de pesquisa engolia o pedido)
- Aviso do proot não aparece mais nos erros
- Personalidade da Molly atualizada para a nova aparência

## 0.5.5
- Mini Molly (rostinho de 5 caracteres) no lugar dos emojis: prompt, "pensando..." e balão de fala

## 0.5.4
- A Molly substitui os gatinhos: tela de abertura, cabeçalho e ícone
- Prompt e indicadores com coração vermelho (♥) no lugar do gato

## 0.5.3
- A Molly pesquisa na web pelo Claude quando a pergunta é sobre o mundo de agora (notícias, clima, preços, resultados) e diz a fonte

## 0.5.2
- Voz natural para a Molly: mpt molly voz neural (Francisca, Thalita e outras vozes neurais)
- mpt molly voz vozes lista as opções; mpt molly voz neural <nome> escolhe
- mpt molly voz android <motor> para escolher o motor do Android (ex.: Google)
- Tom de voz mais leve e boca sincronizada até o fim da fala

## 0.5.1
- Nova aparência da Molly: menina de cabelo preto e olhos vermelhos, a partir da folha de personagem (arte/folha.png)
- Expressões no terminal em pixel art de 30 colunas, com contorno claro para aparecer no fundo preto
- Notificações e atalho usam as imagens em alta da folha
- Para trocar a aparência: substitua arte/folha.png e rode python3 arte/molly_da_imagem.py

## 0.5.0
- Molly: assistente em pixel art (gatinha rosa com laço) com 6 expressões e boca que mexe quando fala
- mpt molly: conversa por texto ou voz; ela pensa com o Claude, propõe comandos e só roda com sua permissão
- Se um comando dela der erro, ela tenta consertar
- Bloqueio de comandos perigosos (apagar tudo, formatar, sudo)
- Memória que cresce com o tempo: mpt molly memoria / esquecer
- mpt cuidar: confere bateria, espaço, pacotes, versão e projetos; limpa cache e manda notificação com o rosto dela
- mpt cuidar agendar 08:00: manutenção diária automática; mpt cuidar config: backup e atualização automáticos
- mpt molly atalho: atalho com o rosto dela na tela inicial (Termux:Widget)
- Aparência editável em arte/molly_gerar.py

## 0.4.1
- Comando digitado errado sugere o certo (mpt atualiza → mpt atualizar)
- mpt atualizar não pede mais usuário e senha quando o repositório não existe

## 0.4.0
- Multilíngue: português, inglês e espanhol, detectado pelo idioma do celular
- Os comandos funcionam em qualquer idioma (mpt install = mpt instalar = mpt instalar)
- mpt idioma pt|en|es|auto para trocar
- Ajuda, tela de abertura, mensagens e status traduzidos
- Para traduzir para outro idioma: copie idiomas/en.sh e traduza o texto da direita

## 0.3.0
- Tela de abertura nova, no estilo painel, com o gato em pixel e seu nome (mpt nome)
- mpt tela: escolha completa, simples ou desligada
- mpt atualizar baixa a versão nova do GitHub e mostra o que mudou
- Aviso automático na tela quando sai versão nova
- mpt ideias: veja e vote nas ideias da comunidade sem sair do terminal
- mpt novidades: lista de mudanças

## 0.2.0
- mpt claude: Claude Code oficial com a sua conta Claude
- mpt ia e mpt chat usam sua conta quando o Claude Code está instalado
- mpt sugestao: manda ideias e bugs para o projeto

## 0.1.0
- Primeira versão: comandos mpt, tema preto e rosa, Git fácil, linguagens, extensões e Claude via API
