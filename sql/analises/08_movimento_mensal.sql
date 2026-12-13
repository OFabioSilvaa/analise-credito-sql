-- =====================================================================
-- 08 | Movimento mensal das contas
-- Pergunta: como evoluíram as entradas e saídas do banco ao longo do tempo?
--
-- Por que assim: DATE_TRUNC agrupa por mês; LAG traz o mês anterior para
-- calcular a variação; AVG com janela de 3 linhas (ROWS BETWEEN 2
-- PRECEDING AND CURRENT ROW) faz a média móvel que suaviza a sazonalidade.
-- O filtro FILTER (WHERE ...) separa entradas e saídas numa passada só,
-- sem precisar de duas consultas com UNION.
-- =====================================================================
WITH mensal AS (
    SELECT
        DATE_TRUNC('month', data)::DATE                         AS mes,
        SUM(valor) FILTER (WHERE sentido = 'entrada')           AS entradas,
        SUM(valor) FILTER (WHERE sentido = 'saída')             AS saidas,
        COUNT(DISTINCT conta_id)                                AS contas_ativas
    FROM credito.transacao
    GROUP BY 1
)
SELECT
    mes,
    ROUND(entradas)                                                                  AS entradas,
    ROUND(saidas)                                                                    AS saidas,
    contas_ativas,
    ROUND(100.0 * (entradas / LAG(entradas) OVER (ORDER BY mes) - 1), 1)            AS var_entradas_pct,
    ROUND(AVG(entradas) OVER (ORDER BY mes ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)) AS media_movel_3m
FROM mensal
ORDER BY mes;
