# Felidbar

![Felidbar • Material 3 Expressive para Windows](.github/assets/GitHub-Banner.png)

<p align="center">
  <a href="https://github.com/amnweb/yasb"><img alt="YASB 3.0" src="https://img.shields.io/badge/YASB-3.0-b4befe?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://www.microsoft.com/windows/windows-11"><img alt="Windows 11" src="https://img.shields.io/badge/Windows-11-89b4fa?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://doc.qt.io/qt-6/qtquick-index.html"><img alt="Qt Quick" src="https://img.shields.io/badge/Qt-Quick-a6e3a1?style=for-the-badge&amp;logo=qt&amp;logoColor=a6e3a1&amp;labelColor=313244"></a>
  <a href="https://m3.material.io/styles/color/dynamic-color/overview"><img alt="Material You" src="https://img.shields.io/badge/Material-You-f5c2e7?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/License-MIT-f9e2af?style=for-the-badge&amp;labelColor=313244"></a>
</p>

[English](README.md) · **Português brasileiro** · [Instalação](#instalação) · [Galeria](#galeria) · [Histórico de mudanças](changelog.json)

A Felidbar leva o Material 3 Expressive ao [YASB 3](https://github.com/amnweb/yasb). Uma barra superior compacta de 38 px, com cores adaptáveis, grupos configuráveis e controles para o dia a dia.

## Recursos

- **Aparência:** Clássico ou Pílulas, barra de largura completa ou flutuante, cores adaptáveis e widgets configuráveis.
- **Central de Controle:** atalhos rápidos, rede, Bluetooth, monitores, áudio e mídia; periféricos Logitech opcionais. Os atalhos evitam consultas desnecessárias durante a navegação rápida e continuam atualizando os estados enquanto a página está aberta.
- **Dia a dia:** clima, calendário, iCal, alarmes, temporizadores, notas, tarefas, área de transferência, Iniciador rápido e wallpapers.
- **Sistema:** notificações, bandeja, monitor de hardware e rede, atualizações e controles opcionais do Komorebi/WHKD.

## Instalação

> Faça backup da configuração e dos dados do YASB primeiro. A Felidbar substitui a configuração. Execute o YASB como usuário normal.

**Requisitos:** YASB 3, Windows 11, Segoe UI Variable, Material Symbols Rounded e Windows PowerShell. JetBrainsMono NFP é opcional.

**GitHub (v2):** [Baixe o ZIP mais recente](https://github.com/scartoni/felidbar/archive/refs/heads/main.zip). Extraia, encerre o YASB, mova a configuração anterior para um local seguro, copie o conteúdo extraído para `%USERPROFILE%\.config\yasb\` e inicie o YASB.

**Catálogo oficial (v1):**

```powershell
yasbc addons install scartoni.felidbar
```

Use `yasbc addons update scartoni.felidbar` para atualizar instalações gerenciadas pelo catálogo. A atualização do catálogo para v2 ainda não foi publicada.

## Galeria

As prévias ilustrativas usam dados de exemplo. Clique na imagem para abrir em tamanho original.

[![Clássico e Pílulas, barra de largura completa e flutuante](.github/assets/01-Make-it-yours.png)](.github/assets/01-Make-it-yours.png)

[![Cores adaptáveis](.github/assets/02-Adaptive-colors.png)](.github/assets/02-Adaptive-colors.png)

| Central de Controle | Dia a dia |
| :---: | :---: |
| [![Central de Controle](.github/assets/03-Control-Center.png)](.github/assets/03-Control-Center.png) | [![Dia a dia](.github/assets/04-Everyday-essentials.png)](.github/assets/04-Everyday-essentials.png) |
| **Ferramentas rápidas** | **Monitor de hardware** |
| [![Ferramentas rápidas](.github/assets/07-Quick-Tools.png)](.github/assets/07-Quick-Tools.png) | [![Monitor de hardware](.github/assets/05-Hardware-Monitor.png)](.github/assets/05-Hardware-Monitor.png) |

[![Configurações e personalização](.github/assets/06-Settings-Customization.png)](.github/assets/06-Settings-Customization.png)

<p align="center"><a href=".github/assets/00-Cover.png"><img src=".github/assets/00-Cover.png" alt="Capa da Felidbar" width="240"></a></p>

## Personalização

Abra **Primeiros passos** ou clique com o botão direito na barra para acessar **Configurações**. Altere temas, layout, ordem e visibilidade dos widgets e atalhos. A barra superior oferece Clássico/Pílulas e margens flutuantes opcionais. Use **Personalizar** na Central para reorganizar seus atalhos e painéis de áudio e mídia.

| Atalho padrão | Ação |
| --- | --- |
| Alt + Espaço | Iniciador rápido |
| Ctrl + Alt + W | Galeria de papéis de parede |
| Alt + Shift + V | Histórico da área de transferência |

<details>
<summary>Mais detalhes de uso e recuperação de layout</summary>

- A bandeja tem os modos Lista e Compacto, com cinco ícones por linha. Periféricos Logitech compatíveis aparecem quando detectados. A temperatura abre a previsão; o relógio abre o calendário.
- **Notas e tarefas:** notas rápidas e organização de tarefas em um painel compartilhado.

### Como aplicar mudanças de layout

Ao aplicar margens, ordem ou visibilidade dos widgets, telas ou opções de atualização, a Felidbar grava o `config.yaml` ativo. O YASB recarrega quando o monitoramento de arquivos está habilitado; caso contrário, recarregue-o manualmente.

### Widgets externos

Instale o widget pelo **YASB Addons** e inclua o ID exato uma única vez em `left`, `center` ou `right`, dentro de `bars.primary-bar.widgets` no `config.yaml`. Por exemplo, adicione `- amnweb.agenda` junto às entradas existentes. Salve e recarregue o YASB se necessário. **Configurações → Widgets → Organizar** gerencia apenas os IDs já declarados no YAML. Use essa tela para conferir a prévia, reordenar ou desativar widgets. Remover uma entrada ausente altera apenas a lista da barra, sem apagar arquivos ou dados.

As prévias usam os nomes reais dos arquivos QML. Widgets externos que herdam o tema por `Settings` usam as fontes de ícones nativas do YASB. Os widgets da Felidbar, inclusive `local.clipboardhistory`, mantêm Material Symbols Rounded.

### Recuperar o layout após uma atualização

A substituição da configuração pode arquivar as pastas dos widgets externos. **Reinstale os widgets desejados e reinicie o YASB antes de confirmar Restaurar**. No layout de fábrica intacto, a recuperação confere os IDs salvos individualmente. Só inclui addons instalados com arquivos correspondentes e manifesto válido, quando presente. A restauração preserva grupo, ordem e estado de ativação. Addons ausentes não são instalados nem inseridos no YAML. Se já confirmou sem eles, reinstale-os e inclua os IDs no `config.yaml`.

Faça backup do YAML ativo e da pasta de dados. A inicialização não regrava o YAML; abra Configurações e escolha **Restaurar** ou **Manter atual** quando houver recuperação disponível. Fechar Configurações adia a decisão. Um perfil salvo só é combinado com o YAML de fábrica intacto. Layouts antigos reconhecidos podem ser convertidos para o topo preservando ordem e visibilidade; revise barras personalizadas, IDs repetidos e listas de telas. Alterações externas são verificadas antes de gravar.

`Notes`/`Todo` passam a ser `NotesAndTasks`; `Clock`/`Weather` passam a ser `Day`. Bluetooth e Monitores independentes ficam agora na Central; indicadores de disco e rede no Monitor de hardware. Se tinha um ID físico de disco salvo, escolha a letra da unidade principal.

</details>

## Assinaturas de calendários

Abra o relógio → **Agendas** e adicione uma assinatura iCal somente leitura (endereço privado iCal do Google Agenda, link ICS publicado do Outlook ou link compatível do iCloud). As agendas visíveis sincronizam na inicialização e a cada 15 minutos, mesmo com o painel fechado. Para sincronizar agora, use o botão de atualizar ao lado de **Agendas**. Ele fica desativado durante a sincronização e oculto quando não há agendas visíveis.

Há suporte a eventos recorrentes e links de reunião; os lembretes locais são separados. Eventos em cache são mantidos se a atualização falhar. Recorrências e fusos complexos podem divergir do provedor.

**Privacidade:** trate links iCal como senhas. Prefira uma variável no `.env` do YASB, como `%WORK_ICAL%`. URLs diretas e eventos em cache ficam localmente em texto simples. Nunca compartilhe links privados ou eventos em capturas ou issues. O addon independente `amnweb.agenda` é opcional.

## Integrações e dados

- [Matugen](https://github.com/InioX/matugen) para cores do papel de parede.
- [Komorebi](https://github.com/LGUG2Z/komorebi) para espaços de trabalho e controles de layout.
- [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) para temperatura opcional da CPU (`http://localhost:8085/data.json`); GPU e discos usam monitores nativos do YASB.

<details>
<summary>Fontes de dados e solução de problemas</summary>

O clima usa Open-Meteo, feriados usam [Nager.Date](https://date.nager.at/), letras consultam LRCLIB com o título e artista, e assinaturas consultam seu provedor. Alguns controles do Windows e operações de gravação protegida usam PowerShell; o pareamento Bluetooth usa um componente local em C#.

**Configurações → Atalhos → Visualizador de teclas** integra o [Show Keys de amnweb](https://github.com/amnweb/yasb-addons/tree/main/widgets/amnweb/showkeys) ([MIT](integrations/ShowKeys/LICENSE)). Começa desligado e mantém sua escolha após reiniciar. Quando ativo, um leitor local em PowerShell exibe atalhos e teclas especiais sem gravar nem enviar as teclas pressionadas. A prévia funciona sem ativar o leitor.

- Ícones ausentes: instale Material Symbols Rounded. Se houver cortes em DPI alto, reduza widgets visíveis ou ícones fixados.
- Apps ausentes na bandeja: execute o YASB como usuário normal e atualize a bandeja no menu. Alt + clique esquerdo fixa/desafixa.
- Faça backup de `%LOCALAPPDATA%\YASB\data\scartoni.felidbar\` e da pasta de dados `local.clipboardhistory` antes de reparar ou atualizar.
- Fechamento inesperado: [abra uma issue](https://github.com/scartoni/felidbar/issues/new/choose) com passos para reproduzir, versão do YASB e logs revisados.

A validação prolongada e com vários monitores físicos continua em andamento.

</details>

## 💜 Créditos e inspirações

Criada por [scartoni](https://github.com/scartoni), com inspiração em [Catppuccin](https://catppuccin.com/), Material You e [Material 3 Expressive](https://m3.material.io/).

Scartoni mantém a Felidbar, com assistência de IA no desenvolvimento por meio do OpenCode.

Um agradecimento especial aos criadores que inspiraram a Felidbar:

- [MrDLingters](https://github.com/MrDLingters) — [Akira](https://github.com/MrDLingters/Akira_YASB), [Shibumi](https://github.com/MrDLingters/Shibumi_YASB), [Okinami](https://github.com/MrDLingters/Okinami_YASB) e [Kirakira](https://github.com/MrDLingters/Kirakira_YASB)
- [SleepyCatHey](https://github.com/SleepyCatHey) — [Ultimate Win11 Setup](https://github.com/SleepyCatHey/Ultimate-Win11-Setup)
- [AshbornXS](https://github.com/AshbornXS) — [Yasbelestia](https://github.com/AshbornXS/yasbelestia)
- [markox92](https://github.com/markox92) — [Orrery](https://github.com/amnweb/yasb-addons/tree/main/configs/markox92/orrery)

Obrigado aos desenvolvedores do [YASB](https://github.com/amnweb/yasb) (projeto original: [da-rth/yasb](https://github.com/da-rth/yasb)) e à comunidade [YASB Addons](https://github.com/amnweb/yasb-addons), especialmente [amnweb](https://github.com/amnweb) e [avodahrwx](https://github.com/avodahrwx), por compartilharem seu trabalho.

- Referências de paletas: [Catppuccin](https://github.com/catppuccin/palette), [Dracula](https://github.com/dracula/dracula-theme), [Nord](https://github.com/nordtheme/nord), [Gruvbox Material](https://github.com/sainnhe/gruvbox-material), [Everforest](https://github.com/sainnhe/everforest) e [Kanagawa](https://github.com/rebelot/kanagawa.nvim).
- Clima: [Open-Meteo](https://open-meteo.com/); letras: [LRCLIB](https://lrclib.net/). Segoe UI Variable, Material Symbols Rounded, [Matugen](https://github.com/InioX/matugen), [Komorebi](https://github.com/LGUG2Z/komorebi) e [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) são externos e não estão incluídos no pacote. Nomes e logos pertencem aos respectivos proprietários.

Consulte [LICENSE](LICENSE) para a licença MIT e todos os avisos de copyright. As licenças dos componentes permanecem junto ao código.
