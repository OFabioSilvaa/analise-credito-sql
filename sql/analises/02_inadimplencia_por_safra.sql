-- =====================================================================
-- 02 | Inadimplência por safra (ano de concessão)
-- Pergunta: as safras mais novas são realmente melhores?
--
-- Por que assim: a inadimplência é uma taxa (inadimplentes ÷ concedidos),
-- calculada com AVG sobre o booleano convertido em 0/1. Comparar
-- quantidade de inadimplentes entre anos com volumes diferentes engana.
-- Mostro também quanto tempo cada safra teve para "maturar" até o fim da
-- base (dez/1998): safra jovem ainda não teve tempo de atrasar.
-- =====================================================================
SELECT
    EXTRACT(YEAR FROM data_concessao)::INT                       AS safra,
    COUNT(*)                                                      AS concedidos,
    SUM(inadimplente::INT)                                        AS inadimplentes,
    ROUND(100.0 * AVG(inadimplente::INT), 1)                      AS taxa_inadimplencia,
    ROUND(AVG(DATE '1998-12-31' - data_concessao) / 30.0)::INT    AS meses_de_maturacao_medio
FROM credito.emprestimo
GROUP BY 1
ORDER BY 1;
