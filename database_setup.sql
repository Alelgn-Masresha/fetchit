-- Create the unified delivery_jobs table
-- This table will store both seller-created deliveries and buyer-requested orders

CREATE TABLE IF NOT EXISTS delivery_jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Common fields for both job types
    job_type INTEGER NOT NULL, -- 0: delivery, 1: order
    driver_id UUID REFERENCES users(id),
    driver_name TEXT,
    driver_phone TEXT,
    driver_rating DECIMAL(3,2),
    status INTEGER NOT NULL DEFAULT 0, -- 0: pending, 1: accepted, 2: picked_up, 3: en_route, 4: delivered, 5: cancelled
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    accepted_at TIMESTAMP WITH TIME ZONE,
    picked_up_at TIMESTAMP WITH TIME ZONE,
    delivered_at TIMESTAMP WITH TIME ZONE,
    notes TEXT,
    tracking_id TEXT,
    proof_of_delivery_url TEXT,
    
    -- Delivery-specific fields (when job_type = 0)
    sender_id UUID REFERENCES users(id), -- For deliveries created by sellers
    pickup_location JSONB, -- Address object
    dropoff_locations JSONB, -- Array of Address objects
    package JSONB, -- Package details
    vehicle_type INTEGER, -- 0: motorcycle, 1: van, 2: truck
    payment_method INTEGER, -- 0: wallet, 1: chapa, 2: cod
    scheduled_time TIMESTAMP WITH TIME ZONE,
    cost DECIMAL(10,2),
    
    -- Order-specific fields (when job_type = 1)
    buyer_id UUID REFERENCES users(id), -- For orders created by buyers
    buyer_name TEXT,
    seller_id UUID REFERENCES users(id),
    seller_name TEXT,
    product JSONB, -- Product details
    quantity INTEGER,
    unit_price DECIMAL(10,2),
    total_price DECIMAL(10,2),
    delivery_fee DECIMAL(10,2),
    pickup_address JSONB, -- Address object (product location)
    delivery_address JSONB, -- Address object (buyer's address)
    negotiation_data JSONB,
    
    -- Constraints
    CONSTRAINT valid_job_type CHECK (job_type IN (0, 1)),
    CONSTRAINT valid_status CHECK (status IN (0, 1, 2, 3, 4, 5)),
    CONSTRAINT valid_vehicle_type CHECK (vehicle_type IS NULL OR vehicle_type IN (0, 1, 2)),
    CONSTRAINT valid_payment_method CHECK (payment_method IS NULL OR payment_method IN (0, 1, 2)),
    CONSTRAINT delivery_fields_check CHECK (
        (job_type = 0 AND sender_id IS NOT NULL AND pickup_location IS NOT NULL AND dropoff_locations IS NOT NULL AND package IS NOT NULL AND cost IS NOT NULL) OR
        (job_type = 1 AND buyer_id IS NOT NULL AND seller_id IS NOT NULL AND product IS NOT NULL AND delivery_fee IS NOT NULL)
    )
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_delivery_jobs_job_type ON delivery_jobs(job_type);
CREATE INDEX IF NOT EXISTS idx_delivery_jobs_status ON delivery_jobs(status);
CREATE INDEX IF NOT EXISTS idx_delivery_jobs_driver_id ON delivery_jobs(driver_id);
CREATE INDEX IF NOT EXISTS idx_delivery_jobs_created_at ON delivery_jobs(created_at);
CREATE INDEX IF NOT EXISTS idx_delivery_jobs_sender_id ON delivery_jobs(sender_id);
CREATE INDEX IF NOT EXISTS idx_delivery_jobs_buyer_id ON delivery_jobs(buyer_id);
CREATE INDEX IF NOT EXISTS idx_delivery_jobs_seller_id ON delivery_jobs(seller_id);

-- Add comments for documentation
COMMENT ON TABLE delivery_jobs IS 'Unified table for both delivery jobs and order deliveries';
COMMENT ON COLUMN delivery_jobs.job_type IS '0: delivery (seller-created), 1: order (buyer-requested)';
COMMENT ON COLUMN delivery_jobs.status IS '0: pending, 1: accepted, 2: picked_up, 3: en_route, 4: delivered, 5: cancelled';
COMMENT ON COLUMN delivery_jobs.vehicle_type IS '0: motorcycle, 1: van, 2: truck (only for deliveries)';
COMMENT ON COLUMN delivery_jobs.payment_method IS '0: wallet, 1: chapa, 2: cod (only for deliveries)';

-- Example of how to insert a delivery job
-- INSERT INTO delivery_jobs (
--     job_type, sender_id, pickup_location, dropoff_locations, package, 
--     vehicle_type, payment_method, scheduled_time, cost, status
-- ) VALUES (
--     0, 'sender-uuid', '{"fullAddress": "Pickup Location"}', 
--     '[{"fullAddress": "Dropoff Location"}]', '{"description": "Package details"}',
--     1, 0, NOW() + INTERVAL '1 hour', 25.00, 0
-- );

-- Example of how to insert an order job
-- INSERT INTO delivery_jobs (
--     job_type, buyer_id, buyer_name, seller_id, seller_name, product,
--     quantity, unit_price, total_price, delivery_fee, pickup_address, delivery_address
-- ) VALUES (
--     1, 'buyer-uuid', 'John Doe', 'seller-uuid', 'Jane Smith', '{"name": "Product Name"}',
--     2, 15.00, 30.00, 5.00, '{"fullAddress": "Product Location"}', '{"fullAddress": "Delivery Address"}'
-- );
