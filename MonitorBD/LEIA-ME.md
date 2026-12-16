# MonitorBD — Painel DBA (espaço e crescimento)

Abra **painel.html** no navegador. Nada a instalar, nada roda no servidor além de consultas SELECT.

## Alimentar o painel
1. **Coleta** — rode `coleta-dba.sql` no SSMS (pode ser num grupo do Registered Servers),
   botão direito no resultado → *Copy with Headers* → cole em "Importar dados → Coleta".
   Uma linha por arquivo: tamanho, uso, autogrowth, MAXSIZE, disco, recovery, log_reuse_wait e últimos backups.
2. **E-mails de crescimento** — carregue/arraste vários **.eml** de uma vez (data e assunto lidos do cabeçalho;
   aceita corpo em texto, HTML com tabela, quoted-printable/base64 e anexos .txt), ou um **.txt** do Outlook
   clássico (*Arquivo → Salvar Como → Somente Texto*), ou cole um e-mail. O filtro "Assunto contém" vale para todos.

### Formatos de e-mail reconhecidos (pelas colunas do cabeçalho)
| Colunas | Uso no painel |
|---|---|
| `SERVERNAME DATABASE.NAME SCHEMA.NAME TABLE.NAME ROWS(GROWTH) RESERVED(GROWTH.MB)` | top tabelas + crescimento mínimo do banco |
| `SERVERNAME DATABASE.NAME TOTAL(MB) GROWTH(MB) GROWTH(%)` | crescimento real do banco/dia + alerta de crescimento ≥ 3x a média |
| qualquer outra tabela com linha de `-----` | guardada em "Outros alertas" (sem regra automática ainda) |

Linhas e cabeçalhos quebrados pelo e-mail são juntados automaticamente.

Repita a coleta de tempos em tempos (ex.: semanal): com 2+ coletas em dias diferentes o painel passa a usar o
**crescimento real** do banco em vez do valor mínimo vindo do e-mail.

## O que a tela mostra
- **Ação necessária** — lista única de alertas, do mais grave para o menos grave, com a ação sugerida.
- **Previsão de lotação** — dias até lotar por banco (clique para ver os arquivos).
- **Discos** — espaço livre por volume.
- **Tabelas que mais cresceram** — do último e-mail.

As regras de cada alerta estão no rodapé da seção "Importar dados".

## Onde ficam os dados
No próprio navegador (localStorage). Use **Salvar backup** para guardar um .json e **Restaurar backup** em outra máquina.

## Arquivos
- `painel.html` — o painel (versão atual)
- `coleta-dba.sql` — coleta somente leitura
- `consulta-capacidade.sql`, `scripts\`, `dashboard\`, `executar.bat`, `config\` — versões anteriores (automação via PowerShell), mantidas para uso futuro
