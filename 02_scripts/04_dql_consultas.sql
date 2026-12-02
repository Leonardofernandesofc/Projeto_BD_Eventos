-- =====================================================================
-- 04_dql_consultas.sql
-- Consultas analíticas (executar após 01, 02 e 03)
-- =====================================================================
SET NAMES utf8mb4;
USE bd_eventos;

-- ---------------------------------------------------------------------
-- Consulta 1 - INNER JOIN com 5 tabelas
-- Objetivo: listar os ingressos comprados em pedidos pagos, mostrando
-- participante, evento, lote, local e valor de cada item.
-- ---------------------------------------------------------------------
SELECT pa.nome                         AS participante,
       e.titulo                        AS evento,
       lo.nome                         AS local,
       l.nome                          AS lote,
       ip.quantidade,
       ip.preco_unitario,
       ip.quantidade * ip.preco_unitario AS subtotal,
       p.data_pedido
  FROM pedido p
  INNER JOIN participante pa  ON pa.id_participante = p.id_participante
  INNER JOIN item_pedido ip   ON ip.id_pedido       = p.id_pedido
  INNER JOIN lote l           ON l.id_lote          = ip.id_lote
  INNER JOIN evento e         ON e.id_evento        = l.id_evento
  INNER JOIN local_evento lo  ON lo.id_local        = e.id_local
 WHERE p.status = 'Pago'
 ORDER BY p.data_pedido, pa.nome;

-- ---------------------------------------------------------------------
-- Consulta 2 - LEFT JOIN (registros sem correspondência)
-- Objetivo: identificar eventos sem nenhum ingresso vendido (pedidos
-- Pendentes/Pagos), útil para ações de divulgação ou revisão de lotes.
-- ---------------------------------------------------------------------
SELECT e.id_evento,
       e.titulo,
       e.status,
       o.nome_razao_social AS organizador
  FROM evento e
  INNER JOIN organizador o ON o.id_organizador = e.id_organizador
  LEFT JOIN lote l         ON l.id_evento = e.id_evento
  LEFT JOIN item_pedido ip ON ip.id_lote  = l.id_lote
  LEFT JOIN pedido p       ON p.id_pedido = ip.id_pedido
                          AND p.status IN ('Pendente','Pago')
 GROUP BY e.id_evento, e.titulo, e.status, o.nome_razao_social
HAVING COUNT(p.id_pedido) = 0;

-- ---------------------------------------------------------------------
-- Consulta 3 - Agregações (COUNT, SUM, AVG) com GROUP BY
-- Objetivo: desempenho por categoria de evento - quantidade de pedidos,
-- ingressos vendidos, receita bruta e ticket médio por ingresso
-- (apenas pedidos pagos).
-- ---------------------------------------------------------------------
SELECT e.categoria,
       COUNT(DISTINCT p.id_pedido) AS qtd_pedidos,
       SUM(ip.quantidade) AS ingressos_vendidos,
       SUM(ip.quantidade * ip.preco_unitario) AS receita_bruta,
       ROUND(
           SUM(ip.quantidade * ip.preco_unitario) / SUM(ip.quantidade),
           2
       ) AS preco_medio_ingresso
  FROM evento e
  INNER JOIN lote l         ON l.id_evento = e.id_evento
  INNER JOIN item_pedido ip ON ip.id_lote = l.id_lote
  INNER JOIN pedido p       ON p.id_pedido = ip.id_pedido
 WHERE p.status = 'Pago'
 GROUP BY e.categoria
 ORDER BY receita_bruta DESC;

-- ---------------------------------------------------------------------
-- Consulta 4 - ORDER BY + filtro de data + Function
-- Objetivo: eventos agendados nos próximos 90 dias, ordenados pela maior
-- lotação percentual (fn_lotacao_percentual_evento) e, em empate, pela
-- data de início; mostra também a taxa de serviço de um ingresso do
-- lote mais caro (fn_calcular_taxa_servico).
-- ---------------------------------------------------------------------
SELECT e.titulo,
       e.data_inicio,
       lo.capacidade_maxima,
       fn_lotacao_percentual_evento(e.id_evento)                 AS lotacao_percentual,
       MAX(l.preco_unitario)                                     AS maior_preco_lote,
       fn_calcular_taxa_servico(MAX(l.preco_unitario))           AS taxa_sobre_maior_preco
  FROM evento e
  INNER JOIN local_evento lo ON lo.id_local = e.id_local
  LEFT JOIN lote l           ON l.id_evento = e.id_evento
 WHERE e.status = 'Agendado'
   AND e.data_inicio BETWEEN NOW() AND NOW() + INTERVAL 90 DAY
 GROUP BY e.id_evento, e.titulo, e.data_inicio, lo.capacidade_maxima
 ORDER BY lotacao_percentual DESC, e.data_inicio ASC;

-- ---------------------------------------------------------------------
-- Consulta 5 - LEFT JOIN: participantes sem pedidos
-- Objetivo: encontrar cadastros que nunca compraram, para campanhas de
-- reativação.
-- ---------------------------------------------------------------------
SELECT pa.id_participante,
       pa.nome,
       pa.email,
       pa.data_cadastro
  FROM participante pa
  LEFT JOIN pedido p ON p.id_participante = pa.id_participante
 WHERE p.id_pedido IS NULL
 ORDER BY pa.data_cadastro;

-- ---------------------------------------------------------------------
-- Extra - uso das Views
-- ---------------------------------------------------------------------
SELECT * FROM vw_resumo_financeiro_eventos ORDER BY receita_bruta DESC;
SELECT * FROM vw_detalhe_ingressos_participante WHERE id_participante = 1;
