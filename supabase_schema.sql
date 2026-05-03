-- Enable Row Level Security
-- Note: auth.users usually has RLS enabled by default. If this fails with "must be owner", it allows safe skipping.
-- alter table auth.users enable row level security;

-- Create profiles table (extends auth.users)
create table public.profiles (
  id uuid not null references auth.users(id) on delete cascade primary key,
  email text,
  first_name text,
  last_name text,
  role text, -- 'admin', 'hr', 'manager', 'employee', 'candidate'
  status text default 'active',
  profile_picture text,
  phone_number text,
  college_name text,
  roll_number text,
  branch text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Enable RLS on profiles
alter table public.profiles enable row level security;

-- RLS Policies for profiles
create policy "Public profiles are viewable by everyone" 
  on public.profiles for select 
  using ( true );

create policy "Users can insert their own profile" 
  on public.profiles for insert 
  with check ( auth.uid() = id );

create policy "Users can update own profile" 
  on public.profiles for update 
  using ( auth.uid() = id );

-- Create employees table
create table public.employees (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  employee_id text unique not null, -- e.g. EMP001
  department text,
  designation text,
  joining_date date,
  salary numeric,
  employment_type text, -- 'fullTime', 'partTime', 'contract'
  manager_id uuid references public.employees(id), -- Self-reference for hierarchy
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Enable RLS on employees
alter table public.employees enable row level security;

-- RLS Policies for employees
create policy "Employees are viewable by authenticated users" 
  on public.employees for select 
  to authenticated 
  using ( true );

create policy "Authenticated users can insert employees" 
  on public.employees for insert 
  to authenticated 
  with check ( true );

-- Create attendance table
create table public.attendance (
  id uuid default gen_random_uuid() primary key,
  employee_id uuid references public.employees(id) on delete cascade not null,
  date date not null,
  check_in timestamptz,
  check_out timestamptz,
  status text, -- 'present', 'absent', 'leave', 'late'
  created_at timestamptz default now()
);

-- Enable RLS on attendance
alter table public.attendance enable row level security;

-- RLS Policies for attendance
create policy "Attendance viewable by authenticated users" 
  on public.attendance for select 
  to authenticated 
  using ( true );

create policy "Authenticated users can insert attendance" 
  on public.attendance for insert 
  to authenticated 
  with check ( true );

-- Create leaves table
create table public.leaves (
  id uuid default gen_random_uuid() primary key,
  employee_id uuid references public.employees(id) on delete cascade not null,
  start_date date not null,
  end_date date not null,
  type text, -- 'sick', 'casual', 'earned'
  reason text,
  status text default 'pending', -- 'pending', 'approved', 'rejected'
  approved_by uuid references public.employees(id),
  rejection_reason text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Enable RLS on leaves
alter table public.leaves enable row level security;

-- RLS Policies for leaves
create policy "Leaves viewable by authenticated users" 
  on public.leaves for select 
  to authenticated 
  using ( true );

create policy "Authenticated users can insert leaves" 
  on public.leaves for insert 
  to authenticated 
  with check ( true );

create policy "Authenticated users can update leaves" 
  on public.leaves for update
  to authenticated 
  using ( true );

-- Create payroll table
create table public.payroll (
  id uuid default gen_random_uuid() primary key,
  employee_id uuid references public.employees(id) on delete cascade not null,
  month date not null, -- Store as first day of month e.g. 2023-10-01
  base_salary numeric not null,
  bonuses numeric default 0,
  deductions numeric default 0,
  net_salary numeric generated always as (base_salary + bonuses - deductions) stored,
  status text default 'pending', -- 'pending', 'processed', 'paid'
  generated_at timestamptz default now()
);

-- Enable RLS on payroll
alter table public.payroll enable row level security;

-- RLS Policies for payroll
create policy "Payroll viewable by authenticated users" 
  on public.payroll for select 
  to authenticated 
  using ( true );

-- FUNCTIONS & TRIGGERS

-- Function to handle new user signup
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, first_name, last_name, role, college_name, roll_number, branch)
  values (
    new.id, 
    new.email, 
    new.raw_user_meta_data->>'first_name', 
    new.raw_user_meta_data->>'last_name', 
    new.raw_user_meta_data->>'role',
    new.raw_user_meta_data->>'collegeName',
    new.raw_user_meta_data->>'rollNumber',
    new.raw_user_meta_data->>'branch'
  );
  return new;
end;
$$ language plpgsql security definer;

-- Trigger to call handle_new_user on auth.users insert
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
