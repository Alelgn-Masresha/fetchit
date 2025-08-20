-- FetchIt Database Schema for Supabase

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users table
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    roles TEXT[] NOT NULL DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    business_id VARCHAR(255),
    business_name VARCHAR(255),
    vehicle_type VARCHAR(100),
    address JSONB,
    profile_image_url TEXT,
    rating DECIMAL(3,2),
    total_deliveries INTEGER DEFAULT 0
);

-- Products table
CREATE TABLE products (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL,
    quantity INTEGER NOT NULL DEFAULT 0,
    category VARCHAR(100) NOT NULL,
    seller_id UUID REFERENCES users(id) ON DELETE CASCADE,
    seller_name VARCHAR(255) NOT NULL,
    location VARCHAR(255),
    images TEXT[] DEFAULT '{}',
    rating DECIMAL(3,2) DEFAULT 0,
    review_count INTEGER DEFAULT 0,
    is_available BOOLEAN DEFAULT true,
    is_negotiable BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Orders table
CREATE TABLE orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    buyer_id UUID REFERENCES users(id) ON DELETE CASCADE,
    seller_id UUID REFERENCES users(id) ON DELETE CASCADE,
    product_id UUID REFERENCES products(id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL,
    total_price DECIMAL(10,2) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending',
    delivery_address JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    driver_id UUID REFERENCES users(id) ON DELETE SET NULL
);

-- Deliveries table
CREATE TABLE deliveries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    seller_id UUID REFERENCES users(id) ON DELETE CASCADE,
    driver_id UUID REFERENCES users(id) ON DELETE SET NULL,
    pickup_location JSONB NOT NULL,
    dropoff_location JSONB NOT NULL,
    package_details JSONB NOT NULL,
    vehicle_type VARCHAR(100) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Drivers table
CREATE TABLE drivers (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    vehicle_type VARCHAR(100) NOT NULL,
    vehicle_model VARCHAR(255),
    license_number VARCHAR(255),
    rating DECIMAL(3,2) DEFAULT 0,
    total_deliveries INTEGER DEFAULT 0,
    status VARCHAR(50) DEFAULT 'Available',
    current_location JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Chat messages table
CREATE TABLE chat_messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
    sender_id UUID REFERENCES users(id) ON DELETE CASCADE,
    sender_name VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    is_offer BOOLEAN DEFAULT false,
    offer_details TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_products_seller_id ON products(seller_id);
CREATE INDEX idx_products_category ON products(category);
CREATE INDEX idx_orders_buyer_id ON orders(buyer_id);
CREATE INDEX idx_orders_seller_id ON orders(seller_id);
CREATE INDEX idx_deliveries_seller_id ON deliveries(seller_id);
CREATE INDEX idx_deliveries_driver_id ON deliveries(driver_id);
CREATE INDEX idx_drivers_vehicle_type ON drivers(vehicle_type);
CREATE INDEX idx_drivers_status ON drivers(status);
CREATE INDEX idx_chat_messages_order_id ON chat_messages(order_id);

-- Enable Row Level Security (RLS)
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE deliveries ENABLE ROW LEVEL SECURITY;
ALTER TABLE drivers ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_messages ENABLE ROW LEVEL SECURITY;

-- RLS Policies for users table
CREATE POLICY "Users can view their own profile" ON users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON users
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert their own profile" ON users
    FOR INSERT WITH CHECK (auth.uid() = id);

-- RLS Policies for products table
CREATE POLICY "Anyone can view products" ON products
    FOR SELECT USING (true);

CREATE POLICY "Sellers can insert their own products" ON products
    FOR INSERT WITH CHECK (auth.uid() = seller_id);

CREATE POLICY "Sellers can update their own products" ON products
    FOR UPDATE USING (auth.uid() = seller_id);

CREATE POLICY "Sellers can delete their own products" ON products
    FOR DELETE USING (auth.uid() = seller_id);

-- RLS Policies for orders table
CREATE POLICY "Buyers can view their own orders" ON orders
    FOR SELECT USING (auth.uid() = buyer_id);

CREATE POLICY "Sellers can view orders for their products" ON orders
    FOR SELECT USING (auth.uid() = seller_id);

CREATE POLICY "Buyers can create orders" ON orders
    FOR INSERT WITH CHECK (auth.uid() = buyer_id);

CREATE POLICY "Sellers can update order status" ON orders
    FOR UPDATE USING (auth.uid() = seller_id);

-- RLS Policies for deliveries table
CREATE POLICY "Sellers can view their own deliveries" ON deliveries
    FOR SELECT USING (auth.uid() = seller_id);

CREATE POLICY "Drivers can view assigned deliveries" ON deliveries
    FOR SELECT USING (auth.uid() = driver_id);

CREATE POLICY "Sellers can create deliveries" ON deliveries
    FOR INSERT WITH CHECK (auth.uid() = seller_id);

CREATE POLICY "Drivers can update delivery status" ON deliveries
    FOR UPDATE USING (auth.uid() = driver_id);

-- RLS Policies for drivers table
CREATE POLICY "Anyone can view available drivers" ON drivers
    FOR SELECT USING (true);

CREATE POLICY "Drivers can update their own profile" ON drivers
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Drivers can insert their own profile" ON drivers
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- RLS Policies for chat messages table
CREATE POLICY "Order participants can view chat messages" ON chat_messages
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM orders 
            WHERE orders.id = chat_messages.order_id 
            AND (orders.buyer_id = auth.uid() OR orders.seller_id = auth.uid())
        )
    );

CREATE POLICY "Order participants can send chat messages" ON chat_messages
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM orders 
            WHERE orders.id = chat_messages.order_id 
            AND (orders.buyer_id = auth.uid() OR orders.seller_id = auth.uid())
        )
    );

-- Insert sample data for testing
INSERT INTO users (id, name, email, phone, roles, business_name) VALUES
    ('550e8400-e29b-41d4-a716-446655440000', 'Test Buyer', 'buyer@test.com', '1234567890', ARRAY['Buyer'], NULL),
    ('550e8400-e29b-41d4-a716-446655440001', 'Test Seller', 'seller@test.com', '0987654321', ARRAY['Seller'], 'Test Business'),
    ('550e8400-e29b-41d4-a716-446655440002', 'Test Driver', 'driver@test.com', '5555555555', ARRAY['Driver'], NULL);

INSERT INTO drivers (user_id, vehicle_type, vehicle_model, rating, status) VALUES
    ('550e8400-e29b-41d4-a716-446655440002', 'Car', 'Toyota Camry', 4.8, 'Available');


-- Automatically create a public.users row when a new auth user is created
-- This uses auth.users as the source of truth and avoids RLS insert issues
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  roles_array text[];
begin
  -- Convert JSON array in raw_user_meta_data->'roles' to text[]; default to empty array
  select coalesce(array(
    select jsonb_array_elements_text(new.raw_user_meta_data->'roles')
  ), '{}')
  into roles_array;

  insert into public.users (id, name, email, phone, roles)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'name', ''),
    new.email,
    coalesce(new.raw_user_meta_data->>'phone', ''),
    roles_array
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();