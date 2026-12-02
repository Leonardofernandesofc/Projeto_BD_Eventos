-- =====================================================================
-- 03_objetos_prog.sql
-- Functions, Views, Stored Procedures e Triggers
-- Executar após 01 e 02. Pode ser reexecutado (DROP IF EXISTS).
-- =====================================================================
SET NAMES utf8mb4;
USE bd_eventos;

DROP TRIGGER   IF EXISTS trg_atualizar_estoque_apos_venda;
DROP TRIGGER   IF EXISTS trg_auditoria_preco_lote;
DROP TRIGGER   IF EXISTS trg_valida_capacidade_lote_bi;
DROP TRIGGER   IF EXISTS trg_valida_capacidade_lote_bu;
DROP TRIGGER   IF EXISTS trg_valida_capacidade_evento_bu;
DROP TRIGGER IF EXISTS trg_validar_estoque_item_bi;
DROP PROCEDURE IF EXISTS sp_registrar_item_pedido;
DROP PROCEDURE IF EXISTS sp_cancelar_pedido;
DROP VIEW      IF EXISTS vw_resumo_financeiro_eventos;
DROP VIEW      IF EXISTS vw_detalhe_ingressos_participante;
DROP FUNCTION  IF EXISTS fn_calcular_taxa_servico;
DROP FUNCTION  IF EXISTS fn_lotacao_percentual_evento;
DROP TRIGGER IF EXISTS trg_validar_estoque_item_bi;
DELIMITER $$

-- =====================================================================
-- FUNCTIONS
-- =====================================================================

-- Taxa da plataforma: 10% para valores até R$ 200,00; 8% acima disso.
CREATE FUNCTION fn_calcular_taxa_servico(valor_base DECIMAL(10,2))
RETURNS DECIMAL(10,2)
DETERMINISTIC
NO SQL
BEGIN
    IF valor_base IS NULL OR valor_base <= 0 THEN
        RETURN 0.00;
    END IF;
    IF valor_base <= 200.00 THEN
        RETURN ROUND(valor_base * 0.10, 2);
    END IF;
    RETURN ROUND(valor_base * 0.08, 2);
END$$

