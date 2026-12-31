-- Crédito e inadimplência em SQL puro (PostgreSQL)
-- Três leituras clássicas de carteira:
--   1) Aging: onde o saldo está parado hoje, por faixa de atraso
--   2) Safra (vintage): cada mês de concessão piora em que ritmo?
--   3) Roll rate: quem está numa faixa, para onde vai no mês seguinte?
-- Dados fictícios (ver dados_exemplo.sql). Foto mais recente: dez/2026.

-- ============================================================
-- 1) Aging da carteira na foto mais recente
-- ============================================================
WITH foto_atual AS (
    SELECT *
    FROM posicao_mensal
    WHERE mes_ref = (SELECT MAX(mes_ref) FROM posicao_mensal)
)
SELECT
    faixa_atraso,
    COUNT(*)                                   AS contratos,
    SUM(saldo)                                 AS saldo,
    ROUND(SUM(saldo) * 100.0
          / SUM(SUM(saldo)) OVER (), 1)        AS pct_do_saldo,
    -- acumulado até a faixa: leitura rápida de "quanto está vencido"
    ROUND(SUM(SUM(saldo)) OVER (ORDER BY faixa_ordem) * 100.0
          / SUM(SUM(saldo)) OVER (), 1)        AS pct_acumulado
FROM foto_atual
GROUP BY faixa_atraso, faixa_ordem
ORDER BY faixa_ordem;

-- ============================================================
-- 2) Safra (vintage): % de contratos em 90+ por MOB
--    Comparar safras no MESMO mob separa "safra ruim" de
--    "carteira envelhecendo" — é o erro clássico de leitura.
-- ============================================================
WITH base_safra AS (
    SELECT safra, COUNT(*) AS contratos, SUM(valor_concedido) AS valor_concedido
    FROM contratos
    GROUP BY safra
),
inadimplencia AS (
    SELECT
        c.safra,
        MAX(p.mob) AS mob_maximo,
        COUNT(DISTINCT CASE WHEN p.mob = 3  AND p.faixa_ordem = 4
                            THEN p.id_contrato END) AS qtd_90_mob3,
        COUNT(DISTINCT CASE WHEN p.mob = 6  AND p.faixa_ordem = 4
                            THEN p.id_contrato END) AS qtd_90_mob6,
        COUNT(DISTINCT CASE WHEN p.mob = 9  AND p.faixa_ordem = 4
                            THEN p.id_contrato END) AS qtd_90_mob9,
        COUNT(DISTINCT CASE WHEN p.mob = 11 AND p.faixa_ordem = 4
                            THEN p.id_contrato END) AS qtd_90_mob11
    FROM contratos c
    INNER JOIN posicao_mensal p
            ON p.id_contrato = c.id_contrato
    GROUP BY c.safra
)
SELECT
    b.safra,
    b.contratos,
    b.valor_concedido,
    -- NULL quando a safra ainda não chegou naquele MOB:
    -- 0% ali seria mentira, a safra só não envelheceu ainda.
    CASE WHEN i.mob_maximo >= 3
         THEN ROUND(100.0 * i.qtd_90_mob3  / b.contratos, 1) END AS pct_90mais_mob3,
    CASE WHEN i.mob_maximo >= 6
         THEN ROUND(100.0 * i.qtd_90_mob6  / b.contratos, 1) END AS pct_90mais_mob6,
    CASE WHEN i.mob_maximo >= 9
         THEN ROUND(100.0 * i.qtd_90_mob9  / b.contratos, 1) END AS pct_90mais_mob9,
    CASE WHEN i.mob_maximo >= 11
         THEN ROUND(100.0 * i.qtd_90_mob11 / b.contratos, 1) END AS pct_90mais_mob11
FROM base_safra b
INNER JOIN inadimplencia i
        ON i.safra = b.safra
ORDER BY b.safra;

-- ============================================================
-- 3) Roll rate: matriz de transição entre faixas (mês a mês)
--    LAG() pega a faixa do mês anterior de cada contrato;
--    a % é sobre a linha (de onde saiu), não sobre o total.
-- ============================================================
WITH transicoes AS (
    SELECT
        id_contrato,
        LAG(faixa_atraso) OVER (
            PARTITION BY id_contrato ORDER BY mes_ref
        ) AS faixa_anterior,
        LAG(faixa_ordem) OVER (
            PARTITION BY id_contrato ORDER BY mes_ref
        ) AS ordem_anterior,
        faixa_atraso AS faixa_atual,
        faixa_ordem  AS ordem_atual
    FROM posicao_mensal
)
SELECT
    faixa_anterior,
    faixa_atual,
    COUNT(*)                                   AS contratos,
    ROUND(COUNT(*) * 100.0
          / SUM(COUNT(*)) OVER (PARTITION BY faixa_anterior), 1)
                                               AS pct_da_faixa_anterior,
    CASE
        WHEN ordem_atual > ordem_anterior THEN 'piorou'
        WHEN ordem_atual < ordem_anterior THEN 'melhorou (cura)'
        ELSE 'ficou'
    END                                        AS movimento
FROM transicoes
WHERE faixa_anterior IS NOT NULL
GROUP BY faixa_anterior, ordem_anterior, faixa_atual, ordem_atual
ORDER BY ordem_anterior, ordem_atual;

-- ============================================================
-- 4) Inadimplência 90+ por canal de originação (foto atual)
--    Canal que origina pior aparece aqui antes de virar prejuízo.
-- ============================================================
WITH foto_atual AS (
    SELECT *
    FROM posicao_mensal
    WHERE mes_ref = (SELECT MAX(mes_ref) FROM posicao_mensal)
)
SELECT
    c.canal,
    COUNT(*)                                   AS contratos,
    SUM(f.saldo)                               AS saldo_total,
    SUM(CASE WHEN f.faixa_ordem = 4
             THEN f.saldo ELSE 0 END)          AS saldo_90mais,
    ROUND(100.0 * SUM(CASE WHEN f.faixa_ordem = 4
                           THEN f.saldo ELSE 0 END)
          / NULLIF(SUM(f.saldo), 0), 1)        AS pct_saldo_90mais
FROM foto_atual f
INNER JOIN contratos c
        ON c.id_contrato = f.id_contrato
GROUP BY c.canal
ORDER BY pct_saldo_90mais DESC;
