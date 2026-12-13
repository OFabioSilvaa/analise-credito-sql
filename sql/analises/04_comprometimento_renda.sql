-- =====================================================================
-- 04 | Comprometimento de renda
-- Pergunta: quanto da entrada mensal a parcela consome, e isso pesa?
--
-- Por que assim: a base não tem renda declarada, então uso como
-- aproximação a média mensal de entradas na conta nos 90 dias antes do
-- empréstimo. Comprometimento = parcela ÷ entradas do mês. É a mesma
-- lógica de margem consignável.
-- Alternativa descartada: usar o salário médio do distrito. Ele é igual
-- para todo mundo da região e não diz nada sobre a pessoa.
-- =====================================================================
WITH quartis AS (
    SELECT *, NTILE(4) OVER (ORDER BY comprometimento_renda) AS quartil
    FROM analytics.emprestimo_completo
    WHERE comprometimento_renda IS NOT NULL
)
SELECT
    quartil,
    ROUND(100 * MIN(comprometimento_renda))      AS comprometimento_de_pct,
    ROUND(100 * MAX(comprometimento_renda))      AS comprometimento_ate_pct,
    COUNT(*)                                     AS emprestimos,
    ROUND(100.0 * AVG(inadimplente::INT), 1)     AS taxa_inadimplencia
FROM quartis
GROUP BY quartil
ORDER BY quartil;
