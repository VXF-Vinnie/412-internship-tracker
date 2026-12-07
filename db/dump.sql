--
-- PostgreSQL database dump
--

\restrict zqgGA3eAG2FAUuACpY7N3n04437oeFOtOh2zQOwBYQAHZkqSCJRuZEWQsCIpIvC

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: application; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.application (
    application_id integer NOT NULL,
    application_date date DEFAULT CURRENT_DATE,
    status character varying(30) DEFAULT 'Considering Application'::character varying NOT NULL,
    notes text,
    student_id integer NOT NULL,
    position_id integer NOT NULL,
    contact_id integer,
    CONSTRAINT app_status_options CHECK (((status)::text = ANY ((ARRAY['Considering Application'::character varying, 'Applied'::character varying, 'Interviewing'::character varying, 'Offer'::character varying, 'Rejected'::character varying])::text[])))
);


--
-- Name: application_application_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.application ALTER COLUMN application_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.application_application_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: company; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.company (
    company_id integer NOT NULL,
    name character varying(120) NOT NULL,
    industry character varying(60),
    location character varying(120),
    website character varying(200)
);


--
-- Name: company_company_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.company ALTER COLUMN company_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.company_company_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: contact; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contact (
    contact_id integer NOT NULL,
    name character varying(80) NOT NULL,
    job_title character varying(100),
    email character varying(120),
    phone character varying(25),
    company_id integer NOT NULL,
    student_id integer NOT NULL,
    CONSTRAINT contact_has_phone_or_email CHECK (((phone IS NOT NULL) OR (email IS NOT NULL)))
);


--
-- Name: contact_contact_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.contact ALTER COLUMN contact_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.contact_contact_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: interview; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.interview (
    interview_id integer NOT NULL,
    date_time timestamp without time zone NOT NULL,
    type character varying(40) NOT NULL,
    stage character varying(40),
    notes text,
    application_id integer NOT NULL,
    CONSTRAINT interview_type_options CHECK (((type)::text = ANY ((ARRAY['Virtual'::character varying, 'Phone'::character varying, 'On-site'::character varying])::text[])))
);


--
-- Name: interview_interview_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.interview ALTER COLUMN interview_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.interview_interview_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: position; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."position" (
    position_id integer NOT NULL,
    job_title character varying(120) NOT NULL,
    location character varying(120),
    job_description text,
    application_deadline date,
    company_id integer NOT NULL
);


--
-- Name: position_position_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public."position" ALTER COLUMN position_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.position_position_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: student; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.student (
    student_id integer NOT NULL,
    name character varying(80) NOT NULL,
    email character varying(120) NOT NULL,
    password character varying(255) NOT NULL,
    CONSTRAINT student_email_looks_real CHECK (((email)::text ~~ '%_@_%._%'::text))
);


--
-- Name: student_student_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.student ALTER COLUMN student_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.student_student_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Data for Name: application; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.application (application_id, application_date, status, notes, student_id, position_id, contact_id) FROM stdin;
4	2026-10-12	Considering Application	Preparing resume and cover letter.	2	4	\N
5	2026-10-15	Interviewing	Technical interview scheduled.	3	5	\N
6	2026-10-18	Rejected	Received final decision.	3	1	\N
7	2026-10-20	Applied	Application submitted online.	4	6	\N
8	2026-10-22	Offer	Received internship offer.	4	4	\N
1	2026-10-01	Applied	Application submitted online.	1	1	1
2	2026-10-05	Interviewing	Completed recruiter screening.	1	3	3
3	2026-10-08	Applied	Application submitted through careers page.	2	2	2
\.


--
-- Data for Name: company; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.company (company_id, name, industry, location, website) FROM stdin;
1	Microsoft	Technology	Redmond, WA	https://www.microsoft.com
2	Amazon	Technology	Seattle, WA	https://www.amazon.com
3	Intuit	Financial Technology	Mountain View, CA	https://www.intuit.com
4	Adobe	Software	San Jose, CA	https://www.adobe.com
5	PayPal	Financial Technology	San Jose, CA	https://www.paypal.com
\.


--
-- Data for Name: contact; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.contact (contact_id, name, job_title, email, phone, company_id, student_id) FROM stdin;
1	Emily Chen	Technical Recruiter	emily.chen@microsoft.com	555-0101	1	1
2	Daniel Kim	University Recruiter	daniel.kim@amazon.com	555-0102	2	2
3	Rachel Smith	Recruiter	rachel.smith@intuit.com	555-0103	3	1
4	Michael Brown	University Recruiter	michael.brown@adobe.com	555-0104	4	2
5	Sarah Wilson	Technical Recruiter	sarah.wilson@paypal.com	555-0105	5	3
\.


