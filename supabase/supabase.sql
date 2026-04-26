-- Fleet Management System - Complete Database Schema
-- Run this in Supabase SQL Editor

-- =====================================================
-- 1. ENUMS
-- =====================================================

-- User roles
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'user_role') THEN
    CREATE TYPE public.user_role AS ENUM ('admin', 'driver', 'maintainer');
  END IF;
END $$;

-- Vehicle status
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'vehicle_status') THEN
    CREATE TYPE public.vehicle_status AS ENUM (
      'available',
      'in_use',
      'maintenance',
      'out_of_service'
    );
  END IF;
END $$;

-- Trip status
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'trip_status') THEN
    CREATE TYPE public.trip_status AS ENUM (
      'scheduled',
      'in_progress',
      'completed',
      'cancelled'
    );
  END IF;
END $$;

-- Maintenance status
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'maintenance_status') THEN
    CREATE TYPE public.maintenance_status AS ENUM (
      'scheduled',
      'in_progress',
      'completed',
      'overdue',
      'deferred'
    );
  END IF;
END $$;

-- Maintenance type
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'maintenance_type') THEN
    CREATE TYPE public.maintenance_type AS ENUM (
      'routine',
      'repair',
      'inspection',
      'emergency'
    );
  END IF;
END $$;

-- =====================================================
-- 2. TABLES
-- =====================================================

-- Vehicles Table
CREATE TABLE IF NOT EXISTS public.vehicles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  vehicle_number VARCHAR(50) UNIQUE NOT NULL,
  make VARCHAR(100) NOT NULL,
  model VARCHAR(100) NOT NULL,
  year INTEGER NOT NULL CHECK (year >= 1900 AND year <= 2100),
  color VARCHAR(50),
  vin VARCHAR(17) UNIQUE,
  license_plate VARCHAR(20) UNIQUE NOT NULL,
  status public.vehicle_status NOT NULL DEFAULT 'available',
  mileage INTEGER DEFAULT 0 CHECK (mileage >= 0),
  fuel_type VARCHAR(50),
  capacity INTEGER CHECK (capacity > 0),
  notes TEXT,
  assigned_driver_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES auth.users(id)
);

-- Trips Table
CREATE TABLE IF NOT EXISTS public.trips (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  vehicle_id UUID NOT NULL REFERENCES public.vehicles(id) ON DELETE CASCADE,
  driver_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  trip_number VARCHAR(50) UNIQUE NOT NULL,
  status public.trip_status NOT NULL DEFAULT 'scheduled',
  start_location TEXT NOT NULL,
  end_location TEXT NOT NULL,
  start_time TIMESTAMPTZ,
  end_time TIMESTAMPTZ,
  scheduled_start TIMESTAMPTZ NOT NULL,

  start_lat DECIMAL(10, 8),
  start_lng DECIMAL(11, 8),
  end_lat DECIMAL(10, 8),
  end_lng DECIMAL(11, 8),
  distance_km DECIMAL(10, 2) CHECK (distance_km >= 0),
  purpose TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES auth.users(id)
);

-- Maintenance Records Table
CREATE TABLE IF NOT EXISTS public.maintenance_records (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  vehicle_id UUID NOT NULL REFERENCES public.vehicles(id) ON DELETE CASCADE,
  maintainer_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  maintenance_type public.maintenance_type NOT NULL DEFAULT 'routine',
  status public.maintenance_status NOT NULL DEFAULT 'scheduled',
  title VARCHAR(200) NOT NULL,
  description TEXT,
  scheduled_date TIMESTAMPTZ NOT NULL,
  completed_date TIMESTAMPTZ,
  cost DECIMAL(10, 2) CHECK (cost >= 0),
  mileage_at_maintenance INTEGER CHECK (mileage_at_maintenance >= 0),
  next_maintenance_date TIMESTAMPTZ,
  parts_replaced TEXT[],
  notes TEXT,
  reported_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  reporter_role public.user_role,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES auth.users(id)
);

-- =====================================================
-- 3. INDEXES FOR PERFORMANCE
-- =====================================================

