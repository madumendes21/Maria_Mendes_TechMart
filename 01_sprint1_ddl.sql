/* =====================================================================
   HOMOLOGAÇÃO TÉCNICA: TECHMART CORPORATE SYSTEMS (db_techmart)
   CANDIDATO(A): Maria Mendes
   TURMA: [Coloque sua turma aqui] | DATA: 11/11/2026
   ARQUIVO: 01_sprint1_ddl.sql
   ===================================================================== */


DROP DATABASE IF EXISTS db_techmart;
CREATE DATABASE db_techmart DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE db_techmart;

-- 1. (Pai)
CREATE TABLE regioes (
    id_regiao INT AUTO_INCREMENT PRIMARY KEY,
    nome_regiao VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 2. Tabela Filiais
CREATE TABLE filiais (
    id_filial INT AUTO_INCREMENT PRIMARY KEY,
    nome_filial VARCHAR(100) NOT NULL UNIQUE,
    cidade VARCHAR(100) NOT NULL,
    id_regiao INT NOT NULL,
    CONSTRAINT fk_filiais_regioes FOREIGN KEY (id_regiao) 
        REFERENCES regioes(id_regiao) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 3. (Pai)
CREATE TABLE departamentos (
    id_departamento INT AUTO_INCREMENT PRIMARY KEY,
    nome_departamento VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 4. Tabela Colaboradores 
CREATE TABLE colaboradores (
    id_colaborador INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    cargo VARCHAR(50) NOT NULL,
    salario DECIMAL(10,2) NOT NULL,
    id_filial INT NOT NULL,
    id_departamento INT NULL, -- Permite estagiários sem departamento fixo
    id_supervisor INT NULL,   -- Diretoria Geral não possui supervisor
    CONSTRAINT fk_colaboradores_filiais FOREIGN KEY (id_filial) 
        REFERENCES filiais(id_filial) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_colaboradores_departamentos FOREIGN KEY (id_departamento) 
        REFERENCES departamentos(id_departamento) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_colaboradores_supervisor FOREIGN KEY (id_supervisor) 
        REFERENCES colaboradores(id_colaborador) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 5. Tabela Clientes (Pai)
CREATE TABLE clientes (
    id_cliente INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    documento VARCHAR(20) NOT NULL UNIQUE, -- CPF ou CNPJ
    tipo_pessoa ENUM('PF', 'PJ') NOT NULL,
    cidade VARCHAR(100) NOT NULL
) ENGINE=InnoDB;

-- 6. Tabela Categorias (Pai)
CREATE TABLE categorias (
    id_categoria INT AUTO_INCREMENT PRIMARY KEY,
    nome_categoria VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 7. Tabela Produtos (Depende de Categorias)
CREATE TABLE produtos (
    id_produto INT AUTO_INCREMENT PRIMARY KEY,
    nome_produto VARCHAR(100) NOT NULL UNIQUE,
    preco_unitario DECIMAL(10,2) NOT NULL,
    quantidade_estoque INT NOT NULL DEFAULT 0,
    id_categoria INT NOT NULL,
    CONSTRAINT fk_produtos_categorias FOREIGN KEY (id_categoria) 
        REFERENCES categorias(id_categoria) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 8. Tabela Pedidos (Depende de Filiais, Colaboradores e Clientes)
CREATE TABLE pedidos (
    id_pedido INT AUTO_INCREMENT PRIMARY KEY,
    data_pedido DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    id_filial INT NOT NULL,
    id_colaborador INT NOT NULL,
    id_cliente INT NULL, -- Cliente opcional em vendas rápidas de balcão
    valor_total DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_pedidos_filiais FOREIGN KEY (id_filial) 
        REFERENCES filiais(id_filial) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_pedidos_colaboradores FOREIGN KEY (id_colaborador) 
        REFERENCES colaboradores(id_colaborador) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_pedidos_clientes FOREIGN KEY (id_cliente) 
        REFERENCES clientes(id_cliente) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 9. Tabela Itens do Pedido (Depende de Pedidos e Produtos)
CREATE TABLE itens_pedido (
    id_pedido INT NOT NULL,
    id_produto INT NOT NULL,
    quantidade INT NOT NULL,
    preco_unitario DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (id_pedido, id_produto),
    CONSTRAINT fk_itens_pedidos FOREIGN KEY (id_pedido) 
        REFERENCES pedidos(id_pedido) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_itens_produtos FOREIGN KEY (id_produto) 
        REFERENCES produtos(id_produto) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 10. Tabela Log de Auditoria de Operações (Histórico do sistema)
CREATE TABLE log_auditoria_operacoes (
    id_log INT AUTO_INCREMENT PRIMARY KEY,
    data_hora DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo_operacao VARCHAR(20) NOT NULL,
    descricao TEXT NOT NULL,
    usuario_bd VARCHAR(100) NOT NULL
) ENGINE=InnoDB;
