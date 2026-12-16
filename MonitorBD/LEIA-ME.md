# MonitorBD — Painel de alertas SQL Server

Abra **painel.html** no navegador. Nada a instalar; os dados ficam no próprio navegador (use "Salvar backup").

## Como alimentar
**Pela pasta (recomendado):** clique em **⟳ Atualizar da pasta** e escolha a pasta principal onde o script salva os **.msg**.
As subpastas também são lidas. O painel lembra a pasta: nos próximos dias, basta clicar no botão e permitir o acesso.
Só os arquivos novos são importados. A data de cada e-mail vem do próprio .msg.

Também dá para arrastar arquivos ou pastas (**.msg**, **.eml** ou **.txt**) na área "Importar e-mails", ou colar o texto.
- O **assunto** define empresa e ambiente: `[hdi]-[sql]-[psh]-[p]-...` → empresa `hdi`, ambiente `p` (d = DEV, h = HML, p = PRD).
  Num .txt sem cabeçalho, o assunto vem da 1ª linha `[...]` ou do nome do arquivo.
- A **data** vem do e-mail (.eml / Outlook "Salvar Como"); quando o arquivo não tem data, usa a data escolhida na tela.
- Cada assunto guarda só a versão mais recente (ocupação, volume, log…); os de crescimento acumulam por dia.

## Formatos reconhecidos (pelas colunas)
| E-mail | Colunas | Uso |
|---|---|---|
| `[space.db]-[ocup]` | TOTAL(MB) USED(MB) FREE(MB) USED(%) | bancos mais cheios, previsão |
| `[space]-[volume]` | VOLUME TOTAL FREE PCT (GB) | discos mais cheios |
| `[space.lg]` | DBNAME TOTAL USED FREE PCT(%) | log |
| `[space]-[lg]-[threshold]` | DBNAME SIZE(MB) USED(MB) USED(%) | log acima do limite |
| `[space.db]-[growth]` | TOTAL(MB) GROWTH(MB) GROWTH(%) | crescimento de bancos |
| `[space.tb]-[growth]` | TABLE.NAME ROWS(GROWTH) RESERVED(GROWTH.MB) | tabelas que mais cresceram |
| `[space.tb]-[ocup]` | TABLE.NAME ROWS RESERVED(MB) | maiores tabelas |
| `[database]-[autogrowth]` | LOGICAL.NAME SEGMENT.NAME / AUTOGROWTH(%) | autogrowth |
Outros formatos ficam guardados em "Formatos ainda sem regra".

## Consultas por servidor (somente SELECT)
Clique em qualquer item de um servidor. Aparece uma barra com **📋 Script de autogrowth** e **📋 Script do que falta**.
O painel gera o script já com o nome do servidor. Rode no SSMS (resultado em Grid), use **Copy with Headers** e cole na mesma janela.
- **Autogrowth:** crescimento de cada arquivo (MB, % ou desligado), MAXSIZE e espaço livre no disco.
- **O que falta:** estado do banco, recovery, por que o log não libera espaço, AG e últimos backups (full, diff e log, pelo msdb).
Os scripts só leem views de sistema e `msdb.dbo.backupset`: não criam nem alteram nada.
Precisam da permissão VIEW SERVER STATE e de leitura no msdb.

## Regras dos alertas
Estão no rodapé da seção "Importar e-mails" do painel.

## Arquivos
- `painel.html` — o painel · `exemplo-dados.js` + `exemplos\` — e-mails de exemplo (pode apagar)
- `versoes-anteriores\painel-coleta.html`, `coleta-dba.sql` — versão com coleta via SQL
- `scripts\`, `dashboard\`, `config\`, `executar.bat` — versão automatizada via PowerShell (para o futuro)