CREATE INDEX IF NOT EXISTS idx_vehicles_status ON public.vehicles(status);
CREATE INDEX IF NOT EXISTS idx_vehicles_license_plate ON public.vehicles(license_plate);
CREATE INDEX IF NOT EXISTS idx_vehicles_assigned_driver_id ON public.vehicles(assigned_driver_id);
CREATE UNIQUE INDEX IF NOT EXISTS idx_vehicles_assigned_driver ON public.vehicles(assigned_driver_id) WHERE assigned_driver_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_trips_vehicle_id ON public.trips(vehicle_id);
CREATE INDEX IF NOT EXISTS idx_trips_driver_id ON public.trips(driver_id);
CREATE INDEX IF NOT EXISTS idx_trips_status ON public.trips(status);
CREATE INDEX IF NOT EXISTS idx_trips_scheduled_start ON public.trips(scheduled_start);
CREATE INDEX IF NOT EXISTS idx_maintenance_vehicle_id ON public.maintenance_records(vehicle_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_status ON public.maintenance_records(status);
CREATE INDEX IF NOT EXISTS idx_maintenance_scheduled_date ON public.maintenance_records(scheduled_date);
CREATE INDEX IF NOT EXISTS idx_maintenance_reported_by ON public.maintenance_records(reported_by);

-- =====================================================
-- 4. ROW LEVEL SECURITY (RLS)
-- =====================================================

ALTER TABLE public.vehicles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trips ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.maintenance_records ENABLE ROW LEVEL SECURITY;

-- Vehicles Policies
DROP POLICY IF EXISTS "Authenticated users can view vehicles" ON public.vehicles;
CREATE POLICY "Authenticated users can view vehicles"
  ON public.vehicles FOR SELECT
  TO authenticated
  USING (true);

DROP POLICY IF EXISTS "Admins can insert vehicles" ON public.vehicles;
CREATE POLICY "Admins can insert vehicles"
  ON public.vehicles FOR INSERT
  TO authenticated
  WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "Admins can update vehicles" ON public.vehicles;
CREATE POLICY "Admins can update vehicles"
  ON public.vehicles FOR UPDATE
  TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "Admins can delete vehicles" ON public.vehicles;
CREATE POLICY "Admins can delete vehicles"
  ON public.vehicles FOR DELETE
  TO authenticated
  USING (public.is_admin());

-- Trips Policies
DROP POLICY IF EXISTS "Users can view their own trips" ON public.trips;
CREATE POLICY "Users can view their own trips"
  ON public.trips FOR SELECT
  TO authenticated
  USING (driver_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "Admins can manage all trips" ON public.trips;
CREATE POLICY "Admins can manage all trips"
  ON public.trips FOR ALL
  TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "Drivers can update their own trips" ON public.trips;
CREATE POLICY "Drivers can update their own trips"
  ON public.trips FOR UPDATE
  TO authenticated
  USING (driver_id = auth.uid())
  WITH CHECK (driver_id = auth.uid());

-- Maintenance Policies
DROP POLICY IF EXISTS "Maintainers and admins can view maintenance" ON public.maintenance_records;
CREATE POLICY "Maintainers and admins can view maintenance"
  ON public.maintenance_records FOR SELECT
  TO authenticated
  USING (
    public.is_admin() OR
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'maintainer'
    )
  );

DROP POLICY IF EXISTS "Drivers can view their vehicle maintenance" ON public.maintenance_records;
CREATE POLICY "Drivers can view their vehicle maintenance"
  ON public.maintenance_records FOR SELECT
  TO authenticated
  USING (
    -- View records for assigned vehicles
    EXISTS (
      SELECT 1 FROM public.vehicles v
      WHERE v.id = maintenance_records.vehicle_id
      AND v.assigned_driver_id = auth.uid()
    ) OR
    -- View records they reported
    reported_by = auth.uid()
  );

DROP POLICY IF EXISTS "Admins can manage maintenance" ON public.maintenance_records;
CREATE POLICY "Admins can manage maintenance"
  ON public.maintenance_records FOR ALL
  TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "Maintainers can update assigned maintenance" ON public.maintenance_records;
CREATE POLICY "Maintainers can update assigned maintenance"
  ON public.maintenance_records FOR UPDATE
  TO authenticated
  USING (maintainer_id = auth.uid())
  WITH CHECK (maintainer_id = auth.uid());

DROP POLICY IF EXISTS "Drivers can report issues for assigned vehicles" ON public.maintenance_records;
CREATE POLICY "Drivers can report issues for assigned vehicles"
  ON public.maintenance_records FOR INSERT
  TO authenticated
  WITH CHECK (
    -- Directly assigned (existing check)
    EXISTS (
      SELECT 1 FROM public.vehicles v
      WHERE v.id = maintenance_records.vehicle_id
      AND v.assigned_driver_id = auth.uid()
    ) OR
    -- Maintainers (existing check)
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'maintainer'
    ) OR
    -- Allow if the driver has an active or recent trip with this vehicle
    EXISTS (
        SELECT 1 FROM public.trips t
        WHERE t.vehicle_id = maintenance_records.vehicle_id
        AND t.driver_id = auth.uid()
    )
  );

