-- =====================================================================
-- 09 | Simulação de política de crédito
-- Pergunta: se o banco usasse duas regras simples na aprovação, quantos
-- inadimplentes teria evitado e quantos bons clientes perderia?
--   regra 1: saldo mínimo nos 90 dias antes abaixo de 10 mil
--   regra 2: parcela acima de 20% das entradas mensais
--
-- Por que assim: a decisão de crédito é uma troca entre risco e volume.
-- Mostrar só a inadimplência dos reprovados esconde o custo da regra;
-- por isso a tabela traz aprovados, reprovados e o que cada grupo faria.
-- Os limites (10 mil e 20%) vêm dos quartis das análises 03 e 04.
-- =====================================================================
WITH decisao AS (
    SELECT *,
           CASE
               WHEN saldo_minimo_90d < 10000 OR comprometimento_renda > 0.20 THEN 'reprovaria'
               ELSE 'aprovaria'
           END AS decisao
    FROM analytics.emprestimo_completo
)
SELECT
    decisao,
    COUNT(*)                                          AS emprestimos,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_carteira,
    SUM(inadimplente::INT)                            AS inadimplentes,
    ROUND(100.0 * SUM(inadimplente::INT)
          / SUM(SUM(inadimplente::INT)) OVER (), 1)   AS pct_dos_inadimplentes,
    ROUND(100.0 * AVG(inadimplente::INT), 1)          AS taxa_inadimplencia
FROM decisao
GROUP BY decisao
ORDER BY decisao;