-- Percentual de ocupação: ingressos vendidos (itens de pedidos Pagos)
-- dividido pela capacidade máxima do local do evento.
CREATE FUNCTION fn_lotacao_percentual_evento(p_id_evento INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_capacidade INT;
    DECLARE v_vendidos   INT;

    SELECT lo.capacidade_maxima
      INTO v_capacidade
      FROM evento e
      JOIN local_evento lo ON lo.id_local = e.id_local
     WHERE e.id_evento = p_id_evento;

    IF v_capacidade IS NULL OR v_capacidade = 0 THEN
        RETURN 0.00;
    END IF;

    SELECT COALESCE(SUM(ip.quantidade), 0)
      INTO v_vendidos
      FROM lote l
      JOIN item_pedido ip ON ip.id_lote = l.id_lote
      JOIN pedido p       ON p.id_pedido = ip.id_pedido AND p.status = 'Pago'
     WHERE l.id_evento = p_id_evento;

    RETURN ROUND(v_vendidos * 100.0 / v_capacidade, 2);
END$$

DELIMITER ;

-- =====================================================================
-- VIEWS
-- =====================================================================

-- Receita bruta = soma dos itens de pedidos Pagos.
-- Receita líquida = bruta - taxa de serviço (rateada por item, proporcional
-- ao valor do item dentro do pedido). Eventos sem vendas aparecem com zero.
CREATE VIEW vw_resumo_financeiro_eventos AS
SELECT e.id_evento,
       e.titulo                         AS evento,
       o.nome_razao_social              AS organizador,
       e.status                         AS status_evento,
       COALESCE(v.ingressos_vendidos,0) AS ingressos_vendidos,
       ROUND(COALESCE(v.receita_bruta,0),2)                         AS receita_bruta,
       ROUND(COALESCE(v.receita_bruta,0) - COALESCE(v.taxas,0),2)   AS receita_liquida
  FROM evento e
  JOIN organizador o ON o.id_organizador = e.id_organizador
  LEFT JOIN (
        SELECT l.id_evento,
               SUM(ip.quantidade)                               AS ingressos_vendidos,
               SUM(ip.quantidade * ip.preco_unitario)           AS receita_bruta,
               SUM(ip.quantidade * ip.preco_unitario
                   * p.taxa_servico / NULLIF(p.valor_total,0))  AS taxas
          FROM lote l
          JOIN item_pedido ip ON ip.id_lote = l.id_lote
          JOIN pedido p       ON p.id_pedido = ip.id_pedido
         WHERE p.status = 'Pago'
         GROUP BY l.id_evento
  ) v ON v.id_evento = e.id_evento;

CREATE VIEW vw_detalhe_ingressos_participante AS
SELECT pa.id_participante,
       pa.nome            AS participante,
       pa.cpf,
       pa.email,
       p.id_pedido,
       p.data_pedido,
       p.status           AS status_pedido,
       e.id_evento,
       e.titulo           AS evento,
       e.data_inicio      AS data_evento,
       l.nome             AS lote,
       ip.quantidade,
       ip.preco_unitario,
       ip.quantidade * ip.preco_unitario AS subtotal
  FROM participante pa
  JOIN pedido p       ON p.id_participante = pa.id_participante
  JOIN item_pedido ip ON ip.id_pedido      = p.id_pedido
  JOIN lote l         ON l.id_lote         = ip.id_lote
  JOIN evento e       ON e.id_evento       = l.id_evento;

DELIMITER $$

-- =====================================================================
-- STORED PROCEDURES
-- =====================================================================

-- Registra um item no pedido, validando prazo de venda e estoque.
-- O estoque é baixado pela trigger trg_atualizar_estoque_apos_venda.
CREATE PROCEDURE sp_registrar_item_pedido(
    IN p_id_pedido INT,
    IN p_id_lote INT,
    IN p_quantidade INT)
BEGIN
    DECLARE v_status_pedido VARCHAR(20);
    DECLARE v_status_evento VARCHAR(20);
    DECLARE v_preco DECIMAL(10,2);
    DECLARE v_disponivel INT;
    DECLARE v_venda_inicio DATETIME;
    DECLARE v_venda_fim DATETIME;
    DECLARE v_subtotal DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_quantidade IS NULL OR p_quantidade <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Quantidade deve ser maior que zero.';
    END IF;

    START TRANSACTION;

    -- Verifica se o pedido existe
    IF NOT EXISTS (
        SELECT 1 FROM pedido
        WHERE id_pedido = p_id_pedido
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pedido não encontrado.';
    END IF;

    -- Bloqueia o pedido para evitar alterações concorrentes
    SELECT status
      INTO v_status_pedido
      FROM pedido
     WHERE id_pedido = p_id_pedido
     FOR UPDATE;

    IF v_status_pedido <> 'Pendente' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Só é possível adicionar itens a pedidos Pendentes.';
    END IF;

    -- Verifica se o lote existe
    IF NOT EXISTS (
        SELECT 1 FROM lote
        WHERE id_lote = p_id_lote
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Lote não encontrado.';
    END IF;

    -- Bloqueia o lote e recupera suas informações
    SELECT l.preco_unitario,
           l.qtd_disponivel,
           l.venda_inicio,
           l.venda_fim,
           e.status
      INTO v_preco,
           v_disponivel,
           v_venda_inicio,
           v_venda_fim,
           v_status_evento
      FROM lote l
      JOIN evento e ON e.id_evento = l.id_evento
     WHERE l.id_lote = p_id_lote
     FOR UPDATE;

    IF v_status_evento IN ('Cancelado','Encerrado') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Evento cancelado ou encerrado: venda não permitida.';
    END IF;

    IF NOW() < v_venda_inicio OR NOW() > v_venda_fim THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Lote fora do período de venda.';
    END IF;

    IF v_disponivel < p_quantidade THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Quantidade indisponível: estoque insuficiente no lote.';
    END IF;

    -- Insere o item. A trigger AFTER INSERT desconta o estoque.
    INSERT INTO item_pedido (id_pedido, id_lote, quantidade, preco_unitario)
    VALUES (p_id_pedido, p_id_lote, p_quantidade, v_preco);

    -- Recalcula o total do pedido
    SELECT COALESCE(SUM(quantidade * preco_unitario), 0)
      INTO v_subtotal
      FROM item_pedido
     WHERE id_pedido = p_id_pedido;

    UPDATE pedido
       SET valor_total = v_subtotal,
           taxa_servico = fn_calcular_taxa_servico(v_subtotal)
     WHERE id_pedido = p_id_pedido;

    COMMIT;
END$$

-- Cancela o pedido e devolve os ingressos ao estoque dos lotes.
CREATE PROCEDURE sp_cancelar_pedido(IN p_id_pedido INT)
BEGIN
    DECLARE v_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT status INTO v_status
      FROM pedido WHERE id_pedido = p_id_pedido FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido não encontrado.';
    END IF;
    IF v_status IN ('Cancelado','Estornado') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido já está cancelado/estornado.';
    END IF;
    IF v_status = 'Pago' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido pago não pode ser cancelado: deve ser estornado.';
    END IF;

    -- Devolve ao estoque a soma das quantidades de cada lote do pedido
    UPDATE lote l
       SET l.qtd_disponivel = l.qtd_disponivel + (
             SELECT SUM(ip.quantidade) FROM item_pedido ip
              WHERE ip.id_pedido = p_id_pedido AND ip.id_lote = l.id_lote)
     WHERE l.id_lote IN (SELECT ip2.id_lote FROM item_pedido ip2
                          WHERE ip2.id_pedido = p_id_pedido);

    UPDATE pedido SET status = 'Cancelado' WHERE id_pedido = p_id_pedido;

    COMMIT;
END$$

-- =====================================================================
-- TRIGGERS
-- =====================================================================

-- Valida estoque antes de inserir um item no pedido.
CREATE TRIGGER trg_validar_estoque_item_bi
BEFORE INSERT ON item_pedido
FOR EACH ROW
BEGIN
    DECLARE v_disponivel INT;

    SELECT qtd_disponivel
      INTO v_disponivel
      FROM lote
     WHERE id_lote = NEW.id_lote
     FOR UPDATE;

    IF v_disponivel IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Lote não encontrado.';
    END IF;

    IF NEW.quantidade IS NULL OR NEW.quantidade <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Quantidade deve ser maior que zero.';
    END IF;

    IF v_disponivel < NEW.quantidade THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Estoque insuficiente para inserir o item.';
    END IF;
END$$

-- Baixa automática de estoque após a venda de um item.
CREATE TRIGGER trg_atualizar_estoque_apos_venda
AFTER INSERT ON item_pedido
FOR EACH ROW
BEGIN
    UPDATE lote
       SET qtd_disponivel = qtd_disponivel - NEW.quantidade
     WHERE id_lote = NEW.id_lote;
END$$

-- Auditoria: registra quem/quando e preço antigo/novo ao alterar o preço do lote.
CREATE TRIGGER trg_auditoria_preco_lote
AFTER UPDATE ON lote
FOR EACH ROW
BEGIN
    IF NOT (OLD.preco_unitario <=> NEW.preco_unitario) THEN
        INSERT INTO log_alteracao_preco (id_lote, usuario, data_alteracao, preco_antigo, preco_novo)
        VALUES (OLD.id_lote, LEFT(USER(), 80), NOW(), OLD.preco_unitario, NEW.preco_unitario);
    END IF;
END$$

-- Regra de negócio: soma das qtd_total dos lotes de um evento não pode
-- ultrapassar a capacidade máxima do local (não expressável via CHECK).
CREATE TRIGGER trg_valida_capacidade_lote_bi
BEFORE INSERT ON lote
FOR EACH ROW
BEGIN
    DECLARE v_capacidade INT;
    DECLARE v_soma       INT;
    SELECT lo.capacidade_maxima INTO v_capacidade
      FROM evento e JOIN local_evento lo ON lo.id_local = e.id_local
     WHERE e.id_evento = NEW.id_evento;
    SELECT COALESCE(SUM(qtd_total),0) INTO v_soma FROM lote WHERE id_evento = NEW.id_evento;
    IF v_soma + NEW.qtd_total > v_capacidade THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Soma dos lotes excede a capacidade máxima do local.';
    END IF;
END$$

CREATE TRIGGER trg_valida_capacidade_lote_bu
BEFORE UPDATE ON lote
FOR EACH ROW
BEGIN
    DECLARE v_capacidade INT;
    DECLARE v_soma       INT;
    IF NEW.qtd_total <> OLD.qtd_total OR NEW.id_evento <> OLD.id_evento THEN
        SELECT lo.capacidade_maxima INTO v_capacidade
          FROM evento e JOIN local_evento lo ON lo.id_local = e.id_local
         WHERE e.id_evento = NEW.id_evento;
        SELECT COALESCE(SUM(qtd_total),0) INTO v_soma
          FROM lote WHERE id_evento = NEW.id_evento AND id_lote <> OLD.id_lote;
        IF v_soma + NEW.qtd_total > v_capacidade THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Soma dos lotes excede a capacidade máxima do local.';
        END IF;
    END IF;
END$$

-- Trocar o local de um evento não pode violar a capacidade já distribuída em lotes.
CREATE TRIGGER trg_valida_capacidade_evento_bu
BEFORE UPDATE ON evento
FOR EACH ROW
BEGIN
    DECLARE v_capacidade INT;
    DECLARE v_soma       INT;
    IF NEW.id_local <> OLD.id_local THEN
        SELECT capacidade_maxima INTO v_capacidade FROM local_evento WHERE id_local = NEW.id_local;
        SELECT COALESCE(SUM(qtd_total),0) INTO v_soma FROM lote WHERE id_evento = OLD.id_evento;
        IF v_soma > v_capacidade THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Novo local tem capacidade menor que a soma dos lotes do evento.';
        END IF;
    END IF;
END$$

DELIMITER ;
