# Prompt — replicar a configuração da TV AI PONT BR em uma nova TV

Você é um agente de codificação com ADB. Sua tarefa é deixar uma **TV Android real** com a mesma
configuração que foi aplicada em 31/12/2026 em uma TV Philco/Changhong **AI PONT BR**
(`device=redwood`, `product=ISDB92PL`, Android 14/API 34, build `UKNV.260504.001`, 1280×720,
~1 GB de RAM): debloat sem desinstalar, launcher CleanYourTV como Home com tema de filmes do TMDB,
Saimo TV em 1º lugar na dock, AnyDesk 6.4.0 com atalho `2305` e indicadores de privacidade
desligados, DNS Privado AdGuard, sem Spotify.

Este repositório é o `cleanyourtv` e já contém a pasta `ai-pont-br/` com o que é reutilizável:

- `ai-pont-br/debloat/01-telemetria-anuncios.txt`
- `ai-pont-br/debloat/02-homwee-preloads.txt`
- `ai-pont-br/debloat/03-nao-selecionados.txt`
- `ai-pont-br/tema-filmes/config.json`
- `ai-pont-br/gerar-wallpapers-filmes.ps1`

**Regras que valem para todo o trabalho** (leia `AGENTS.md` e `PROMPT.md` na raiz antes de começar):

- Trabalhe somente na TV indicada pelo proprietário. Nunca toque em outro IP/dispositivo nem em
  emulador. As capturas, backups e anotações locais (`backup/`, `shots/`, `work/`, `tools/adbkey/`)
  são privados e **não** podem ser commitados nem publicados.
- **Desative, nunca desinstale** (`pm disable-user --user 0`, um pacote por chamada). A única exceção
  autorizada é a troca do Saimo TV descrita na Fase 5; nada mais é desinstalado.
- Faça backup antes da primeira mudança. Nunca desative pacotes essenciais (`com.android.*`,
  `com.google.android.*` fora dos itens do checklist, `com.android.providers.*`, SystemUI, shell,
  telefone, Settings, Play Store/Services, TV ao vivo, HDMI, entradas, teclado, Bluetooth/controle).
- Não rode `com.cltv.fast` para "consertar" nada; ele volta ativo a cada boot pelo firmware.
- Não use root, não altere regras de segurança, não abra issues/PRs no upstream sem o proprietário
  pedir, não faça commit de APKs, chaves, senhas, IPs, nome de Wi-Fi, e-mails ou capturas da TV.
- **Não feche o ADB** até o proprietário autorizar. Quando autorizar, siga a seção final de
  `PROMPT.md` e valide com `tools\adb-closed.py`.

## Antes de começar — confirme com o proprietário

Pergunte/confirme e guarde as respostas:

1. **Destino:** `<ip-da-tv>:5555` (TV correta, mesma rede, depuração ADB autorizada).
2. **APKs fornecidos pelo proprietário** (não estão no repositório):
   - Saimo TV **2.7.56** assinado (`SaimoTV-Android-TVBox-Launcher-2.7.56-assinado.apk`), se a TV
     ainda não tiver o Saimo 2.7.56. Caminho: `<caminho-do-apk-saimo>`.
   - AnyDesk **6.4.0 v32** modificado (`AnyDesk 6.4.0 v32.apk`). Caminho:
     `<caminho-do-apk-anydesk>`.
   - Se os APKs não estiverem disponíveis, **pare e peça**; não substitua por outra versão/assinatura
     sem o proprietário concordar.
3. **Chave do TMDB** para gerar os wallpapers: `TMDB_API_KEY` no ambiente, `-TmdbKey` ou um arquivo
   local com `api_key = '...'` passado em `-PhpSource`. Nunca grave a chave no repositório.
