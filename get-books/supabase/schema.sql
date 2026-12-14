-- Supabase schema for the scraped books.
--
-- TARGET: this file is written for Supabase, not for a plain PostgreSQL server.
-- The policy at the bottom grants access to the roles `anon` and `authenticated`,
-- which Supabase creates and grants table privileges to for you. On a vanilla
-- Postgres install those roles do not exist, so the final statement fails with
-- `role "anon" does not exist` -- and because RLS is enabled just above it, the
-- table would be left protected with no policy, i.e. unreadable. To run this
-- outside Supabase, create those two roles and grant them `select` on the table
-- first.
-- Run this once in your Supabase project:  Dashboard -> SQL Editor -> paste -> Run.

create table if not exists public.books (
    id            bigint generated always as identity primary key,
    title         text    not null,
    category      text,                    -- e.g. "Travel"; the explorer filters on this
    price_gbp     numeric(6,2),
    availability  text,
    rating        smallint check (rating between 1 and 5),
    num_available integer,                 -- stock count; only populated by --details
    detail_url    text    unique,          -- used as the upsert key (one row per book page)
    image_url     text,
    scraped_at    timestamptz default now()
);

-- If the table already exists from an earlier version of this file, add the
-- two newer columns rather than recreating it.
alter table public.books add column if not exists category      text;
alter table public.books add column if not exists num_available integer;

-- Helpful indexes for querying/sorting later.
create index if not exists books_price_idx    on public.books (price_gbp);
create index if not exists books_rating_idx   on public.books (rating);
create index if not exists books_category_idx on public.books (category);

-- ---------------------------------------------------------------------------
-- Row Level Security.
--
-- This is what makes it safe to ship the *publishable* key in index.html:
-- the browser can read this table and do nothing else. Without this block the
-- table has no read-only guarantee, so either the explorer cannot read it at
-- all, or -- if the table is left unprotected -- anyone holding the public key
-- could modify it. Run this as part of the setup, not as an afterthought.
--
-- The secret service_role key used by upload.py bypasses RLS by design, so the
-- loader keeps working.
alter table public.books enable row level security;

drop policy if exists "Public read access" on public.books;
create policy "Public read access"
    on public.books
    for select
    to anon, authenticated
    using (true);
