-- 1. "Report a problem with this route": one-tap reports from the driving screen, so we learn where directions go wrong.
--    Anonymous (signed device id), no free text, no trip history: one point on the route, rounded by the client to ~100 m
--    (3 decimals; the database refuses anything finer), the route's instruction for that step (it names the road; column `road`), and the problem.
-- 2. Geoapify usage per day, counted by our API only when it actually calls Geoapify (edge-cache hits never reach it),
--    so /admin.html can warn before the free tier (3,000 requests/day) runs out.

create table route_feedback (
  id         uuid primary key default gen_random_uuid(),
  created_by uuid not null,
  ip_hash    text not null,
  problem    text not null check (problem in ('wrong_turn','road_closed','no_road','voice','other')),
  lat        double precision not null check (lat between 23.5 and 37.2 and lat = round(lat::numeric, 3)::double precision),
  lng        double precision not null check (lng between 60.8 and 77.9 and lng = round(lng::numeric, 3)::double precision),
  road       text check (road is null or char_length(road) <= 80),
  source     text not null check (source in ('osrm','estimate')),
  platform   text not null check (platform in ('web','android','ios')),
  reviewed   boolean not null default false,
  created_at timestamptz not null default now()
);
create index route_feedback_recent_idx on route_feedback (created_at desc);
create index route_feedback_owner_idx  on route_feedback (created_by, created_at desc);
create index route_feedback_ip_idx     on route_feedback (ip_hash, created_at desc);

create function route_feedback_before_insert() returns trigger language plpgsql as $$
begin
  if (select count(*) from route_feedback where created_by = new.created_by and created_at > now() - interval '1 hour') >= 10 then
    raise exception 'rate_limit' using errcode = 'P0001';
  end if;
  if (select count(*) from route_feedback where ip_hash = new.ip_hash and created_at > now() - interval '1 hour') >= 30 then
    raise exception 'rate_limit' using errcode = 'P0001';
  end if;
  -- the same device reporting the same problem at the same spot (~200 m) within 10 minutes is a repeat tap
  if exists (select 1 from route_feedback where created_by = new.created_by and problem = new.problem
               and abs(lat - new.lat) <= 0.002 and abs(lng - new.lng) <= 0.002
               and created_at > now() - interval '10 minutes') then
    raise exception 'duplicate_report' using errcode = 'P0001';
  end if;
  new.created_at := now();
  new.reviewed := false;
  return new;
end $$;
create trigger route_feedback_before_insert before insert on route_feedback
  for each row execute function route_feedback_before_insert();

create table provider_usage (
  day      date not null,
  provider text not null check (provider in ('geoapify')),
  kind     text not null check (kind in ('geocode','nearby')),
  calls    integer not null default 0 check (calls >= 0),
  primary key (day, provider, kind)
);

-- Same lock-down as the other tables (see 002).
alter table route_feedback enable row level security;
alter table provider_usage enable row level security;
revoke all on route_feedback from public;
revoke all on provider_usage from public;
do $$
declare r text;
begin
  foreach r in array array['anon', 'authenticated'] loop
    if exists (select 1 from pg_roles where rolname = r) then
      execute format('revoke all on route_feedback from %I', r);
      execute format('revoke all on provider_usage from %I', r);
    end if;
  end loop;
end $$;
