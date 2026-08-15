-- Enable necessary extensions
create extension if not exists "uuid-ossp";

-- 1. Profiles Table
create table if not exists public.profiles (
  id uuid references auth.users on delete cascade not null primary key,
  username text unique not null,
  full_name text not null,
  email text not null,
  avatar_url text,
  bio text,
  program_studi text,
  angkatan integer,
  location text,
  is_public boolean default true,
  role text default 'student' check (role in ('student', 'admin')),
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 2. Social Links
create table if not exists public.social_links (
  id uuid default uuid_generate_v4() primary key,
  profile_id uuid references public.profiles(id) on delete cascade not null unique,
  github text,
  linkedin text,
  website text,
  twitter text,
  instagram text
);

-- 3. Projects
create table if not exists public.projects (
  id uuid default uuid_generate_v4() primary key,
  profile_id uuid references public.profiles(id) on delete cascade not null,
  slug text not null,
  title text not null,
  description text not null,
  features text[],
  tech_stack text[],
  github_url text,
  live_demo_url text,
  cover_image text,
  is_featured boolean default false,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null,
  unique(profile_id, slug)
);

-- 4. Project Images
create table if not exists public.project_images (
  id uuid default uuid_generate_v4() primary key,
  project_id uuid references public.projects(id) on delete cascade not null,
  image_url text not null,
  display_order integer default 0
);

-- 5. Skills
create table if not exists public.skills (
  id uuid default uuid_generate_v4() primary key,
  name text unique not null,
  icon_name text
);

-- 6. Profile Skills (Many to Many)
create table if not exists public.profile_skills (
  profile_id uuid references public.profiles(id) on delete cascade not null,
  skill_id uuid references public.skills(id) on delete cascade not null,
  primary key (profile_id, skill_id)
);

-- 7. Certificates
create table if not exists public.certificates (
  id uuid default uuid_generate_v4() primary key,
  profile_id uuid references public.profiles(id) on delete cascade not null,
  title text not null,
  issuer text not null,
  issue_date date not null,
  credential_id text,
  credential_url text,
  image_url text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 8. Achievements
create table if not exists public.achievements (
  id uuid default uuid_generate_v4() primary key,
  profile_id uuid references public.profiles(id) on delete cascade not null,
  title text not null,
  category text not null, -- e.g., 'Competition', 'Award', 'Organization'
  description text,
  date date not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 9. Experiences
create table if not exists public.experiences (
  id uuid default uuid_generate_v4() primary key,
  profile_id uuid references public.profiles(id) on delete cascade not null,
  organization text not null,
  position text not null,
  start_date date not null,
  end_date date,
  description text,
  is_current boolean default false,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 10. Profile Views
create table if not exists public.profile_views (
  id uuid default uuid_generate_v4() primary key,
  profile_id uuid references public.profiles(id) on delete cascade not null,
  viewer_ip text,
  viewed_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- ==========================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ==========================================

-- Enable RLS on all tables
alter table public.profiles enable row level security;
alter table public.social_links enable row level security;
alter table public.projects enable row level security;
alter table public.project_images enable row level security;
alter table public.skills enable row level security;
alter table public.profile_skills enable row level security;
alter table public.certificates enable row level security;
alter table public.achievements enable row level security;
alter table public.experiences enable row level security;
alter table public.profile_views enable row level security;


-- PROFILES
create policy "Public profiles are viewable by everyone" on public.profiles
  for select using (is_public = true or auth.uid() = id);

create policy "Users can insert their own profile" on public.profiles
  for insert with check (auth.uid() = id);

create policy "Users can update own profile" on public.profiles
  for update using (auth.uid() = id);

-- SOCIAL LINKS
create policy "Social links viewable by everyone if profile is public" on public.social_links
  for select using (
    exists (select 1 from public.profiles where id = profile_id and (is_public = true or id = auth.uid()))
  );

create policy "Users can manage their social links" on public.social_links
  for all using (auth.uid() = profile_id);

-- PROJECTS
create policy "Projects viewable by everyone if profile is public" on public.projects
  for select using (
    exists (select 1 from public.profiles where id = profile_id and (is_public = true or id = auth.uid()))
  );

create policy "Users can manage their projects" on public.projects
  for all using (auth.uid() = profile_id);

-- PROJECT IMAGES
create policy "Project images viewable by everyone if profile is public" on public.project_images
  for select using (
    exists (
      select 1 from public.projects p
      join public.profiles pr on pr.id = p.profile_id
      where p.id = project_id and (pr.is_public = true or pr.id = auth.uid())
    )
  );

create policy "Users can manage their project images" on public.project_images
  for all using (
    exists (select 1 from public.projects where id = project_id and profile_id = auth.uid())
  );

-- SKILLS
create policy "Skills are viewable by everyone" on public.skills
  for select using (true);
  
-- Only admins can add/edit skills globally. We will just use the Supabase dashboard for now.

-- PROFILE SKILLS
create policy "Profile skills viewable by everyone if profile is public" on public.profile_skills
  for select using (
    exists (select 1 from public.profiles where id = profile_id and (is_public = true or id = auth.uid()))
  );

create policy "Users can manage their profile skills" on public.profile_skills
  for all using (auth.uid() = profile_id);

-- CERTIFICATES
create policy "Certificates viewable by everyone if profile is public" on public.certificates
  for select using (
    exists (select 1 from public.profiles where id = profile_id and (is_public = true or id = auth.uid()))
  );

create policy "Users can manage their certificates" on public.certificates
  for all using (auth.uid() = profile_id);

-- ACHIEVEMENTS
create policy "Achievements viewable by everyone if profile is public" on public.achievements
  for select using (
    exists (select 1 from public.profiles where id = profile_id and (is_public = true or id = auth.uid()))
  );

create policy "Users can manage their achievements" on public.achievements
  for all using (auth.uid() = profile_id);

-- EXPERIENCES
create policy "Experiences viewable by everyone if profile is public" on public.experiences
  for select using (
    exists (select 1 from public.profiles where id = profile_id and (is_public = true or id = auth.uid()))
  );

create policy "Users can manage their experiences" on public.experiences
  for all using (auth.uid() = profile_id);

-- PROFILE VIEWS
create policy "Users can view their own profile views" on public.profile_views
  for select using (auth.uid() = profile_id);
  
create policy "Anyone can insert a profile view" on public.profile_views
  for insert with check (true);

-- ==========================================
-- STORAGE BUCKETS (Run manually in Dashboard if needed, or via SQL)
-- ==========================================

insert into storage.buckets (id, name, public) values ('avatars', 'avatars', true);
insert into storage.buckets (id, name, public) values ('project-images', 'project-images', true);
insert into storage.buckets (id, name, public) values ('certificates', 'certificates', true);

-- Storage RLS (Avatars)
create policy "Avatar images are publicly accessible." on storage.objects for select using (bucket_id = 'avatars');
create policy "Users can upload their own avatar." on storage.objects for insert with check (bucket_id = 'avatars' and auth.uid() = owner);
create policy "Users can update their own avatar." on storage.objects for update using (bucket_id = 'avatars' and auth.uid() = owner);
create policy "Users can delete their own avatar." on storage.objects for delete using (bucket_id = 'avatars' and auth.uid() = owner);

-- Storage RLS (Project Images)
create policy "Project images are publicly accessible." on storage.objects for select using (bucket_id = 'project-images');
create policy "Users can upload their own project images." on storage.objects for insert with check (bucket_id = 'project-images' and auth.uid() = owner);
create policy "Users can update their own project images." on storage.objects for update using (bucket_id = 'project-images' and auth.uid() = owner);
create policy "Users can delete their own project images." on storage.objects for delete using (bucket_id = 'project-images' and auth.uid() = owner);

-- Storage RLS (Certificates)
create policy "Certificate images are publicly accessible." on storage.objects for select using (bucket_id = 'certificates');
create policy "Users can upload their own certificate images." on storage.objects for insert with check (bucket_id = 'certificates' and auth.uid() = owner);
create policy "Users can update their own certificate images." on storage.objects for update using (bucket_id = 'certificates' and auth.uid() = owner);
create policy "Users can delete their own certificate images." on storage.objects for delete using (bucket_id = 'certificates' and auth.uid() = owner);