4. **Checklist de preferências** (respostas usadas nesta configuração; confirme se continuam valendo):
   - Manter: UniTV IPTV (`com.integration.unitvsiptv`), AnyDesk, Downloader (`com.esaba.downloader`),
     Gerenciador de arquivos+ (`com.alphainventor.filemanager`), Chromecast integrado, atualização de
     firmware (`com.homwee.dmt.upgrade`).
   - TizenTube (`io.gh.reisxd.tizentube.fortaleza`) ativo e na dock; YouTube original
     (`com.google.android.youtube.tv`) continua desativado.
   - Sem Spotify; não tentar instalar APK dividido/base do Spotify.
   - TV ao vivo (`com.mediatek.wwtv.tvcenter`): instalada e habilitada, mas **oculta da tela inicial**;
     continua acessível pelo menu **Entradas** (HDMI 1, HDMI 2 e TV ao vivo).
   - Manter ADB aberto até o proprietário autorizar o fechamento.

## Preparação do ambiente

Na raiz do repositório, no PowerShell (adapte `<ip-da-tv>`):

```powershell
$env:TV_HOST = '<ip-da-tv>:5555'
$env:TV_ADB_BINARY = (Get-Command adb).Source   # ou o caminho do seu adb.exe
& $env:TV_ADB_BINARY connect $env:TV_HOST
python -m venv tools\venv                         # se tools\venv ainda não existir
tools\venv\Scripts\python.exe -m pip install -r tools\requirements.txt
```

O launcher precisa de JDK 17 e Android SDK com `platforms;android-34` e `build-tools;34.0.0`.
`tools\tv.py` não devolve código de erro do shell remoto; confira sempre o texto da saída.

## Fase 1 — Diagnóstico e backup

1. Confirme que é uma Android TV de verdade (não emulador): modelo, Android, build, espaço livre e
   lista de pacotes. Guarde o backup inicial em `backup/<data>_ai-pont-br/` (pasta ignorada):
   lista de pacotes, `pm list packages -d --user 0`, `getprop`, `settings` relevantes.
2. Anote o estado inicial: Home padrão, serviços de acessibilidade ativos, DNS privado, versões de
   Saimo/AnyDesk já instaladas, teclado, espaço livre em `/data` e pacotes que já vêm desativados
   de fábrica (não os reative sem motivo).

## Fase 2 — Debloat em 3 lotes

Aplique os lotes na ordem, um pacote por vez pelo script oficial do repositório (ele grava o registro
de restauração em `~/.cleanyourtv/`):

```powershell
tools\disable.ps1 -TvHost $env:TV_HOST ai-pont-br\debloat\01-telemetria-anuncios.txt
tools\disable.ps1 -TvHost $env:TV_HOST ai-pont-br\debloat\02-homwee-preloads.txt
tools\disable.ps1 -TvHost $env:TV_HOST ai-pont-br\debloat\03-nao-selecionados.txt
```

O que cada lote contém (não desative TizenTube; ele foi mantido ativo e está na dock):

- **Lote 1 (7):** `tv.anoki.acr.anokiacroptin`, `com.google.android.tvrecommendations`,
  `com.google.android.feedback`, `com.android.tv.feedbackconsent`, `com.google.android.partnersetup`,
  `com.google.android.syncadapters.calendar`, `com.cltv.fast`.
- **Lote 2 (7):** `com.homwee.aipont`, `com.homwee.store`, `com.homwee.help`,
  `com.homwee.chinstallapk`, `com.homwee.chtvmanager`, `com.homwee.upgrade`,
  `android.autoinstalls.config.homwee`.
- **Lote 3 (8):** `com.google.android.katniss`, `com.google.android.tv.remote.service`,
  `com.google.android.tts`, `com.google.android.backdrop`, `com.homwee.mmp.screenshare`,
  `com.homwee.multiscreenshare`, `com.homwee.mmp.fileexplorer`, `com.homwee.mmp.imageplayer`.

Observações:

