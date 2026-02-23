CREATE INDEX idx_orders_status ON orders (status);
ALTER TABLE orders ADD COLUMN priority INT NOT NULL;