-- =====================================================
-- 5. FUNCTIONS
-- =====================================================

-- Helper function to check if current user is admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
    AND role = 'admin'
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Triggers for updated_at
DROP TRIGGER IF EXISTS update_vehicles_updated_at ON public.vehicles;
CREATE TRIGGER update_vehicles_updated_at
  BEFORE UPDATE ON public.vehicles
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS update_trips_updated_at ON public.trips;
CREATE TRIGGER update_trips_updated_at
  BEFORE UPDATE ON public.trips
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS update_maintenance_updated_at ON public.maintenance_records;
CREATE TRIGGER update_maintenance_updated_at
  BEFORE UPDATE ON public.maintenance_records
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

-- Function to automatically update vehicle status
CREATE OR REPLACE FUNCTION public.update_vehicle_status_from_trips()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.status = 'in_progress' THEN
    UPDATE public.vehicles
    SET status = 'in_use'
    WHERE id = NEW.vehicle_id;
  ELSIF NEW.status = 'completed' OR NEW.status = 'cancelled' THEN
    -- Only set to available if no other active trips
    UPDATE public.vehicles
    SET status = 'available'
    WHERE id = NEW.vehicle_id
    AND NOT EXISTS (
      SELECT 1 FROM public.trips
      WHERE vehicle_id = NEW.vehicle_id
      AND status = 'in_progress'
      AND id != NEW.id
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_vehicle_status_on_trip_change ON public.trips;
CREATE TRIGGER update_vehicle_status_on_trip_change
  AFTER INSERT OR UPDATE OF status ON public.trips
  FOR EACH ROW
  EXECUTE FUNCTION public.update_vehicle_status_from_trips();

-- Trigger to enforce trip driver matches vehicle's assigned driver
DROP TRIGGER IF EXISTS enforce_trip_driver_vehicle_match ON public.trips;
CREATE TRIGGER enforce_trip_driver_vehicle_match
    BEFORE INSERT OR UPDATE ON public.trips
    FOR EACH ROW
    EXECUTE FUNCTION public.validate_trip_driver_vehicle_match();

-- Trigger to prevent unassigning driver with active trips
DROP TRIGGER IF EXISTS prevent_unassign_with_active_trips ON public.vehicles;
CREATE TRIGGER prevent_unassign_with_active_trips
    BEFORE UPDATE ON public.vehicles
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_unassign_driver_with_trips();

-- Function to check for overdue maintenance
CREATE OR REPLACE FUNCTION public.check_overdue_maintenance()
RETURNS void AS $$
BEGIN
  UPDATE public.maintenance_records
  SET status = 'overdue'
  WHERE status = 'scheduled'
  AND scheduled_date < NOW();
END;
$$ LANGUAGE plpgsql;

-- Function to validate that trip driver matches vehicle's assigned driver
CREATE OR REPLACE FUNCTION public.validate_trip_driver_vehicle_match()
RETURNS TRIGGER AS $$
DECLARE
    assigned_driver UUID;
BEGIN
    -- Get the assigned driver for the vehicle
    SELECT assigned_driver_id INTO assigned_driver
    FROM public.vehicles
    WHERE id = NEW.vehicle_id;
    
    -- If vehicle has no assigned driver, reject the trip
    IF assigned_driver IS NULL THEN
        RAISE EXCEPTION 'Cannot create/update trip: Vehicle % has no assigned driver. Please assign a driver to the vehicle first.', NEW.vehicle_id;
    END IF;
    
    -- If trip driver doesn't match vehicle's assigned driver, reject
    IF NEW.driver_id != assigned_driver THEN
        RAISE EXCEPTION 'Cannot create/update trip: Driver % does not match vehicle''s assigned driver %. Trips must use the vehicle''s permanently assigned driver.', NEW.driver_id, assigned_driver;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function to prevent unassigning driver if they have active/scheduled trips
CREATE OR REPLACE FUNCTION public.prevent_unassign_driver_with_trips()
RETURNS TRIGGER AS $$
DECLARE
    active_trip_count INTEGER;
BEGIN
    -- Only check if assigned_driver_id is being set to NULL (unassignment)
    IF OLD.assigned_driver_id IS NOT NULL AND NEW.assigned_driver_id IS NULL THEN
        -- Count active or scheduled trips for this driver with this vehicle
        SELECT COUNT(*) INTO active_trip_count
        FROM public.trips
        WHERE driver_id = OLD.assigned_driver_id
          AND vehicle_id = NEW.id
          AND status IN ('scheduled', 'in_progress');
        
        IF active_trip_count > 0 THEN
            RAISE EXCEPTION 'Cannot unassign driver: Driver has % active or scheduled trip(s) for this vehicle. Please cancel or complete these trips first.', active_trip_count;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- 6. RPC FUNCTIONS FOR DASHBOARD STATS
-- =====================================================

-- Get dashboard statistics
CREATE OR REPLACE FUNCTION public.get_dashboard_stats()
RETURNS JSON AS $$
DECLARE
  result JSON;
BEGIN
  SELECT json_build_object(
    'vehicles', json_build_object(
      'total', (SELECT COUNT(*) FROM public.vehicles),
      'active', (SELECT COUNT(*) FROM public.vehicles WHERE status = 'in_use'),
      'available', (SELECT COUNT(*) FROM public.vehicles WHERE status = 'available'),
      'maintenance', (SELECT COUNT(*) FROM public.vehicles WHERE status = 'maintenance')
    ),
    'drivers', json_build_object(
      'total', (SELECT COUNT(*) FROM public.profiles WHERE role = 'driver'),
      'on_duty', (SELECT COUNT(DISTINCT driver_id) FROM public.trips WHERE status = 'in_progress')
    ),
    'maintenance', json_build_object(
      'pending', (SELECT COUNT(*) FROM public.maintenance_records WHERE status = 'scheduled'),
      'overdue', (SELECT COUNT(*) FROM public.maintenance_records WHERE status = 'overdue'),
      'this_week', (
        SELECT COUNT(*) FROM public.maintenance_records
        WHERE status = 'scheduled'
        AND scheduled_date BETWEEN NOW() AND NOW() + INTERVAL '7 days'
      )
    ),
    'trips_today', json_build_object(
      'completed', (
        SELECT COUNT(*) FROM public.trips
        WHERE status = 'completed'
        AND DATE(end_time) = CURRENT_DATE
      ),
      'in_progress', (SELECT COUNT(*) FROM public.trips WHERE status = 'in_progress'),
      'scheduled', (
        SELECT COUNT(*) FROM public.trips
        WHERE status = 'scheduled'
        AND DATE(scheduled_start) = CURRENT_DATE
      ),
      'cancelled', (
        SELECT COUNT(*) FROM public.trips
        WHERE status = 'cancelled'
        AND DATE(updated_at) = CURRENT_DATE
      )
    )
  ) INTO result;
  
  RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.get_dashboard_stats() TO authenticated;

-- =====================================================
-- 7. PARTS INVENTORY TABLES
-- =====================================================

-- Parts category enum
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'part_category') THEN
    CREATE TYPE public.part_category AS ENUM (
      'engine',
      'transmission',
      'brakes',
      'suspension',
      'electrical',
      'body',
      'tires',
      'fluids',
      'filters',
      'other'
    );
  END IF;