- **`com.cltv.fast`** é reativado pelo firmware a cada boot. Não entre em loop de desativar; ele fica
  oculto da tela inicial pelas listas `hidden_apps` do launcher/tema. Depois do boot o esperado é
  ~21 pacotes do plano continuarem desativados e só `com.cltv.fast` voltar.
- **Google TTS:** depois de desativar `com.google.android.tts`, limpe os dados para liberar espaço
  (na TV original liberou ~200 MB; o pacote continua instalado e desativado):
  `tools\venv\Scripts\python.exe tools\tv.py "pm clear --user 0 com.google.android.tts"`.
- **Spotify:** não instale. O APK base enviado pelo proprietário em outra ocasião falhou com
  `INSTALL_FAILED_MISSING_SPLIT` e a Play Store o considera incompatível; o proprietário optou por
  ficar sem Spotify.
- **YouTube original** (`com.google.android.youtube.tv`) já vem desativado de fábrica; mantenha assim
  e não o inclua no restaurador.
- Tire capturas entre os lotes (`tools\tv.py --screenshot shots/...`) e confira
  `pm list packages -d --user 0` ao final.

## Fase 3 — Launcher CleanYourTV como Home

1. Confira `launcher/app/src/main/res/values/config.xml` (a única alteração de código permitida para
   esta TV; o arquivo já está ajustado neste repositório):
   - `dock_apps`: TizenTube, UniTV, Play Store, Downloader, Gerenciador de arquivos+ (o Saimo entra
     depois pelo `config.json` do tema, que é a configuração ativa).
   - `hidden_apps`: `com.mediatek.wwtv.tvcenter`, `com.android.tv.settings`, `com.cltv.fast`,
     `com.mitv.gallery`.
   - `live_tv_package`: `com.mediatek.wwtv.tvcenter`.
   - `columns`: `5` na base (o tema ativo usa `6`).
   - `power_on_home`: `true` (a TV abre sozinha na TV ao vivo no boot; o `HomeKeyService` devolve o
     Home depois).
   - O launcher não pode ganhar `INTERNET`, WebView, polling nem serviços em segundo plano.
2. Compile e instale pelo instalador oficial (ele só desativa o Home antigo depois de confirmar o
   novo; se o Home antigo não for `com.google.android.tvlauncher`, detecte o correto antes):

   ```powershell
   launcher\build-and-install.ps1 -TvHost $env:TV_HOST -StockLauncher com.google.android.tvlauncher -HomeKeyService
   ```

3. Valide o Home guard antes de seguir:

   ```powershell
   tools\venv\Scripts\python.exe tools\tv.py "cmd role get-role-holders android.app.role.HOME"
   tools\venv\Scripts\python.exe tools\tv.py "cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME"
   tools\venv\Scripts\python.exe tools\tv.py "dumpsys activity activities"
   ```

   O papel HOME, o `resolve-activity` e o `topResumedActivity`/`mFocusedApp` devem ser
   `com.gathin.tvhome/.MainActivity` (`isDefault=true`). O `HomeKeyService` aparece em
   `settings get secure enabled_accessibility_services`.
4. Reinicie a TV e confirme: `sys.boot_completed=1`, o Home volta a ficar em foco (o `power_on_home` +
   `HomeKeyService` desviam a TV ao vivo do boot; o primeiro botão do controle devolve o controle ao
   usuário) e o ADB continua respondendo.

## Fase 4 — Tema de filmes do TMDB e ajustes visuais