--
-- Data for Name: interview; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.interview (interview_id, date_time, type, stage, notes, application_id) FROM stdin;
1	2026-11-10 10:00:00	Virtual	Recruiter Screen	Initial recruiter interview.	2
2	2026-11-12 14:30:00	Virtual	Technical	Technical coding interview.	5
3	2026-11-15 09:00:00	Virtual	Technical	Second technical interview.	2
4	2026-11-18 13:00:00	On-site	Final	Final round interview.	5
\.


--
-- Data for Name: position; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public."position" (position_id, job_title, location, job_description, application_deadline, company_id) FROM stdin;
1	Software Engineer Intern	Redmond, WA	Software engineering internship.	2027-01-15	1
2	Software Development Engineer Intern	Seattle, WA	Software development internship.	2027-01-20	2
3	Software Engineer Intern	Mountain View, CA	Software engineering internship.	2027-02-01	3
4	Software Engineer Intern	San Jose, CA	Software engineering internship.	2027-02-10	4
5	Backend Engineer Intern	San Jose, CA	Backend engineering internship.	2027-02-15	5
6	Data Engineer Intern	Seattle, WA	Data engineering internship.	2027-02-20	2
\.


--
-- Data for Name: student; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.student (student_id, name, email, password) FROM stdin;
1	Maya Patel	maya.patel@asu.edu	hashed_password_1
2	Jordan Lee	jordan.lee@asu.edu	hashed_password_2
3	Alex Garcia	alex.garcia@asu.edu	hashed_password_3
4	Sofia Martinez	sofia.martinez@asu.edu	hashed_password_4
\.


--
-- Name: application_application_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.application_application_id_seq', 8, true);


--
-- Name: company_company_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.company_company_id_seq', 5, true);


--
-- Name: contact_contact_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.contact_contact_id_seq', 5, true);


--
-- Name: interview_interview_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.interview_interview_id_seq', 4, true);


--
-- Name: position_position_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.position_position_id_seq', 6, true);


--
-- Name: student_student_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.student_student_id_seq', 4, true);


--
-- Name: application application_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.application
    ADD CONSTRAINT application_pkey PRIMARY KEY (application_id);


--
-- Name: company company_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company
    ADD CONSTRAINT company_pkey PRIMARY KEY (company_id);


--
-- Name: contact contact_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact
    ADD CONSTRAINT contact_pkey PRIMARY KEY (contact_id);


--
-- Name: interview interview_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.interview
    ADD CONSTRAINT interview_pkey PRIMARY KEY (interview_id);


--
-- Name: application one_app_per_position; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.application
    ADD CONSTRAINT one_app_per_position UNIQUE (student_id, position_id);


--
-- Name: position position_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."position"
    ADD CONSTRAINT position_pkey PRIMARY KEY (position_id);


--
-- Name: student student_email_taken; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.student
    ADD CONSTRAINT student_email_taken UNIQUE (email);


--
-- Name: student student_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.student
    ADD CONSTRAINT student_pkey PRIMARY KEY (student_id);


--
-- Name: app_status_lookup; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX app_status_lookup ON public.application USING btree (status);


--
-- Name: position_deadline_lookup; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX position_deadline_lookup ON public."position" USING btree (application_deadline);


--
-- Name: application app_contact; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.application
    ADD CONSTRAINT app_contact FOREIGN KEY (contact_id) REFERENCES public.contact(contact_id) ON DELETE SET NULL;


--
-- Name: application app_for_position; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.application
    ADD CONSTRAINT app_for_position FOREIGN KEY (position_id) REFERENCES public."position"(position_id);


--
-- Name: application app_from_student; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.application
    ADD CONSTRAINT app_from_student FOREIGN KEY (student_id) REFERENCES public.student(student_id) ON DELETE CASCADE;


--
-- Name: contact contact_belongs_to_student; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact
    ADD CONSTRAINT contact_belongs_to_student FOREIGN KEY (student_id) REFERENCES public.student(student_id) ON DELETE CASCADE;


--
-- Name: contact contact_works_at; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact
    ADD CONSTRAINT contact_works_at FOREIGN KEY (company_id) REFERENCES public.company(company_id);


--
-- Name: interview interview_for_app; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.interview
    ADD CONSTRAINT interview_for_app FOREIGN KEY (application_id) REFERENCES public.application(application_id) ON DELETE CASCADE;


--
-- Name: position position_belongs_to_company; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."position"
    ADD CONSTRAINT position_belongs_to_company FOREIGN KEY (company_id) REFERENCES public.company(company_id);


--
-- PostgreSQL database dump complete
--

\unrestrict zqgGA3eAG2FAUuACpY7N3n04437oeFOtOh2zQOwBYQAHZkqSCJRuZEWQsCIpIvC