END $$;

-- Parts Inventory Table
CREATE TABLE IF NOT EXISTS public.inventory_parts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  part_number VARCHAR(100) UNIQUE NOT NULL,
  part_name VARCHAR(200) NOT NULL,
  category public.part_category NOT NULL,
  description TEXT,
  quantity INTEGER NOT NULL DEFAULT 0 CHECK (quantity >= 0),
  unit_cost DECIMAL(10, 2) NOT NULL CHECK (unit_cost >= 0),
  reorder_level INTEGER NOT NULL DEFAULT 10 CHECK (reorder_level >= 0),
  supplier_name VARCHAR(200),
  supplier_contact VARCHAR(100),
  location VARCHAR(100),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES auth.users(id)
);

-- Part usage tracking table (links parts to maintenance records)
CREATE TABLE IF NOT EXISTS public.maintenance_parts_used (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  maintenance_id UUID NOT NULL REFERENCES public.maintenance_records(id) ON DELETE CASCADE,
  part_id UUID NOT NULL REFERENCES public.inventory_parts(id) ON DELETE RESTRICT,
  quantity_used INTEGER NOT NULL CHECK (quantity_used > 0),
  cost_at_time DECIMAL(10, 2) NOT NULL CHECK (cost_at_time >= 0),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes for inventory
CREATE INDEX IF NOT EXISTS idx_inventory_category ON public.inventory_parts(category);
CREATE INDEX IF NOT EXISTS idx_inventory_quantity ON public.inventory_parts(quantity);
CREATE INDEX IF NOT EXISTS idx_inventory_part_number ON public.inventory_parts(part_number);
CREATE INDEX IF NOT EXISTS idx_maintenance_parts_maintenance_id ON public.maintenance_parts_used(maintenance_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_parts_part_id ON public.maintenance_parts_used(part_id);

-- RLS for inventory tables
ALTER TABLE public.inventory_parts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.maintenance_parts_used ENABLE ROW LEVEL SECURITY;

-- Maintainers and admins can view inventory
DROP POLICY IF EXISTS "Maintainers and admins can view inventory" ON public.inventory_parts;
CREATE POLICY "Maintainers and admins can view inventory"
  ON public.inventory_parts FOR SELECT
  TO authenticated
  USING (
    public.is_admin() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'maintainer')
  );

-- Maintainers and admins can manage inventory
DROP POLICY IF EXISTS "Maintainers and admins can manage inventory" ON public.inventory_parts;
CREATE POLICY "Maintainers and admins can manage inventory"
  ON public.inventory_parts FOR ALL
  TO authenticated
  USING (
    public.is_admin() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'maintainer')
  );