1. Gere os 10 wallpapers 1280×720 (JPEG, ~100–180 KB cada) e o `config.json` na pasta do tema. O
   script busca os filmes em alta da semana no TMDB, baixa fundo/pôster e usa Chrome/Edge headless
   para montar cada imagem; o launcher só exibe os JPEGs estáticos (sem Internet/WebView).

   ```powershell
   $env:TMDB_API_KEY = '<chave>'
   powershell -NoProfile -ExecutionPolicy Bypass -File ai-pont-br\gerar-wallpapers-filmes.ps1
   # ou: ... -PhpSource <arquivo-local-com-api_key> -Count 10
   ```

   Saída: `ai-pont-br/tema-filmes/wallpapers/filme-01.jpg` a `filme-10.jpg` e `config.json`.
   (O script, o `config.json` e a pasta de wallpapers são locais; não faça commit dos JPEGs nem da
   chave. O `config.json` modelo já está em `ai-pont-br/tema-filmes/config.json`.)

2. O `config.json` do tema deve ficar exatamente com estas chaves (o gerador já grava assim):

   ```json
   {
       "dock_apps": [
           "br.com.saimo.tv",
           "com.integration.unitvsiptv",
           "io.gh.reisxd.tizentube.fortaleza",
           "com.android.vending",
           "com.esaba.downloader",
           "com.alphainventor.filemanager"
       ],
       "fill_dock": true,
       "hidden_apps": [
           "com.mediatek.wwtv.tvcenter",
           "com.android.tv.settings",
           "com.cltv.fast",
           "com.mitv.gallery"
       ],
       "live_tv_package": "com.mediatek.wwtv.tvcenter",
       "columns": 6,
       "rows_below_dock": 0,
       "dock_title": false,
       "dock_band": false,
       "ambient_glow": false,
       "app_glow": false,
       "background_color": "#000000",
       "wallpaper": true,
       "wallpaper_rotation_minutes": 1,
       "wallpaper_order": "sequential",
       "wallpaper_dim": 0,
       "wallpaper_captions": false
   }
   ```

   Significado do visual: dock de 6 apps sem faixa/campo atrás (`dock_band: false`), apps soltos,
   sem o nome grande do app focado (`dock_title: false`), filmes no fundo em rotação sequencial de
   1 minuto, sem escurecer (`wallpaper_dim: 0`) e sem legendas. **`ambient_glow: false` e
   `app_glow: false` removem o efeito de cor/brilho que mudava para a cor do app focado ao trocar de
   app**; o realce do foco continua deslizando em branco. `cinematic_home` fica no padrão (`false`).

3. Aplique o tema (o Saimo precisa estar instalado para o 1º tile aparecer; se ainda não instalou,
   aplique depois da Fase 5 e reaplique em seguida):

   ```powershell
   tools\theme.ps1 -TvHost $env:TV_HOST ai-pont-br\tema-filmes
   ```

   Confira o `config.json` remoto em
   `/sdcard/Android/data/com.gathin.tvhome/files/config.json` (md5 igual ao local) e tire capturas
   em minutos diferentes para provar a rotação e a ausência do brilho colorido ao mover o foco entre
   apps. O tema se sobrepõe ao `config.xml` da base; `tools\theme.ps1 -Reset` volta ao preto padrão
   (e religa o `ambient_glow` padrão). Se o proprietário reordenar tiles pelo controle, o
   `order.txt` privado do launcher mantém a ordem enquanto a chave de `dock_apps` não mudar; mudar a
   ordem de `dock_apps` e reaplicar o tema faz o launcher ignorar a ordem antiga.

## Fase 5 — Saimo TV 2.7.56 em 1º lugar na dock

1. Verifique o APK fornecido pelo proprietário antes de instalar:

   ```powershell
   # esperado: versionName=2.7.56, versionCode=20756, assinatura CN=Saimo TV
   aapt2 dump badging <caminho-do-apk-saimo> | Select-String "package:|versionName|versionCode"
   apksigner verify --print-certs <caminho-do-apk-saimo>
   ```

   Impressão digital esperada do certificado:
   `72c5a4aff546924090c4edb2f12e896faf9fae7063280e0ed97fd3c7849a2038` (CN=Saimo TV).
