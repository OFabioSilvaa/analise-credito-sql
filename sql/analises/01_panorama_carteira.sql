-- =====================================================================
-- 01 | Panorama da carteira
-- Pergunta: quantos empréstimos, quanto dinheiro e quanto está inadimplente?
--
-- Por que assim: agrupo pelo status e calculo a participação com uma
-- função de janela (SUM(...) OVER ()), que soma o total sem precisar de
-- uma segunda consulta ou de um JOIN com a tabela agregada.
-- Alternativa descartada: calcular o total numa subconsulta no SELECT;
-- funciona, mas o banco recalcula a subconsulta e a leitura fica pior.
-- =====================================================================
SELECT
    status,
    inadimplente,
    COUNT(*)                                                    AS emprestimos,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)          AS pct_emprestimos,
    ROUND(SUM(valor))                                           AS valor_total,
    ROUND(100.0 * SUM(valor) / SUM(SUM(valor)) OVER (), 1)      AS pct_valor,
    ROUND(AVG(valor))                                           AS ticket_medio
FROM credito.emprestimo
GROUP BY status, inadimplente
ORDER BY inadimplente, emprestimos DESC;
