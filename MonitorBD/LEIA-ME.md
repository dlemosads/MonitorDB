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

## Abas e dias
A tela é dividida em abas: **Resumo** (o que precisa de ação), **Discos e bancos** (com "O que mais mudou" entre os dias),
**Crescimento**, **Log, autogrowth e backup** e **Importar**.
No Resumo, cada linha mostra: barra de ocupação do **banco**, **autogrowth** (verde = sim; verde "parcial" = há arquivos desligados, mas todo filegroup tem um que cresce; vermelho = algum filegroup ou o log não tem nenhum arquivo que cresça; laranja = falta informação),
barra do **disco**, o botão **fonte** (de quais e-mails ou consultas vieram os números) e o botão **detalhe** (problemas e o que fazer).
Os e-mails não dizem em qual disco cada banco está: até rodar o Script de autogrowth do servidor, a barra mostra o disco mais cheio dele.
Ao clicar num servidor, aparecem os **gráficos de evolução** dele (bancos e discos) logo abaixo da barra do servidor.
Se o dia anterior tiver menos e-mails importados, a comparação é parcial: só é marcado NOVO o que veio de um relatório que existia nos dois dias.

Importe os e-mails de vários dias: cada dia fica guardado (15 dias para a tela, 90 dias para os gráficos).
- O seletor **Dia** mostra o painel como estava naquele dia e compara com o dia anterior que tem dados.
- No Resumo: **NOVO** e **PIOROU** marcam o que mudou; "resolvidos" lista o que saiu da lista de ação.
- As listas de discos e bancos mostram a variação em pontos percentuais (▲ +4,9 pp desde 16/12).
- **Gráficos** (ao clicar num servidor): um para bancos e outro para discos, com os 5 que mais subiram ou os 5 mais cheios daquele servidor.
- Arquivos .msg e .eml trazem a própria data. Para .txt, escolha a data na aba Importar antes de importar.

## Consultas por servidor (somente SELECT)
Clique em qualquer item de um servidor. Aparece uma barra com **📋 Script de autogrowth** e **📋 Script do que falta**.
O painel gera o script já com o nome do servidor. Rode no SSMS (resultado em Grid), use **Copy with Headers** e cole na mesma janela.
- **Autogrowth:** crescimento de cada arquivo (MB, % ou desligado), MAXSIZE e espaço livre no disco.
- **O que falta:** estado do banco, recovery, por que o log não libera espaço, AG e últimos backups (full, diff e log, pelo msdb), **mais o autogrowth**.
  O resultado vem em 2 grades: copie as duas com "Copy with Headers" e cole uma embaixo da outra no mesmo campo.
- **Tema:** no canto superior direito, escolha Automático (segue o Windows), Claro ou Escuro.
Os scripts só leem views de sistema e `msdb.dbo.backupset`: não criam nem alteram nada.
Precisam da permissão VIEW SERVER STATE e de leitura no msdb.

## Falhas de backup (backup.html)
Segunda página (botão **BACKUP** no topo das duas). O botão **↺ Resetar**, nas duas páginas, apaga os dados e lê a pasta de novo. Lê os e-mails do Veeam (`[Failed]`, `[Warning]`, `[Success]`) em .msg, .eml ou .txt.
Pode usar a mesma pasta do painel: cada página importa só o que é dela.
- **Falhas** (Veeam): por servidor, bancos sem backup, último ciclo bom, causa, **fonte** (mensagem original) e **detalhe** (o que fazer, linha do tempo, períodos com falha, bancos).
- **Histórico:** servidor x dia e a lista de e-mails recebidos (90 dias).
- A situação é a do último e-mail: se o Veeam só avisa quando falha, a recuperação não aparece.
- **Backup** (farol, `[farol]-[backup]-[lg]`, `[full]`…): os servidores e bancos com problema (ex.: NOT RUNNING), com a data do último backup. Os bancos em RECOVERY SIMPLE aparecem numa tabela própria. Se o Veeam estiver falhando num servidor que o farol não listou, aparece um aviso.
- Formato testado com e-mail real: backup de log do SQL Server. As regras estão na aba Importar.

## Regras dos alertas
Estão no rodapé da seção "Importar e-mails" do painel.

## Arquivos
- `painel.html` — o painel · `exemplo-dados.js` + `exemplos\` — e-mails de exemplo (pode apagar)
- `backup.html` — falhas de backup · `exemplo-backup.js` — e-mail de exemplo (pode apagar)
- `versoes-anteriores\painel-coleta.html`, `coleta-dba.sql` — versão com coleta via SQL
- `scripts\`, `dashboard\`, `config\`, `executar.bat` — versão automatizada via PowerShell (para o futuro)