2. No modelo desta configuração, a versão **2.7.57** que existia antes era "com trava": a
   `EscolhaActivity` exigia o pacote `max.launcher.clan` e, sem ele, mostrava Toast `Erro 400`,
   chamava `finishAffinity()` e `System.exit(0)`. O `max.launcher.clan` foi instalado só como teste
   e removido; **não deixe `max.launcher.clan` na TV**. A troca autorizada pelo proprietário foi:

   ```powershell
   # se houver o 2.7.57 ou outra versão antiga do Saimo (o downgrade com -r -d falha):
   adb shell pm uninstall br.com.saimo.tv
   # instala o APK 2.7.56 enviado pelo proprietário:
   adb push <caminho-do-apk-saimo> /data/local/tmp/saimo-2.7.56.apk
   adb shell pm install /data/local/tmp/saimo-2.7.56.apk
   adb shell rm -f /data/local/tmp/saimo-2.7.56.apk
   ```

   Em uma TV sem Saimo, instale direto (`pm install`). Não desinstale nenhum outro pacote.
3. Valide: `dumpsys package br.com.saimo.tv` mostra `versionName=2.7.56`; o ícone/1º tile abre
   `br.com.saimo.tv/.EscolhaActivity` e depois `br.com.saimo.tv/.MainActivity` com o conteúdo do
   proprietário; o Saimo passa a anunciar `Saimo TV - <nome-da-tv>` via SaimoConnect/mDNS na porta
   8999 (normal). **O Home continua sendo `com.gathin.tvhome/.MainActivity`** — o Saimo não é o Home
   padrão. Abra pelo controle (1º tile + OK) e depois de um reboot; o tema da Fase 4 deve ser
   aplicado/reaplicado depois que o Saimo existir para ele entrar na 1ª vaga.

## Fase 6 — AnyDesk 6.4.0 e o atalho `2305`

1. Verifique o APK modificado fornecido pelo proprietário:

   ```powershell
   # esperado: versionName=6.4.0, versionCode=60400, CN=AnyDesk Limpo
   aapt2 dump badging <caminho-do-apk-anydesk> | Select-String "package:|versionName|versionCode"
   apksigner verify --print-certs <caminho-do-apk-anydesk>
   ```

   - Assinatura esperada: `CN=AnyDesk Limpo, OU=Cliente, O=AnyDesk Limpo, L=BR, ST=BR, C=BR`
     (SHA-256 do certificado
     `e6dc97eb427104a17009afcd5a27580900455cd0cb8cfa90c348401f61c78b39`).
   - O APK `AnyDesk 6.4.0 v32.apk` tem SHA-256
     `8E37F519322414C614D344D4CFDC9142A7259EE253660C52B29AA430F9F1C715` (16.895.102 bytes).
   - Se já houver o AnyDesk modificado instalado com a mesma assinatura, atualize preservando dados com
     `pm install -r`; se o certificado for diferente, pare e fale com o proprietário (não desinstale
     para "forçar" a atualização).

   ```powershell
   adb push <caminho-do-apk-anydesk> /data/local/tmp/anydesk-6.4.0-v32.apk
   adb shell pm install -r /data/local/tmp/anydesk-6.4.0-v32.apk
   adb shell rm -f /data/local/tmp/anydesk-6.4.0-v32.apk
   ```

2. Permissões necessárias para o AnyDesk funcionar em segundo plano e abrir pelo código:
   `RECORD_AUDIO` (concedida), `SYSTEM_ALERT_WINDOW` (allow — necessária para iniciar a Activity a
   partir do fundo) e `MANAGE_EXTERNAL_STORAGE` (allow). Confira com
   `adb shell appops get com.anydesk.anydeskandroid | Select-String "SYSTEM_ALERT_WINDOW|MANAGE_EXTERNAL_STORAGE|RECORD_AUDIO"`
   e, se a instalação nova ainda não tiver, abra o AnyDesk uma vez e/ou libere nas configurações do
   app (ou `adb shell appops set com.anydesk.anydeskandroid SYSTEM_ALERT_WINDOW allow`,
   `adb shell appops set com.anydesk.anydeskandroid MANAGE_EXTERNAL_STORAGE allow`,
   `adb shell pm grant com.anydesk.anydeskandroid android.permission.RECORD_AUDIO`).

