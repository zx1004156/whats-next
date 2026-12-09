-- What's Next（GTD）：Supabase 資料庫設定
-- 用法：Supabase 後台 → SQL Editor → 貼上全部 → Run（跑一次就好）

create table if not exists public.gtd_items (
  id          text primary key,                         -- 由前端產生
  user_id     uuid not null default auth.uid()
              references auth.users(id) on delete cascade,
  data        jsonb not null,                           -- 整筆項目（待做／專案／長期想做…）
  updated_at  timestamptz not null default now()
);

create index if not exists gtd_items_user_idx on public.gtd_items (user_id);

-- ===== RLS：每個人只能讀寫自己的資料 =====
alter table public.gtd_items enable row level security;

drop policy if exists "select own" on public.gtd_items;
drop policy if exists "insert own" on public.gtd_items;
drop policy if exists "update own" on public.gtd_items;
drop policy if exists "delete own" on public.gtd_items;

create policy "select own" on public.gtd_items
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "insert own" on public.gtd_items
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "update own" on public.gtd_items
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "delete own" on public.gtd_items
  for delete to authenticated using ((select auth.uid()) = user_id);

-- ===== 即時同步（筆電／手機互相即時更新）=====
do $$
begin
  alter publication supabase_realtime add table public.gtd_items;
exception when duplicate_object then null;
end $$;

-- ===== 練習用 SQL =====
-- 各分類有幾件：
-- select data->>'list' as list, count(*) from public.gtd_items
-- where data->>'kind' is null group by 1;
-- 還沒有下一步的專案：
-- select p.data->>'name' from public.gtd_items p
-- where p.data->>'kind' = 'project' and p.data->>'status' = 'active'
--   and not exists (select 1 from public.gtd_items t
--     where t.data->>'project' = p.id and t.data->>'list' = 'todo');
