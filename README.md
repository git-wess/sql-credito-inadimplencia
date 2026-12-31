# SQL — Crédito e inadimplência (safra, roll rate e aging)

Carteira de crédito tem três perguntas que voltam todo mês: quanto
está vencido hoje, a safra nova está pior que a antiga e quem está
atrasando vai curar ou afundar?

Este projeto responde as três em SQL puro, a partir de uma tabela que
muita gente subestima: a **foto mensal da carteira** (uma linha por
contrato por mês). É ela que permite olhar a carteira andando no
tempo, em vez de só tirar retrato do dia.

## As consultas

[`credito-inadimplencia.sql`](credito-inadimplencia.sql) traz 4 consultas:

1. **Aging** — saldo por faixa de atraso na foto mais recente, com %
   do saldo e acumulado. Na carteira fictícia de dez/2026, **8,1% do
   saldo está em 90+** e 76,7% está em dia.
2. **Safra (vintage)** — % de contratos em 90+ por MOB (meses desde a
   concessão), comparando cada safra no mesmo ponto da vida. É o que
   separa "safra ruim" de "carteira envelhecendo": a safra de
   mai/2026 já tinha 5,0% em 90+ no MOB 3, enquanto a de jun/2026
   tinha 0,0%. Safra que ainda não chegou naquele MOB volta `NULL`,
   não 0% — 0% ali seria mentira.
3. **Roll rate** — matriz de transição entre faixas de um mês para o
   outro, com `LAG()` pegando a faixa anterior de cada contrato. O
   número que importa: de quem cai em 1 a 30 dias, **59,6% cura** no
   mês seguinte; de quem chega em 61 a 90, **31,4% rola para 90+**.
   É aí que a cobrança ganha ou perde o jogo.
4. **Inadimplência por canal** — o canal Digital origina pior:
   11,6% do saldo em 90+, contra 4,6% da Agência. Canal que origina
   mal aparece aqui antes de virar prejuízo.

Conceitos usados: CTEs, funções de janela (`LAG() OVER PARTITION BY`,
`SUM() OVER` para % do total e acumulado), pivot com `CASE`/`SUM`,
`COUNT DISTINCT` condicional e subconsulta para a foto mais recente.

## Como rodar

Dialeto: **PostgreSQL** (no BigQuery roda com ajustes pequenos).

1. Crie as tabelas com [`dados_exemplo.sql`](dados_exemplo.sql).
2. Carregue os CSVs da pasta `dados/` (o passo a passo com `\copy`
   está comentado no próprio arquivo).
3. Rode as consultas de `credito-inadimplencia.sql`.

## Sobre os dados

100% fictícios — 240 contratos inventados, concedidos entre jan e
jun/2026, com a posição mensal simulada até dez/2026. A estrutura
(contrato + foto mensal, safra, MOB, faixas de atraso) é inspirada no
jeito que carteiras são acompanhadas na prática e nos dados abertos
do Banco Central, mas nenhum número aqui é real.

---

Wesley Sales — Analista de Dados e BI
Portfólio: https://git-wess.github.io/resume/ ·
LinkedIn: https://www.linkedin.com/in/datawes