-- Parts usage policies
DROP POLICY IF EXISTS "Maintainers and admins can view parts usage" ON public.maintenance_parts_used;
CREATE POLICY "Maintainers and admins can view parts usage"
  ON public.maintenance_parts_used FOR SELECT
  TO authenticated
  USING (
    public.is_admin() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'maintainer')
  );

DROP POLICY IF EXISTS "Maintainers and admins can manage parts usage" ON public.maintenance_parts_used;
CREATE POLICY "Maintainers and admins can manage parts usage"
  ON public.maintenance_parts_used FOR ALL
  TO authenticated
  USING (
    public.is_admin() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'maintainer')
  );

-- Trigger for inventory updated_at
DROP TRIGGER IF EXISTS update_inventory_updated_at ON public.inventory_parts;
CREATE TRIGGER update_inventory_updated_at
  BEFORE UPDATE ON public.inventory_parts
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

-- Function to update inventory when parts are used
CREATE OR REPLACE FUNCTION public.update_inventory_on_part_usage()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE public.inventory_parts
  SET quantity = quantity - NEW.quantity_used
  WHERE id = NEW.part_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Part with id % not found', NEW.part_id;
  END IF;
  
  -- Check if inventory goes negative
  IF (SELECT quantity FROM public.inventory_parts WHERE id = NEW.part_id) < 0 THEN
    RAISE EXCEPTION 'Insufficient inventory for part id %', NEW.part_id;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_inventory_after_usage ON public.maintenance_parts_used;
