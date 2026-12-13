-- =====================================================================
-- 06 | Perfil do titular: idade e sexo
-- Pergunta: o perfil demográfico separa bons e maus pagadores?
--
-- Por que assim: a idade é calculada NA DATA DO EMPRÉSTIMO com AGE(), não
-- hoje. Faixas de 10 anos com WIDTH_BUCKET deixam grupos comparáveis.
-- GROUPING SETS faz os dois cortes (idade e sexo) numa consulta só.
-- =====================================================================
SELECT
    CASE WHEN GROUPING(faixa_idade) = 0 THEN 'idade' ELSE 'sexo' END   AS corte,
    COALESCE(faixa_idade, sexo)                                         AS grupo,
    COUNT(*)                                                            AS emprestimos,
    ROUND(100.0 * AVG(inadimplente::INT), 1)                            AS taxa_inadimplencia
FROM (
    SELECT *,
           CASE
               WHEN idade_na_concessao < 25 THEN '1. até 24'
               WHEN idade_na_concessao < 35 THEN '2. 25 a 34'
               WHEN idade_na_concessao < 45 THEN '3. 35 a 44'
               WHEN idade_na_concessao < 55 THEN '4. 45 a 54'
               ELSE                              '5. 55 ou mais'
           END AS faixa_idade
    FROM analytics.emprestimo_completo
) base
GROUP BY GROUPING SETS ((faixa_idade), (sexo))
ORDER BY corte, grupo;
