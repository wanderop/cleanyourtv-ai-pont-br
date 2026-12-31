# ai-pont-br — configuração replicável da TV Philco/Changhong AI PONT BR

Esta pasta reúne o necessário para repetir, em outras TVs Android, a configuração aplicada em
31/12/2026 em uma TV **AI PONT BR** (Philco/Changhong `redwood`, `ISDB92PL`, Android 14/API 34).
Ela foi feita para ser lida por um agente de codificação (ou por uma pessoa) dentro deste fork do
`cleanyourtv`.

## Conteúdo

| Arquivo | Para que serve |
|---|---|
| `PROMPT.md` | **Prompt principal**: entregue este arquivo ao agente junto com o repositório. Ele descreve todas as fases, comandos, versões, verificações e cuidados. |
| `debloat/01-telemetria-anuncios.txt` | Lote 1 de pacotes a desativar (nunca desinstalar). |
| `debloat/02-homwee-preloads.txt` | Lote 2 (apps Homwee de loja/portal/ajuda). |
| `debloat/03-nao-selecionados.txt` | Lote 3 (itens não marcados no checklist; TizenTube fica ativo e na dock). |
| `tema-filmes/config.json` | Configuração ativa do tema: dock de 6 apps com Saimo em 1º, 6 colunas, sem faixa, sem título, sem brilho colorido, filmes no fundo. |
| `gerar-wallpapers-filmes.ps1` | Gera os 10 JPEGs 1280×720 no TMDB e regrava o `config.json`. A chave do TMDB não fica no repositório. |

## Como usar em uma TV nova

1. Clone este repositório e entregue `ai-pont-br/PROMPT.md` ao agente (junto com as instruções do
   repositório, `AGENTS.md` e `PROMPT.md` da raiz).
2. Tenha em mãos o `<ip-da-tv>:5555` e os APKs fornecidos pelo proprietário (Saimo TV 2.7.56
   assinado e AnyDesk 6.4.0 v32 modificado). Eles não são distribuídos neste repositório.
3. Para os wallpapers, informe a chave do TMDB por `TMDB_API_KEY`, `-TmdbKey` ou `-PhpSource`.
4. Ao final, confira a lista de verificação da Fase 8 do prompt. O ADB só deve ser fechado quando o
   proprietário autorizar, seguindo o procedimento de `PROMPT.md` da raiz e `tools\adb-closed.py`.

## O que não vai para o Git

Backups (`backup/`), capturas (`shots/`), a pasta de trabalho local (`work/`), chaves ADB, APKs,
keystores, chave do TMDB, IPs, nome da rede Wi-Fi e qualquer captura de tela com dados do
proprietário. O tema inclui apenas o `config.json`; os JPEGs são gerados localmente pelo script.
