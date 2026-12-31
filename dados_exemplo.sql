-- Estrutura das tabelas de exemplo (PostgreSQL).
-- Dados 100% FICTÍCIOS, gerados para este estudo. A estrutura
-- (contrato + foto mensal da posição) é inspirada no jeito que
-- carteiras de crédito são acompanhadas na prática e nos dados
-- abertos do Banco Central, mas nenhum número aqui é real.
--
-- Para carregar no PostgreSQL (a partir da raiz do projeto):
--   \copy contratos      FROM 'dados/contratos.csv'      CSV HEADER
--   \copy posicao_mensal FROM 'dados/posicao_mensal.csv' CSV HEADER

CREATE TABLE contratos (
    id_contrato     INTEGER,
    safra           DATE,     -- mês da concessão (primeiro dia)
    valor_concedido NUMERIC,
    canal           TEXT      -- Agência, Digital, Correspondente
);

-- Foto da carteira no fechamento de cada mês: uma linha por
-- contrato por mês. É essa tabela que permite safra e roll rate.
CREATE TABLE posicao_mensal (
    id_contrato  INTEGER,
    mes_ref      DATE,        -- mês da foto (primeiro dia)
    mob          INTEGER,     -- months on book: meses desde a concessão
    faixa_atraso TEXT,        -- Em dia, 1 a 30, 31 a 60, 61 a 90, 90+
    faixa_ordem  INTEGER,     -- 0..4, para ordenar e filtrar 90+
    saldo        NUMERIC
);
