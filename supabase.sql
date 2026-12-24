-- Rode uma vez no SQL Editor do Supabase
create table profiles(id uuid primary key references auth.users on delete cascade,name text not null,bio text,services text,event_types text,whatsapp text,photo_url text,media text);
alter table profiles enable row level security;
create policy ler on profiles for select using (true);
create policy dono on profiles for all to authenticated using (id=auth.uid()) with check (id=auth.uid());
create function touch() returns trigger language plpgsql as $$begin new.updated_at=now();return new;end$$;
do $$ declare t text; c text; begin
 for t,c in select * from (values
 ('clients','name text not null,phone text,email text,address text,notes text'),
 ('events','title text not null,client_id uuid references clients on delete set null,phone text,date date not null,start_time time not null,end_time time not null,address text,type text,value numeric,payment_method text,status text,equipment_needed text,notes text'),
 ('quotes','client_id uuid references clients on delete set null,event_id uuid references events on delete set null,value numeric,extras text,terms text,valid_until date,status text'),
 ('contracts','client_id uuid references clients on delete set null,event_id uuid references events on delete set null,value numeric,terms text,status text'),
 ('payments','description text not null,kind text,category text,amount numeric not null check(amount>=0),date date not null,status text,client_id uuid references clients on delete set null,event_id uuid references events on delete set null'),
 ('songs','name text not null,artist text,genre text,category text,list_type text,event_id uuid references events on delete set null,notes text'),
 ('equipment','name text not null,category text,quantity numeric,available text,notes text'),
 ('requests','name text not null,phone text not null,type text,date date,place text,time time,style text,notes text')) v(t,c)
 loop
  execute format('create table %I(id uuid primary key default gen_random_uuid(),user_id uuid not null default auth.uid() references auth.users on delete cascade,created_at timestamptz default now(),updated_at timestamptz default now(),%s)',t,c);
  execute format('alter table %I enable row level security',t);
  execute format('create policy dono on %I for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid())',t);
  execute format('create trigger touch before update on %I for each row execute function touch()',t);
 end loop; end $$;
create policy pedido_publico on requests for insert to anon,authenticated with check (exists(select 1 from profiles p where p.id=user_id) and length(name)<100 and length(phone)<30 and length(coalesce(notes,''))<2000);
grant select on profiles to anon; grant insert on requests to anon;
grant all on profiles,clients,events,quotes,contracts,payments,songs,equipment,requests to authenticated;
