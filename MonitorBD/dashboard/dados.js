// DADOS DE EXEMPLO — transcritos do e-mail de monitoramento. Serão substituídos ao rodar executar.bat.
window.MONITOR_DADOS = {
  "origem": "exemplo",
  "geradoEm": "2026-12-15 08:00",
  "snapshotAtual": "2026-12-15 06:00",
  "snapshotBase": "2026-12-14 06:00",
  "limites": { "linhas": 500000, "mb": 1024 },
  "servidores": ["dw.prd.sql.hdi.br","hdiwsql19paf","hdiwsql19pas","rosie.sta.prd.sql.hdi.br","rosie01.prd.sql.hdi.br","rosie02.prd.sql.hdi.br","infra.prd.sql.hdi.br","atuarial.prd.sql.hdi.br","resseguro.prd.sql.hdi.br","bi.prd.sql.hdi.br","ssis.prd.sql.hdi.br"],
  "tabelas": [
    {"servidor":"dw.prd.sql.hdi.br","banco":"PortalWeb","schema":"dbo","tabela":"DbFrequenciaDiaSin4","crescLinhas":7906458,"crescMB":1287,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"dw.prd.sql.hdi.br","banco":"PortalWeb","schema":"dbo","tabela":"DbFrequenciaDiaSin7","crescLinhas":7906458,"crescMB":1315,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"dw.prd.sql.hdi.br","banco":"PortalWeb","schema":"dbo","tabela":"DbFrequenciaDiaSin8","crescLinhas":7906458,"crescMB":2207,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"dw.prd.sql.hdi.br","banco":"PortalWeb","schema":"dbo","tabela":"DbSinistrosHistoricoDiario_Stage","crescLinhas":7906458,"crescMB":2574,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"dw.prd.sql.hdi.br","banco":"PortalWeb","schema":"dbo","tabela":"DbFrequenciaDiaSin3","crescLinhas":3823341,"crescMB":159,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"hdiwsql19paf","banco":"DbBasesMercado_Silver","schema":"dbo","tabela":"fato_calculos_silver","crescLinhas":2476986,"crescMB":11359,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"hdiwsql19pas","banco":"hdiDBP","schema":"dbo","tabela":"FilaJMS_Controle_Historico","crescLinhas":2091616,"crescMB":-4076,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"hdiwsql19pas","banco":"hdiDBP","schema":"dbo","tabela":"FilaJMS_Controle_Concluido","crescLinhas":2076255,"crescMB":-5026,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"hdiwsql19pas","banco":"hdiDBP","schema":"dbo","tabela":"FilaJMS_Controle_Payload","crescLinhas":2076254,"crescMB":3723,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"hdiwsql19pas","banco":"hdiDBP","schema":"dbo","tabela":"EmissaoDigital_RelatorioApoioFilaUnica_XML","crescLinhas":1233,"crescMB":2703,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"hdiwsql19pas","banco":"sagDBP","schema":"dbo","tabela":"T_TASK_AUDIT","crescLinhas":521692,"crescMB":6578,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"rosie.sta.prd.sql.hdi.br","banco":"Rosie","schema":"dbo","tabela":"DbExpVarAdcCota","crescLinhas":1701927,"crescMB":206,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"rosie02.prd.sql.hdi.br","banco":"Rosie","schema":"dbo","tabela":"DbExpVarAdcCota","crescLinhas":1644925,"crescMB":134,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"rosie01.prd.sql.hdi.br","banco":"Rosie","schema":"dbo","tabela":"DbExpVarAdcCota","crescLinhas":1250479,"crescMB":102,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"infra.prd.sql.hdi.br","banco":"SolarWindsOrionLog","schema":"dbo","tabela":"OrionLog_LogEntryMessage_214106114","crescLinhas":811999,"crescMB":542,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"atuarial.prd.sql.hdi.br","banco":"PortalWeb","schema":"dbo","tabela":"TmpAvAt_DbEmissao","crescLinhas":798700,"crescMB":1305,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"resseguro.prd.sql.hdi.br","banco":"DBCIRMAHDI","schema":"dbo","tabela":"OCORRENCIA","crescLinhas":791537,"crescMB":214,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"bi.prd.sql.hdi.br","banco":"HDI_DW","schema":"fat","tabela":"CotacaoItemCobAdi","crescLinhas":602619,"crescMB":50,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"ssis.prd.sql.hdi.br","banco":"SSISDB","schema":"internal","tabela":"event_message_context","crescLinhas":596875,"crescMB":-213,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"rosie02.prd.sql.hdi.br","banco":"Rosie","schema":"dbo","tabela":"DbExpScoreCota","crescLinhas":585094,"crescMB":42,"linhas":null,"reservadoMB":null,"nova":false},
    {"servidor":"rosie01.prd.sql.hdi.br","banco":"Rosie","schema":"dbo","tabela":"DbExpScoreCota","crescLinhas":507036,"crescMB":37,"linhas":null,"reservadoMB":null,"nova":false}
  ],
  "historico": [],
  "erros": []
};