CREATE TRIGGER update_inventory_after_usage
  AFTER INSERT ON public.maintenance_parts_used
  FOR EACH ROW
  EXECUTE FUNCTION public.update_inventory_on_part_usage();

-- =====================================================
-- 8. UPDATE MAINTENANCE POLICIES FOR MAINTAINERS
-- =====================================================

-- Remove existing maintainer update policy
DROP POLICY IF EXISTS "Maintainers can update assigned maintenance" ON public.maintenance_records;

-- New policy: Maintainers can manage all maintenance
DROP POLICY IF EXISTS "Maintainers can manage all maintenance" ON public.maintenance_records;
CREATE POLICY "Maintainers can manage all maintenance"
  ON public.maintenance_records FOR ALL
  TO authenticated
  USING (
    public.is_admin() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'maintainer')
  );

-- =====================================================
-- 9. USER PROFILES TABLE
-- =====================================================

-- Profiles Table (stores user metadata and roles)
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.user_role NOT NULL DEFAULT 'driver',
  full_name TEXT,
  phone TEXT,
  address TEXT,
  must_set_password BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Users can view their own profile
DROP POLICY IF EXISTS "Users can view own profile" ON public.profiles;
CREATE POLICY "Users can view own profile"
  ON public.profiles FOR SELECT
  TO authenticated
  USING (auth.uid() = id OR public.is_admin());

-- Only admins can insert profiles
DROP POLICY IF EXISTS "Admins can insert profiles" ON public.profiles;
CREATE POLICY "Admins can insert profiles"
  ON public.profiles FOR INSERT
  TO authenticated
  WITH CHECK (public.is_admin());

-- Only admins can update profiles
DROP POLICY IF EXISTS "Admins can update profiles" ON public.profiles;
CREATE POLICY "Admins can update profiles"
  ON public.profiles FOR UPDATE
  TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- Only admins can delete profiles
DROP POLICY IF EXISTS "Admins can delete profiles" ON public.profiles;
CREATE POLICY "Admins can delete profiles"
  ON public.profiles FOR DELETE
  TO authenticated
  USING (public.is_admin());

-- Index for performance
CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles(role);
CREATE INDEX IF NOT EXISTS idx_profiles_phone ON public.profiles(phone);

-- Trigger for updated_at
DROP TRIGGER IF EXISTS update_profiles_updated_at ON public.profiles;
CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

-- Function to automatically create profile when user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, role, full_name)
  VALUES (
    NEW.id,
    'driver', -- default role
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email)
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger on auth.users
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- =====================================================
-- 10. SCHEMA RELOAD NOTIFICATION
-- =====================================================

-- Force a schema cache reload (sometimes needed after schema changes)
NOTIFY pgrst, 'reload config';

-- =====================================================
-- 11. SAMPLE DATA (Optional - for testing)
-- =====================================================

-- Uncomment to insert sample data
/*
-- Sample vehicles
INSERT INTO public.vehicles (vehicle_number, make, model, year, license_plate, status, mileage, fuel_type, capacity)
VALUES
  ('VEH001', 'Toyota', 'Camry', 2022, 'ABC-1234', 'available', 15000, 'Gasoline', 5),
  ('VEH002', 'Honda', 'Accord', 2021, 'XYZ-5678', 'available', 20000, 'Gasoline', 5),
  ('VEH003', 'Ford', 'Transit', 2023, 'DEF-9012', 'maintenance', 5000, 'Diesel', 12);
*/
