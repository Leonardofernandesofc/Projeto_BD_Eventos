-- =====================================================================
-- 01_ddl_estrutura.sql
-- Plataforma de Gestão de Eventos e Venda de Ingressos
-- DDL: criação do banco, tabelas, constraints e índices
-- SGBD: MySQL 8.0+ / MariaDB 10.6+
-- =====================================================================
SET NAMES utf8mb4;

DROP DATABASE IF EXISTS bd_eventos;
CREATE DATABASE bd_eventos CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE bd_eventos;

-- ---------------------------------------------------------------------
-- ORGANIZADOR (pessoa física ou jurídica)
-- ---------------------------------------------------------------------
CREATE TABLE organizador (
    id_organizador    INT          NOT NULL AUTO_INCREMENT,
    tipo_pessoa       ENUM('PF','PJ') NOT NULL,
    nome_razao_social VARCHAR(150) NOT NULL,
    cpf_cnpj          VARCHAR(14)  NOT NULL,
    email             VARCHAR(120) NOT NULL,
    telefone          VARCHAR(20)  NULL,
    CONSTRAINT pk_organizador PRIMARY KEY (id_organizador),
    CONSTRAINT uq_organizador_cpf_cnpj UNIQUE (cpf_cnpj),
    CONSTRAINT uq_organizador_email UNIQUE (email)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- LOCAL_EVENTO (endereço completo + capacidade máxima)
-- ---------------------------------------------------------------------
CREATE TABLE local_evento (
    id_local          INT          NOT NULL AUTO_INCREMENT,
    nome              VARCHAR(120) NOT NULL,
    logradouro        VARCHAR(150) NOT NULL,
    numero            VARCHAR(10)  NOT NULL,
    complemento       VARCHAR(60)  NULL,
    bairro            VARCHAR(80)  NOT NULL,
    cidade            VARCHAR(80)  NOT NULL,
    uf                CHAR(2)      NOT NULL,
    cep               CHAR(8)      NOT NULL,
    capacidade_maxima INT          NOT NULL,
    CONSTRAINT pk_local_evento PRIMARY KEY (id_local),
    -- CHECK 1: capacidade deve ser positiva
    CONSTRAINT ck_local_capacidade CHECK (capacidade_maxima > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- EVENTO
-- ---------------------------------------------------------------------
CREATE TABLE evento (
    id_evento      INT          NOT NULL AUTO_INCREMENT,
    id_organizador INT          NOT NULL,
    id_local       INT          NOT NULL,
    titulo         VARCHAR(150) NOT NULL,
    descricao      TEXT         NULL,
    categoria      VARCHAR(40)  NOT NULL,
    data_inicio    DATETIME     NOT NULL,
    data_fim       DATETIME     NOT NULL,
    status         ENUM('Agendado','Em Andamento','Encerrado','Cancelado')
                                NOT NULL DEFAULT 'Agendado',
    CONSTRAINT pk_evento PRIMARY KEY (id_evento),
    -- Índice 1 (justificativa no README): busca de eventos futuros ativos
    INDEX idx_evento_data_status (data_inicio, status),
    CONSTRAINT fk_evento_organizador FOREIGN KEY (id_organizador)
        REFERENCES organizador (id_organizador) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_evento_local FOREIGN KEY (id_local)
        REFERENCES local_evento (id_local) ON UPDATE CASCADE ON DELETE RESTRICT,
    -- CHECK 2: término posterior ao início
    CONSTRAINT ck_evento_datas CHECK (data_fim > data_inicio)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- LOTE (lote/tipo de ingresso de um evento)
-- ---------------------------------------------------------------------
CREATE TABLE lote (
    id_lote        INT           NOT NULL AUTO_INCREMENT,
    id_evento      INT           NOT NULL,
    nome           VARCHAR(80)   NOT NULL,
    preco_unitario DECIMAL(10,2) NOT NULL,
    qtd_total      INT           NOT NULL,
    qtd_disponivel INT           NOT NULL,
    venda_inicio   DATETIME      NOT NULL,
    venda_fim      DATETIME      NOT NULL,
    CONSTRAINT pk_lote PRIMARY KEY (id_lote),
    CONSTRAINT fk_lote_evento FOREIGN KEY (id_evento)
        REFERENCES evento (id_evento) ON UPDATE CASCADE ON DELETE RESTRICT,
    -- CHECK 3: preço nunca negativo
    CONSTRAINT ck_lote_preco CHECK (preco_unitario >= 0),
    -- CHECK 4: estoque coerente (0 <= disponível <= total)
    CONSTRAINT ck_lote_estoque CHECK (qtd_total >= 0 AND qtd_disponivel >= 0
                                      AND qtd_disponivel <= qtd_total),
    -- CHECK 5: período de venda válido
    CONSTRAINT ck_lote_periodo CHECK (venda_fim > venda_inicio)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- PARTICIPANTE (CPF e e-mail únicos)
-- ---------------------------------------------------------------------
CREATE TABLE participante (
    id_participante INT          NOT NULL AUTO_INCREMENT,
    nome            VARCHAR(120) NOT NULL,
    cpf             CHAR(11)     NOT NULL,
    email           VARCHAR(120) NOT NULL,
    telefone        VARCHAR(20)  NULL,
    data_cadastro   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_participante PRIMARY KEY (id_participante),
    CONSTRAINT uq_participante_cpf UNIQUE (cpf),
    CONSTRAINT uq_participante_email UNIQUE (email),
    -- CHECK 6: CPF com exatamente 11 dígitos numéricos
    CONSTRAINT ck_participante_cpf CHECK (cpf REGEXP '^[0-9]{11}$')
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- PEDIDO
-- valor_total = soma dos itens (valor bruto dos ingressos)
-- taxa_servico = taxa da plataforma retida sobre o valor_total
-- ---------------------------------------------------------------------
CREATE TABLE pedido (
    id_pedido       INT           NOT NULL AUTO_INCREMENT,
    id_participante INT           NOT NULL,
    data_pedido     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status          ENUM('Pendente','Pago','Cancelado','Estornado')
                                  NOT NULL DEFAULT 'Pendente',
    valor_total     DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    taxa_servico    DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT pk_pedido PRIMARY KEY (id_pedido),
    -- Índice 2 (justificativa no README): histórico de compras do usuário
    INDEX idx_pedido_participante (id_participante),
    CONSTRAINT fk_pedido_participante FOREIGN KEY (id_participante)
        REFERENCES participante (id_participante) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_pedido_valores CHECK (valor_total >= 0 AND taxa_servico >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- ITEM_PEDIDO (resolve o N:N entre PEDIDO e LOTE)
-- preco_unitario guarda o preço vigente no momento da compra
-- ---------------------------------------------------------------------
CREATE TABLE item_pedido (
    id_item        INT           NOT NULL AUTO_INCREMENT,
    id_pedido      INT           NOT NULL,
    id_lote        INT           NOT NULL,
    quantidade     INT           NOT NULL,
    preco_unitario DECIMAL(10,2) NOT NULL,
    CONSTRAINT pk_item_pedido PRIMARY KEY (id_item),
    CONSTRAINT fk_item_pedido FOREIGN KEY (id_pedido)
        REFERENCES pedido (id_pedido) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_item_lote FOREIGN KEY (id_lote)
        REFERENCES lote (id_lote) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_item_quantidade CHECK (quantidade > 0),
    CONSTRAINT ck_item_preco CHECK (preco_unitario >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- PAGAMENTO (um por pedido pago)
-- ---------------------------------------------------------------------
CREATE TABLE pagamento (
    id_pagamento     INT           NOT NULL AUTO_INCREMENT,
    id_pedido        INT           NOT NULL,
    metodo           ENUM('PIX','Cartão de Crédito','Boleto') NOT NULL,
    data_confirmacao DATETIME      NOT NULL,
    valor_liquidado  DECIMAL(10,2) NOT NULL,
    CONSTRAINT pk_pagamento PRIMARY KEY (id_pagamento),
    CONSTRAINT uq_pagamento_pedido UNIQUE (id_pedido),
    CONSTRAINT fk_pagamento_pedido FOREIGN KEY (id_pedido)
        REFERENCES pedido (id_pedido) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_pagamento_valor CHECK (valor_liquidado >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- LOG_ALTERACAO_PRECO (auditoria de preço de lote, preenchida por trigger)
-- ---------------------------------------------------------------------
CREATE TABLE log_alteracao_preco (
    id_log          INT           NOT NULL AUTO_INCREMENT,
    id_lote         INT           NOT NULL,
    usuario         VARCHAR(80)   NOT NULL,
    data_alteracao  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    preco_antigo    DECIMAL(10,2) NOT NULL,
    preco_novo      DECIMAL(10,2) NOT NULL,
    CONSTRAINT pk_log_alteracao_preco PRIMARY KEY (id_log),
    CONSTRAINT fk_log_lote FOREIGN KEY (id_lote)
        REFERENCES lote (id_lote) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
