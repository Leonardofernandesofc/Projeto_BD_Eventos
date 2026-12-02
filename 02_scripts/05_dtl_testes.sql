-- =====================================================================
-- 05_dtl_testes.sql
-- Controle de transações (DTL) e testes de procedures/triggers.
-- Executar após 01, 02 e 03. ATENÇÃO: altera dados (cria um pedido de teste).
-- =====================================================================
SET NAMES utf8mb4;
USE bd_eventos;

-- ---------------------------------------------------------------------
-- TESTE 1 - ROLLBACK: alteração de preço desfeita
-- O UPDATE e o registro de auditoria devem ser desfeitos.
-- ---------------------------------------------------------------------

-- Verifica o preço e a quantidade de registros no log antes do teste
SELECT id_lote, preco_unitario
FROM lote
WHERE id_lote = 1;

SELECT COUNT(*) AS log_antes
FROM log_alteracao_preco
WHERE id_lote = 1;

START TRANSACTION;

UPDATE lote
SET preco_unitario = 999.00
WHERE id_lote = 1;

-- Verifica a alteração dentro da transação
SELECT 'Dentro da transação' AS momento,
       id_lote,
       preco_unitario
FROM lote
WHERE id_lote = 1;

SELECT COUNT(*) AS log_dentro_transacao
FROM log_alteracao_preco
WHERE id_lote = 1;

ROLLBACK;

-- Verifica se o preço e o log foram restaurados
SELECT 'Após ROLLBACK' AS momento,
       id_lote,
       preco_unitario
FROM lote
WHERE id_lote = 1;

SELECT COUNT(*) AS log_apos_rollback
FROM log_alteracao_preco
WHERE id_lote = 1;

-- ---------------------------------------------------------------------
-- TESTE 2 - COMMIT + SAVEPOINT: trigger de auditoria de preço
-- ---------------------------------------------------------------------
START TRANSACTION;
UPDATE lote SET preco_unitario = 130.00 WHERE id_lote = 1;          -- vai ao log
SAVEPOINT apos_lote1;
UPDATE lote SET preco_unitario = 160.00 WHERE id_lote = 2;          -- será desfeito
ROLLBACK TO SAVEPOINT apos_lote1;
COMMIT;
SELECT * FROM log_alteracao_preco;                                  -- apenas o lote 1
-- Restaura o preço original (gera novo registro de auditoria)
UPDATE lote SET preco_unitario = 120.00 WHERE id_lote = 1;
SELECT * FROM log_alteracao_preco;

-- ---------------------------------------------------------------------
-- TESTE 3 - Procedure sp_registrar_item_pedido + trigger de estoque
-- ---------------------------------------------------------------------
INSERT INTO pedido (id_participante, status) VALUES (12, 'Pendente');
SET @pedido_teste = LAST_INSERT_ID();

SELECT id_lote, qtd_total, qtd_disponivel FROM lote WHERE id_lote IN (1,3);   -- ANTES
CALL sp_registrar_item_pedido(@pedido_teste, 1, 3);   -- 3 ingressos Pista
CALL sp_registrar_item_pedido(@pedido_teste, 3, 1);   -- 1 ingresso VIP
SELECT id_lote, qtd_total, qtd_disponivel FROM lote WHERE id_lote IN (1,3);   -- DEPOIS (baixou 3 e 1)
SELECT id_pedido, status, valor_total, taxa_servico FROM pedido WHERE id_pedido = @pedido_teste;
SELECT id_item, id_lote, quantidade, preco_unitario FROM item_pedido WHERE id_pedido = @pedido_teste;

-- ---------------------------------------------------------------------
-- TESTE 4 - Procedure sp_cancelar_pedido devolve o estoque
-- ---------------------------------------------------------------------
CALL sp_cancelar_pedido(@pedido_teste);
SELECT id_lote, qtd_total, qtd_disponivel FROM lote WHERE id_lote IN (1,3);   -- estoque restaurado
SELECT id_pedido, status FROM pedido WHERE id_pedido = @pedido_teste;

-- ---------------------------------------------------------------------
-- TESTE 5 - Percentual de lotação e taxa de serviço (functions)
-- ---------------------------------------------------------------------
SELECT fn_calcular_taxa_servico(150.00) AS taxa_150,   -- 10%  -> 15.00
       fn_calcular_taxa_servico(200.00) AS taxa_200,   -- 10%  -> 20.00
       fn_calcular_taxa_servico(500.00) AS taxa_500,   --  8%  -> 40.00
       fn_lotacao_percentual_evento(1)  AS lotacao_evento_1;

-- ---------------------------------------------------------------------
-- TESTES DE ERRO (descomente UM por vez; cada CALL/INSERT deve falhar)
-- ---------------------------------------------------------------------
-- Estoque insuficiente (lote 15 tem 40 ingressos):
--   INSERT INTO pedido (id_participante, status) VALUES (12,'Pendente');
--   CALL sp_registrar_item_pedido(LAST_INSERT_ID(), 15, 500);
--   -> ERROR 1644 (45000): Quantidade indisponível: estoque insuficiente no lote.
-- Lote fora do período de venda (lote 18 só abre daqui a 10 dias):
--   CALL sp_registrar_item_pedido(@pedido_teste, 18, 1);   -- pedido já cancelado; use um pedido Pendente
--   -> ERROR 1644 (45000): Lote fora do período de venda.
-- Cancelar pedido já cancelado:
--   CALL sp_cancelar_pedido(@pedido_teste);
--   -> ERROR 1644 (45000): Pedido já está cancelado/estornado.
-- Soma dos lotes acima da capacidade (evento 2, capacidade 1200, já tem 1100):
--   INSERT INTO lote (id_evento,nome,preco_unitario,qtd_total,qtd_disponivel,venda_inicio,venda_fim)
--   VALUES (2,'Lote Extra',50,500,500,NOW(),NOW() + INTERVAL 5 DAY);
--   -> ERROR 1644 (45000): Soma dos lotes excede a capacidade máxima do local.
-- Preço negativo (CHECK):
--   UPDATE lote SET preco_unitario = -10 WHERE id_lote = 1;   -> violação de ck_lote_preco
-- Data fim anterior ao início (CHECK):
--   UPDATE evento SET data_fim = data_inicio - INTERVAL 1 HOUR WHERE id_evento = 1;  -> ck_evento_datas

