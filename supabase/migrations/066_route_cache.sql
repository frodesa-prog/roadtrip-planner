-- Migration 066: Mellomlagrer ferdig beregnet kjørerute per tur (brukes av USA-kartet)
-- Beregnes på nytt kun når signaturen (stopp, via-punkter, startdato) endres.

CREATE TABLE IF NOT EXISTS route_cache (
  trip_id    uuid primary key references trips(id) on delete cascade,
  signature  text not null,
  path       text not null,          -- Google encoded polyline (presisjon 1e5)
  meters     integer not null default 0,
  updated_at timestamptz default now()
);

ALTER TABLE route_cache ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Owner manages route cache" ON route_cache;
CREATE POLICY "Owner manages route cache" ON route_cache
  FOR ALL USING (
    trip_id IN (SELECT id FROM trips WHERE owner_id = auth.uid())
  ) WITH CHECK (
    trip_id IN (SELECT id FROM trips WHERE owner_id = auth.uid())
  );

DROP POLICY IF EXISTS "Les rutecache på delt tur" ON route_cache;
CREATE POLICY "Les rutecache på delt tur" ON route_cache
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM trip_shares
      WHERE trip_shares.trip_id = route_cache.trip_id
        AND trip_shares.shared_with_email = auth.email()
    )
  );
