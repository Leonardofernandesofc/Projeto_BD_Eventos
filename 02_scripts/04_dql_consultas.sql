SET NAMES utf8mb4;
USE bd_eventos;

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

SELECT pa.id_participante,
       pa.nome,
       pa.email,
       pa.data_cadastro
  FROM participante pa
  LEFT JOIN pedido p ON p.id_participante = pa.id_participante
 WHERE p.id_pedido IS NULL
 ORDER BY pa.data_cadastro;

SELECT * FROM vw_resumo_financeiro_eventos ORDER BY receita_bruta DESC;
SELECT * FROM vw_detalhe_ingressos_participante WHERE id_participante = 1;
