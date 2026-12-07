-- Phase 3 schema changes. Run once on an existing database:
--   psql -d internship_tracker -f db/migration.sql
-- Fresh installs get these from schema.sql already.

begin;

-- contacts belong to a student
alter table contact add column if not exists student_id int;
update contact c set student_id = coalesce(
  (select min(a.student_id) from application a
     join position p on p.position_id = a.position_id
    where p.company_id = c.company_id),
  (select min(student_id) from student))
where student_id is null;
alter table contact alter column student_id set not null;
alter table contact drop constraint if exists contact_belongs_to_student;
alter table contact add constraint contact_belongs_to_student
  foreign key (student_id) references student(student_id) on delete cascade;

-- a contact needs some way to reach them
alter table contact drop constraint if exists contact_has_phone_or_email;
alter table contact add constraint contact_has_phone_or_email
  check (phone is not null or email is not null);

-- optional contact on an application
alter table application add column if not exists contact_id int;
alter table application drop constraint if exists app_contact;
alter table application add constraint app_contact
  foreign key (contact_id) references contact(contact_id) on delete set null;

-- interview type must match the dropdown
update interview set type = 'On-site' where lower(replace(type, ' ', '-')) in ('on-site', 'onsite', 'in-person');
update interview set type = 'Virtual' where lower(type) = 'virtual';
update interview set type = 'Phone' where lower(type) = 'phone';
alter table interview drop constraint if exists interview_type_options;
alter table interview add constraint interview_type_options
  check (type in ('Virtual', 'Phone', 'On-site'));

commit;