3. Ative o serviço de acessibilidade do código (**preserve o `HomeKeyService` do launcher**; se já
   houver outros serviços, acrescente os dois sem apagar os existentes):

   ```powershell
   # Android 14 bloqueia acessibilidade de app instalado por fora da loja até liberar isto:
   adb shell appops set com.anydesk.anydeskandroid ACCESS_RESTRICTED_SETTINGS allow
   adb shell settings put secure enabled_accessibility_services "com.gathin.tvhome/.HomeKeyService:com.anydesk.anydeskandroid/com.anydesk.anydeskandroid.BoxKeyService"
   adb shell settings put secure accessibility_enabled 1
   ```

   Se preferir preservar uma lista existente, acrescente
   `com.anydesk.anydeskandroid/com.anydesk.anydeskandroid.BoxKeyService` separado por `:`.
   Confira em `adb shell dumpsys accessibility` que os dois serviços aparecem em **Enabled services**
   e **Bound services** (`Botão Home`/Gathin e `AnyDesk`/BoxKeyService). Se aparecer no logcat
   `Skipping enabling service disallowed by device admin policy`, o `ACCESS_RESTRICTED_SETTINGS` não
   está `allow`; corrija e reaplique.

4. Como o atalho funciona: o `BoxKeyService` pede filtro de teclas (`accessibilityFlags=0x20`,
   `canRequestFilterKeyEvents=true`) e escuta `TYPE_VIEW_TEXT_CHANGED`. Digitar **2305** no controle
   físico (sequência `2`→`3`→`0`→`5`, com até 6 s entre dígitos) em qualquer tela, ou digitar `2305`
   em qualquer campo de texto, faz o serviço gravar o marcador `.unhidden`, reativar o alias
   `.Launcher` e abrir `com.anydesk.anydeskandroid/.gui.activity.MainActivity`. Esperado no logcat:
   `code accepted: app visible until next connection`. Os dígitos não são consumidos (o serviço
   retorna `false`), então também aparecem no app/campo em foco. Depois da próxima conexão remota o
   AnyDesk se esconde de novo por projeto; o código revela outra vez.

   **Teste com o controle remoto físico (ou com o próprio controle do AnyDesk), não com
   `adb shell input keyevent`**: eventos injetados por ADB passam por fora do filtro de
   acessibilidade e não provam que o atalho funciona.

5. **Remova a janela/indicador de privacidade do AnyDesk.** Ao abrir uma sessão remota o AnyDesk usa
   captura de tela (`MediaProjection`) e microfone, e o SystemUI da TV
   (`TvPrivacyChipsController`) mostra no canto superior direito a janela
   `MicrophoneCaptureIndicator`: um selo de captura de tela + um ponto verde de câmera/microfone. Ela
   não é uma janela do AnyDesk. Desligue os dois chips pelas chaves do `DeviceConfig` (valem na hora,
   persistem no boot, não reiniciam o SystemUI e não param a captura nem o áudio):

   ```powershell
   adb shell device_config put privacy camera_mic_icons_enabled false
   adb shell device_config put privacy media_projection_indicators_enabled false
   adb shell device_config get privacy camera_mic_icons_enabled
   adb shell device_config get privacy media_projection_indicators_enabled
   ```

   Valide com uma sessão remota ativa: `adb shell dumpsys media_projection` deve continuar mostrando
   `(com.anydesk.anydeskandroid, uid=...): TYPE_SCREEN_CAPTURE` e
   `adb shell dumpsys window windows | Select-String "MicrophoneCaptureIndicator"` não deve retornar
   nada. Ajuste: isso vale para **todos** os apps (esconde qualquer indicador de câmera, microfone ou
   captura de tela). Para reativar: troque `false` por `true` ou apague com
   `device_config delete privacy <chave>`.

