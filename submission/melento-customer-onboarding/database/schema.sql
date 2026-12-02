\restrict dbmate

-- Dumped from database version 17.12
-- Dumped by pg_dump version 18.4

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
-- Name: application_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.application_events (
    event_id bigint NOT NULL,
    application_id character varying(64) NOT NULL,
    event_type character varying(50) NOT NULL,
    previous_status character varying(30),
    new_status character varying(30),
    actor character varying(100) DEFAULT 'SYSTEM'::character varying NOT NULL,
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE ONLY public.application_events ALTER COLUMN event_id SET (pg_attver=41665152);
ALTER TABLE ONLY public.application_events ALTER COLUMN application_id SET (pg_attver=41665152);
ALTER TABLE ONLY public.application_events ALTER COLUMN event_type SET (pg_attver=41665152);
ALTER TABLE ONLY public.application_events ALTER COLUMN previous_status SET (pg_attver=41665152);
ALTER TABLE ONLY public.application_events ALTER COLUMN new_status SET (pg_attver=41665152);
ALTER TABLE ONLY public.application_events ALTER COLUMN actor SET (pg_attver=41665152);
ALTER TABLE ONLY public.application_events ALTER COLUMN details SET (pg_attver=41665152);
ALTER TABLE ONLY public.application_events ALTER COLUMN created_at SET (pg_attver=41665152);


--
-- Name: application_events_event_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.application_events ALTER COLUMN event_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.application_events_event_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.applications (
    application_id character varying(64) NOT NULL,
    customer_name character varying(150) NOT NULL,
    email character varying(254) NOT NULL,
    mobile character varying(20) NOT NULL,
    customer_type character varying(20) NOT NULL,
    pan_number character varying(10) NOT NULL,
    requested_product character varying(100) NOT NULL,
    documents jsonb DEFAULT '[]'::jsonb NOT NULL,
    missing_documents jsonb DEFAULT '[]'::jsonb NOT NULL,
    high_risk_flag boolean DEFAULT false NOT NULL,
    risk_level character varying(10),
    status character varying(30) DEFAULT 'SUBMITTED'::character varying NOT NULL,
    required_approvals jsonb DEFAULT '[]'::jsonb NOT NULL,
    completed_approvals jsonb DEFAULT '[]'::jsonb NOT NULL,
    current_approver character varying(30),
    decision_reason text,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT applications_completed_approvals_check CHECK ((jsonb_typeof(completed_approvals) = 'array'::text)),
    CONSTRAINT applications_current_approver_check CHECK (((current_approver)::text = ANY ((ARRAY['OPERATIONS_EXECUTIVE'::character varying, 'OPERATIONS_MANAGER'::character varying, 'COMPLIANCE_OFFICER'::character varying])::text[]))),
    CONSTRAINT applications_customer_type_check CHECK (((customer_type)::text = ANY ((ARRAY['INDIVIDUAL'::character varying, 'BUSINESS'::character varying])::text[]))),
    CONSTRAINT applications_documents_check CHECK ((jsonb_typeof(documents) = 'array'::text)),
    CONSTRAINT applications_missing_documents_check CHECK ((jsonb_typeof(missing_documents) = 'array'::text)),
    CONSTRAINT applications_required_approvals_check CHECK ((jsonb_typeof(required_approvals) = 'array'::text)),
    CONSTRAINT applications_risk_level_check CHECK (((risk_level)::text = ANY ((ARRAY['LOW'::character varying, 'MEDIUM'::character varying, 'HIGH'::character varying])::text[]))),
    CONSTRAINT applications_status_check CHECK (((status)::text = ANY ((ARRAY['SUBMITTED'::character varying, 'UNDER_VERIFICATION'::character varying, 'INCOMPLETE'::character varying, 'PENDING_APPROVAL'::character varying, 'SENT_BACK_FOR_CORRECTION'::character varying, 'APPROVED'::character varying, 'REJECTED'::character varying])::text[]))),
    CONSTRAINT applications_version_check CHECK ((version > 0))
);
ALTER TABLE ONLY public.applications ALTER COLUMN application_id SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN customer_name SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN email SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN mobile SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN customer_type SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN pan_number SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN requested_product SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN documents SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN missing_documents SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN high_risk_flag SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN risk_level SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN status SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN required_approvals SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN completed_approvals SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN current_approver SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN decision_reason SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN version SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN created_at SET (pg_attver=41604992);
ALTER TABLE ONLY public.applications ALTER COLUMN updated_at SET (pg_attver=41604992);


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);
ALTER TABLE ONLY public.schema_migrations ALTER COLUMN version SET (pg_attver=41453800);


--
-- Name: application_events application_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.application_events
    ADD CONSTRAINT application_events_pkey PRIMARY KEY (event_id);


--
-- Name: applications applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.applications
    ADD CONSTRAINT applications_pkey PRIMARY KEY (application_id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: idx_application_events_history; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_application_events_history ON public.application_events USING btree (application_id, event_id);


--
-- Name: idx_applications_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_applications_status ON public.applications USING btree (status);


--
-- Name: application_events application_events_application_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.application_events
    ADD CONSTRAINT application_events_application_id_fkey FOREIGN KEY (application_id) REFERENCES public.applications(application_id);


--
-- PostgreSQL database dump complete
--

\unrestrict dbmate


--
-- Dbmate schema migrations
--

INSERT INTO public.schema_migrations (version) VALUES
    ('20261202131213'),
    ('20261202131430');
