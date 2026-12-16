CREATE TABLE orders (
    id BIGSERIAL PRIMARY KEY,
    customer_name VARCHAR(150) NOT NULL,
    total_amount NUMERIC(12, 2) NOT NULL,
    status VARCHAR(30) NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Données de démonstration
INSERT INTO orders (customer_name, total_amount, status) VALUES ('Société Alpha', 1250.00, 'PAID');
INSERT INTO orders (customer_name, total_amount, status) VALUES ('SNC Entreprise', 450.50, 'PENDING');