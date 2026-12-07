-- CSE 412 Group 6 - Internship Application Tracker
-- Phase 2 DDL plus the Phase 3 changes (contacts per student, contact on application, check constraints).

drop table if exists interview, application, contact, position, company, student cascade;

create table student (
  student_id int generated always as identity primary key,
  name varchar(80) not null,
  email varchar(120) not null,
  password varchar(255) not null,
  constraint student_email_taken unique (email),
  constraint student_email_looks_real check (email like '%_@_%._%'));

create table company (
  company_id int generated always as identity primary key,
  name varchar(120) not null,
  industry varchar(60),
  location varchar(120),
  website varchar(200)
);

create table position(
  position_id int generated always as identity primary key,
  job_title varchar(120) not null,
  location varchar(120),
  job_description text,
  application_deadline date,
  company_id int not null
);

create table application (
  application_id int generated always as identity primary key,
  application_date date default current_date,
  status varchar(30) not null default 'Considering Application',
  notes text,
  student_id int not null,
  position_id int not null,
  contact_id int,
  constraint app_status_options
    check (status in ('Considering Application','Applied','Interviewing','Offer','Rejected')),
  constraint one_app_per_position unique (student_id, position_id)
);

create table interview (
  interview_id int generated always as identity primary key,
  date_time timestamp not null,
  type varchar(40) not null,
  stage varchar(40),
  notes text,
  application_id int not null,
  constraint interview_type_options check (type in ('Virtual', 'Phone', 'On-site')));

create table contact (
  contact_id int generated always as identity primary key,
  name varchar(80) not null,
  job_title varchar(100),
  email varchar(120),
  phone varchar(25),
  company_id int not null,
  student_id int not null,
  constraint contact_has_phone_or_email check (phone is not null or email is not null)
);

alter table position add constraint position_belongs_to_company
  foreign key (company_id) references company(company_id);

alter table application
  add constraint app_from_student foreign key (student_id) references student(student_id) on delete cascade,
  add constraint app_for_position foreign key (position_id) references position(position_id);

alter table interview add constraint interview_for_app
  foreign key (application_id) references application(application_id) on delete cascade;

alter table contact add constraint contact_works_at
  foreign key (company_id) references company(company_id);

alter table contact add constraint contact_belongs_to_student
  foreign key (student_id) references student(student_id) on delete cascade;

alter table application add constraint app_contact
  foreign key (contact_id) references contact(contact_id) on delete set null;

create index app_status_lookup on application(status);
create index position_deadline_lookup on position(application_deadline);