## Fase 7 — DNS Privado (AdGuard)

```powershell
tools\venv\Scripts\python.exe tools\tv.py "settings put global private_dns_specifier dns.adguard-dns.com"
tools\venv\Scripts\python.exe tools\tv.py "settings put global private_dns_mode hostname"
```

Confira que a TV validou o servidor (`UsePrivateDns: true`, `PrivateDnsServerName:
dns.adguard-dns.com`). Isso bloqueia anúncios em geral, mas **não** os anúncios do YouTube. Para
desfazer: `private_dns_mode opportunistic` e `settings delete global private_dns_specifier`.

## Fase 8 — Verificação final e entrega

Reinicie a TV e confira tudo (anote os resultados no resumo entregue ao proprietário):

- `sys.boot_completed=1`; Home `com.gathin.tvhome/.MainActivity` em foco; papel HOME e
  `resolve-activity` HOME = `com.gathin.tvhome/.MainActivity` (`isDefault=true`); `HomeKeyService`
  presente.
- Pacotes: os 21 pacotes do plano continuam desativados após o boot; `com.cltv.fast` voltou ativo
  sozinho (esperado) e está oculto; YouTube original desativado; Spotify e `max.launcher.clan`
  ausentes; nenhuma desinstalação fora da troca do Saimo.
- Saimo TV `2.7.56`, abrindo pelo 1º tile (EscolhaActivity → MainActivity), sem assumir o papel HOME.
- Dock ativa de 6 vagas na ordem Saimo → UniTV → TizenTube → Play Store → Downloader → Gerenciador
  de arquivos+; tema `config.json` local = remoto; filmes trocando a cada minuto; sem faixa atrás da
  dock; sem nome grande do app; sem brilho colorido ao mover o foco; TV ao vivo acessível em Entradas.
- AnyDesk `6.4.0` (versionCode 60400); `enabled_accessibility_services` com `HomeKeyService` +
  `BoxKeyService`; `ACCESS_RESTRICTED_SETTINGS`, `SYSTEM_ALERT_WINDOW` e `MANAGE_EXTERNAL_STORAGE`
  allow; `camera_mic_icons_enabled=false` e `media_projection_indicators_enabled=false`; atalho `2305`
  testado com o controle real (ou pendente de teste do proprietário, se ele não puder testar na
  hora).
- DNS AdGuard ativo e validado; espaço livre em `/data` (~1 GB ou mais após a limpeza do TTS).
- **ADB continua aberto** até o proprietário autorizar. Só então feche a depuração seguindo
  `PROMPT.md` (Wireless debugging, Network/ADB debugging e USB debugging desligados, autorizações
  revogadas) e valide com `tools\adb-closed.py <ip-da-tv> <porta-sem-fio>` antes do reboot e
  `tools\adb-closed.py <ip-da-tv>` depois do reboot.

## Cuidados com o repositório público

- Não faça commit de `work/`, `backup/`, `shots/`, `tools/adbkey/`, APKs, keystores, chave do TMDB,
  tokens, IPs, nome de Wi-Fi, e-mails, número/ID do AnyDesk nem capturas da TV. As capturas desta
  configuração mostram a rede Wi-Fi e possivelmente conta Google; ficam só na pasta local `shots/`.
- Os APKs do Saimo e do AnyDesk modificado são fornecidos pelo proprietário fora do repositório;
  não os coloque no Git. O repositório só contém textos, listas de pacotes, `config.json`, o script
  gerador de wallpapers e este prompt.
- Se algo não corresponder ao esperado (modelo diferente, pacote essencial na lista, assinatura
  diferente, instalação recusada), **pare e avise o proprietário** em vez de contornar.
