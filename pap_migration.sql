CREATE SCHEMA IF NOT EXISTS "pap";

CREATE TABLE pap."User" (
    employee_id bigint NOT NULL,
    auth_user_id uuid,
    name text NOT NULL,
    "position" text,
    location text,
    is_staff boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    is_deleted boolean DEFAULT false,
    unit_id bigint,
    company text
);

CREATE TYPE pap.app_status AS ENUM (
    'draft',
    'in_review',
    'submitted',
    'finalized',
    'archived'
);

CREATE TABLE pap.appraisal (
    appraisal_id bigint NOT NULL,
    employee_id bigint NOT NULL,
    template_id uuid NOT NULL,
    period_id uuid NOT NULL,
    submitted_by_employee boolean DEFAULT false NOT NULL,
    submitted_by_superior boolean DEFAULT false NOT NULL,
    submitted_by_plus1 boolean DEFAULT false NOT NULL,
    total_score numeric(8,3),
    status pap.app_status DEFAULT 'draft'::pap.app_status NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    plan_status text DEFAULT 'draft'::text,
    plan_submitted_at timestamp with time zone,
    plan_reviewed_at timestamp with time zone,
    plan_review_note text,
    plan_reviewed_by integer,
    superior_overall_comment text,
    score_submitted_at timestamp with time zone,
    plusone_status text,
    plusone_note text,
    plusone_decided_at timestamp with time zone,
    scoring_submitted_at timestamp with time zone,
    self_overall_comment text,
    dyn_stage text,
    calibrated_score numeric,
    calibrated_note text,
    calibrated_by bigint,
    calibrated_at timestamp with time zone,
    CONSTRAINT appraisal_plan_status_check CHECK ((plan_status = ANY (ARRAY['draft'::text, 'submitted'::text, 'returned'::text, 'approved'::text])))
);

--
-- TOC entry 396 (class 1259 OID 17514)
-- Name: appraisalresponse; Type: TABLE; Schema: pap; Owner: -
--

CREATE TABLE pap.appraisalresponse (
    response_id uuid DEFAULT gen_random_uuid() NOT NULL,
    appraisal_id bigint NOT NULL,
    subaspect_id uuid NOT NULL,
    score_self numeric(6,3),
    score_superior numeric(6,3),
    score_superior_plus_1 numeric(6,3),
    comment_self text,
    comment_superior text,
    final_score numeric(6,3),
    weighted_final_score numeric(8,3),
    description_self text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone,
    comment_superior_plus_1 text,
    superior_editor_id bigint,
    plusone_editor_id bigint,
    CONSTRAINT ck_score_p1 CHECK (((score_superior_plus_1 IS NULL) OR ((score_superior_plus_1 >= (0)::numeric) AND (score_superior_plus_1 <= (5)::numeric)))),
    CONSTRAINT ck_score_self CHECK (((score_self IS NULL) OR ((score_self >= (0)::numeric) AND (score_self <= (5)::numeric)))),
    CONSTRAINT ck_score_sup CHECK (((score_superior IS NULL) OR ((score_superior >= (0)::numeric) AND (score_superior <= (5)::numeric))))
);

--
-- TOC entry 392 (class 1259 OID 17451)
-- Name: templateaspect; Type: TABLE; Schema: pap; Owner: -
--

CREATE TABLE pap.templateaspect (
    aspect_id uuid DEFAULT gen_random_uuid () NOT NULL,
    template_id uuid NOT NULL,
    name text NOT NULL,
    weight numeric(6, 3) NOT NULL,
    order_index integer DEFAULT 0 NOT NULL,
    custom_item_weight numeric,
    custom_max_items smallint,
    editable_staff boolean DEFAULT false,
    editable_nonstaff boolean DEFAULT false
);

--
-- TOC entry 393 (class 1259 OID 17467)
-- Name: templatesubaspect; Type: TABLE; Schema: pap; Owner: -
--

CREATE TABLE pap.templatesubaspect (
    subaspect_id uuid DEFAULT gen_random_uuid () NOT NULL,
    aspect_id uuid NOT NULL,
    name text NOT NULL,
    weight numeric(6, 3) NOT NULL,
    order_index integer DEFAULT 0 NOT NULL
);

CREATE TYPE pap.admin_user_row AS (
	employee_id bigint,
	unit_id bigint,
	name text,
	username text,
	email text,
	department text,
	"position" text,
	direct_id bigint,
	direct_name text,
	plus_one_id bigint,
	plus_one_name text,
	roles text[]
);

--
-- TOC entry 1444 (class 1247 OID 17329)
-- Name: app_status; Type: TYPE; Schema: pap; Owner: -
--


--
-- TOC entry 1589 (class 1247 OID 117714)
-- Name: appraisal_history_row; Type: TYPE; Schema: pap; Owner: -
--

CREATE TYPE pap.appraisal_history_row AS (
	appraisal_id bigint,
	employee_name text,
	employee_email text,
	employee_position text,
	period_label text,
	year integer,
	dyn_stage text,
	total_score numeric,
	submitted_at timestamp with time zone
);

--
-- TOC entry 1447 (class 1247 OID 17340)
-- Name: approval_status; Type: TYPE; Schema: pap; Owner: -
--

CREATE TYPE pap.approval_status AS ENUM (
    'approved',
    'rejected',
    'revision_requested'
);

--
-- TOC entry 1598 (class 1247 OID 120668)
-- Name: managertaskrow; Type: TYPE; Schema: pap; Owner: -
--

CREATE TYPE pap.managertaskrow AS (
	appraisal_id bigint,
	employee_name text,
	employee_position text,
	period_label text,
	submitted_at timestamp with time zone,
	kind text,
	status text
);

--
-- TOC entry 1450 (class 1247 OID 17348)
-- Name: rater_kind; Type: TYPE; Schema: pap; Owner: -
--

CREATE TYPE pap.rater_kind AS ENUM (
    'self',
    'direct_superior',
    'superior_plus_one'
);

CREATE TABLE pap.reportrel (
    id bigint NOT NULL,
    employee_id bigint NOT NULL,
    direct_superior_id bigint,
    superior_plus1_id bigint,
    valid_from date DEFAULT CURRENT_DATE NOT NULL,
    valid_to date,
    CONSTRAINT no_self_plusone CHECK (
        (
            (superior_plus1_id IS NULL)
            OR (
                employee_id <> superior_plus1_id
            )
        )
    ),
    CONSTRAINT no_self_superior CHECK (
        (
            employee_id <> direct_superior_id
        )
    ),
    CONSTRAINT reportrel_check CHECK (
        (
            (valid_to IS NULL)
            OR (valid_to >= valid_from)
        )
    )
);

CREATE TABLE pap.staffcustomsubaspect (
    dynamic_id uuid DEFAULT gen_random_uuid() NOT NULL,
    appraisal_id bigint NOT NULL,
    aspect_id uuid NOT NULL,
    name text NOT NULL,
    weight numeric(6,3) NOT NULL,
    description text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    score_self numeric,
    comment_self text,
    score_superior numeric,
    comment_superior text,
    scored_at_superior timestamp with time zone,
    score_superior_plus_1 numeric,
    comment_superior_plus_1 text,
    scored_at_superior_plus_1 timestamp with time zone,
    superior_editor_id bigint,
    plusone_editor_id bigint,
    CONSTRAINT scs_weight_chk CHECK (((weight IS NOT NULL) AND (weight >= (0)::numeric)))
);

CREATE TABLE pap.appraisalcomments (
    comment_id uuid DEFAULT gen_random_uuid () NOT NULL,
    appraisal_id bigint NOT NULL,
    by_user bigint NOT NULL,
    role text,
    text text NOT NULL,
    created_at timestamp
    with
        time zone DEFAULT now() NOT NULL
);

CREATE TABLE pap.appraisalperiod (
    period_id uuid DEFAULT gen_random_uuid () NOT NULL,
    year integer NOT NULL,
    is_active boolean DEFAULT false NOT NULL,
    created_at timestamp
    with
        time zone DEFAULT now() NOT NULL,
        is_open boolean DEFAULT false NOT NULL,
        start_at timestamp
    with
        time zone,
        end_at timestamp
    with
        time zone,
        name text,
        plan_edit boolean DEFAULT false,
        staff_template_id uuid,
        nonstaff_template_id uuid,
        period text
);

CREATE TABLE pap.appraisaltemplate (
    template_id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    period_id uuid,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    audience text DEFAULT 'staff'::text NOT NULL,
    created_by bigint,
    edited_by integer,
    edited_at timestamp with time zone,
    CONSTRAINT appraisaltemplate_audience_check CHECK ((audience = ANY (ARRAY['staff'::text, 'nonstaff'::text])))
);

CREATE TABLE pap.approvals (
    approval_id uuid DEFAULT gen_random_uuid () NOT NULL,
    appraisal_id bigint NOT NULL,
    approved_by bigint NOT NULL,
    approved_role text,
    status pap.approval_status NOT NULL,
    note text,
    approved_at timestamp
    with
        time zone DEFAULT now() NOT NULL
);

CREATE TABLE pap.dyn_guard_catalog (
    guard_code text NOT NULL,
    label text NOT NULL,
    description text
);

CREATE TABLE pap.dyn_role (
    role_code text NOT NULL,
    role_name text NOT NULL,
    description text
);

CREATE TABLE pap.dyn_workflow_actor (
    stage_code text NOT NULL,
    role_code text NOT NULL,
    can_edit boolean DEFAULT false,
    can_view boolean DEFAULT true,
    can_submit boolean,
    can_calibrate boolean DEFAULT false
);

CREATE TABLE pap.dyn_workflow_audit (
    audit_id bigint NOT NULL,
    appraisal_id bigint NOT NULL,
    from_stage text,
    to_stage text,
    note text,
    acted_by uuid DEFAULT auth.uid (),
    acted_at timestamp
    with
        time zone DEFAULT now()
);

CREATE TABLE pap.dyn_workflow_binding (
    binding_id bigint NOT NULL,
    period_id uuid NOT NULL,
    first_stage text NOT NULL
);

CREATE TABLE pap.dyn_workflow_edge (
    from_stage text NOT NULL,
    to_stage text NOT NULL,
    guard_code text,
    priority smallint DEFAULT 100,
    edge_id bigint NOT NULL
);

CREATE TABLE pap.dyn_workflow_stage (
    stage_code text NOT NULL,
    label text NOT NULL,
    is_terminal boolean DEFAULT false
);

CREATE TABLE pap.nonstaffrecord (
    record_id uuid DEFAULT gen_random_uuid () NOT NULL,
    employee_id bigint NOT NULL,
    appraisal_id bigint NOT NULL,
    absence_days integer DEFAULT 0 NOT NULL,
    sick_days integer DEFAULT 0 NOT NULL,
    warning_1 boolean DEFAULT false NOT NULL,
    warning_2 boolean DEFAULT false NOT NULL,
    warning_3 boolean DEFAULT false NOT NULL,
    blockade boolean DEFAULT false NOT NULL,
    created_by bigint,
    created_at timestamp
    with
        time zone DEFAULT now() NOT NULL,
        updated_at timestamp
    with
        time zone DEFAULT now()
);

CREATE TABLE pap.organizational_unit (
    unit_id bigint NOT NULL,
    name text NOT NULL,
    unit_type text NOT NULL,
    parent_unit_id bigint
);

CREATE TABLE pap.plusone_decision (
    decision_id bigint NOT NULL,
    appraisal_id bigint NOT NULL,
    decided_by uuid DEFAULT auth.uid() NOT NULL,
    decision text NOT NULL,
    comment text,
    decided_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT plusone_decision_decision_check CHECK ((decision = ANY (ARRAY['approve'::text, 'request_changes'::text])))
);

CREATE TABLE pap.roleassignment (
    id bigint NOT NULL,
    employee_id bigint NOT NULL,
    role text NOT NULL,
    assigned_at timestamp
    with
        time zone DEFAULT now() NOT NULL
);

CREATE TABLE pap.unit_manager (
    unit_id bigint NOT NULL,
    employee_id bigint NOT NULL,
    management_role text
);

CREATE FUNCTION pap.current_employee_id() RETURNS bigint
    LANGUAGE sql STABLE
    SET search_path TO 'pap'
    AS $$
  SELECT employee_id FROM "User" WHERE auth_user_id = auth.uid()
$$;

CREATE TABLE pap.year_template (
    year integer NOT NULL,
    staff_template_id uuid,
    nonstaff_template_id uuid,
    created_at timestamp
    with
        time zone DEFAULT now() NOT NULL,
        created_by bigint DEFAULT pap.current_employee_id ()
);

CREATE FUNCTION pap._ap_mark_plan_edit() RETURNS trigger
    LANGUAGE plpgsql
    AS $$begin
  -- normalize plan_edit & enum period berdasarkan nama
  new.plan_edit := position('early' in lower(coalesce(new.name, ''))) > 0 or coalesce(new.plan_edit,false);

if new.plan_edit then
-- hanya nilai enum yang valid
new.period := 'early-year';

else
-- periode fleksibel lain tidak perlu enum khusus
new.period := null;

end if;

return new;

end $$;

--
-- TOC entry 507 (class 1255 OID 17688)
-- Name: admin_assign_role(bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_assign_role(p_employee bigint, p_role text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$BEGIN
  IF NOT has_role('admin') THEN
    RAISE EXCEPTION 'Forbidden';

END IF;

IF p_role NOT IN(
    'admin',
    'staff',
    'nonstaff',
    'direct_superior',
    'superior_plus_one'
) THEN RAISE EXCEPTION 'Invalid role %',
p_role;

END IF;

INSERT INTO
    roleassignment (employee_id, role)
VALUES (p_employee, p_role) ON CONFLICT (employee_id, role) DO NOTHING;

END;

$$;

--
-- TOC entry 525 (class 1255 OID 49032)
-- Name: admin_delete_period(uuid); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_delete_period(p_period_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
begin
  delete from pap.score where period_id = p_period_id;

  delete from pap.plan_item
  using pap.plan p
  where plan_item.plan_id = p.plan_id
    and p.period_id = p_period_id;

  delete from pap.plan where period_id = p_period_id;

  if to_regclass('pap.appraisal') is not null then
    delete from pap.appraisal where period_id = p_period_id;
  end if;

  delete from pap.appraisalperiod where period_id = p_period_id;
end $$;

--
-- TOC entry 622 (class 1255 OID 97866)
-- Name: admin_delete_user(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_delete_user(p_employee_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$begin
  if not has_role('admin') then
    raise exception 'Forbidden';

end if;

update pap."User"
     set is_deleted = true
   where employee_id = p_employee_id;

delete from pap.roleassignment where employee_id = p_employee_id;
--  hapus hubungan reportrel
update pap.reportrel
set
    valid_to = now()
where
    employee_id = p_employee_id
    and valid_to is null;

end;

$$;

--
-- TOC entry 522 (class 1255 OID 149638)
-- Name: admin_get_disciplinary_report(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_my_roles() RETURNS TABLE(role_code text)
    LANGUAGE sql SECURITY DEFINER
    AS $$

  SELECT ra.role AS role_code
  FROM pap.roleassignment ra
  JOIN pap."User" u ON u.employee_id = ra.employee_id
  WHERE u.auth_user_id = auth.uid();
$$;

CREATE FUNCTION pap.admin_get_disciplinary_report() RETURNS TABLE(record_id uuid, employee_id bigint, appraisal_id bigint, absence_days integer, sick_days integer, warning_1 boolean, warning_2 boolean, warning_3 boolean, blockade boolean, created_at timestamp with time zone, employee_name text, employee_email text, employee_position text, department_name text, period_name text, company text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
DECLARE
  v_is_admin boolean;
  v_is_admin_dept boolean;
  v_my_unit_id bigint;
BEGIN
  -- Cek Role
  SELECT
    EXISTS (SELECT 1 FROM pap.dyn_my_roles() r WHERE r.role_code = 'admin'),
    EXISTS (SELECT 1 FROM pap.dyn_my_roles() r WHERE r.role_code = 'admin_dept')
  INTO v_is_admin, v_is_admin_dept;

  IF NOT (v_is_admin OR v_is_admin_dept) THEN
    RAISE EXCEPTION 'Forbidden: Access denied';
  END IF;

  --  Ambil Unit ID jika Admin Dept
  IF v_is_admin_dept THEN
    SELECT u.unit_id INTO v_my_unit_id
    FROM pap."User" u
    WHERE u.employee_id = current_employee_id();
  END IF;

  RETURN QUERY
  SELECT
    nsr.record_id,
    nsr.employee_id,
    nsr.appraisal_id,
    nsr.absence_days,
    nsr.sick_days,
    nsr.warning_1,
    nsr.warning_2,
    nsr.warning_3,
    nsr.blockade,
    nsr.created_at,
    COALESCE(u.name, au.email, 'Unknown')::text AS employee_name,
    COALESCE(au.email, '')::text                AS employee_email,
    COALESCE(u.position, '')::text              AS employee_position,
    COALESCE(ou.name, '')::text                 AS department_name,
    COALESCE(ap.name, ap.period)::text          AS period_name,
    COALESCE(u.company, '')::text               AS company
  FROM pap.nonstaffrecord nsr
  JOIN pap."User" u ON u.employee_id = nsr.employee_id
  LEFT JOIN auth.users au ON au.id = u.auth_user_id
  LEFT JOIN pap.organizational_unit ou ON ou.unit_id = u.unit_id
  JOIN pap.appraisal a ON a.appraisal_id = nsr.appraisal_id
  JOIN pap.appraisalperiod ap ON ap.period_id = a.period_id
  WHERE
    v_is_admin -- Admin: Lihat Semua
    OR (
      v_is_admin_dept AND u.unit_id = v_my_unit_id -- Admin Dept: Filter Unit
    )
  ORDER BY nsr.created_at DESC;
END;
$$;

--
-- TOC entry 642 (class 1255 OID 76596)
-- Name: admin_get_user_supervisors_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_get_user_supervisors_rr(p_employee_id bigint) RETURNS TABLE(direct_id bigint, plus1_id bigint)
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
  select r.direct_superior_id, r.superior_plus1_id
  from pap.reportrel r
  where r.employee_id = p_employee_id and r.valid_to is null
  limit 1;
$$;

--
-- TOC entry 584 (class 1255 OID 149573)
-- Name: admin_import_disciplinary(jsonb); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_import_disciplinary(p_data jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  item jsonb;
  v_email text;
  v_period_key text;
  v_company_csv text;
  v_company_db text;
  v_emp_id bigint;
  v_emp_unit_id bigint;
  v_app_id bigint;
  v_success_count int := 0;
  v_fail_count int := 0;
  v_errors text[] := ARRAY[]::text[];
  v_is_admin boolean;
  v_is_admin_dept boolean;
  v_my_unit_id bigint;
BEGIN
  -- Cek Permission
  SELECT
    EXISTS (SELECT 1 FROM pap.dyn_my_roles() r WHERE r.role_code = 'admin'),
    EXISTS (SELECT 1 FROM pap.dyn_my_roles() r WHERE r.role_code = 'admin_dept')
  INTO v_is_admin, v_is_admin_dept;

  IF NOT (v_is_admin OR v_is_admin_dept) THEN
     RAISE EXCEPTION 'Forbidden';
  END IF;

  IF v_is_admin_dept THEN
    SELECT u.unit_id INTO v_my_unit_id FROM pap."User" u WHERE u.employee_id = current_employee_id();
  END IF;

  FOR item IN SELECT * FROM jsonb_array_elements(p_data)
  LOOP
    BEGIN
      v_email := trim(both ' ' from (item->>'email'));
      v_period_key := trim(both ' ' from (item->>'period'));
      v_company_csv := trim(both ' ' from (item->>'company')); -- Ambil & Trim CSV

      IF v_email IS NULL OR v_email = '' THEN RAISE EXCEPTION 'Email is empty'; END IF;

      --  Cari Employee & Company DB
      SELECT u.employee_id, u.unit_id, u.company INTO v_emp_id, v_emp_unit_id, v_company_db
      FROM pap."User" u
      JOIN auth.users au ON au.id = u.auth_user_id
      WHERE lower(au.email) = lower(v_email)
      LIMIT 1;

      IF v_emp_id IS NULL THEN
        RAISE EXCEPTION 'User not found: %', v_email;
      END IF;

      --  VALIDASI COMPANY (Dengan TRIM & Case Insensitive)
      IF v_company_csv IS NOT NULL AND v_company_csv <> '' THEN
        -- Jika DB kosong, Auto-Fill dari CSV
        IF v_company_db IS NULL OR trim(v_company_db) = '' THEN
           UPDATE pap."User" SET company = v_company_csv WHERE employee_id = v_emp_id;

        -- Jika DB ada isinya, Cek Kesamaan
        ELSIF lower(trim(v_company_db)) <> lower(trim(v_company_csv)) THEN
           RAISE EXCEPTION 'Company Mismatch for %. DB: "[%]", CSV: "[%]"', v_email, v_company_db, v_company_csv;
        END IF;
      ELSE
         -- Jika CSV kosong company-nya, tolak (Sesuai request harus memuat company)
         RAISE EXCEPTION 'Company column is required in CSV for %', v_email;
      END IF;

      --  Validasi Unit (Admin Dept)
      IF v_is_admin_dept AND (v_emp_unit_id IS DISTINCT FROM v_my_unit_id) THEN
         RAISE EXCEPTION 'User % is outside your department.', v_email;
      END IF;

      -- Cari Appraisal ID
      SELECT a.appraisal_id INTO v_app_id
      FROM pap.appraisal a
      JOIN pap.appraisalperiod p ON p.period_id = a.period_id
      WHERE a.employee_id = v_emp_id
        AND (
            ( (v_period_key IS NULL OR v_period_key = '') AND p.year = EXTRACT(YEAR FROM CURRENT_DATE)::int )
            OR
            ( v_period_key IS NOT NULL AND v_period_key <> '' AND p.name ILIKE '%' || v_period_key || '%' )
        )
      ORDER BY p.start_at DESC
      LIMIT 1;

      IF v_app_id IS NULL THEN
        RAISE EXCEPTION 'No active appraisal found for % (Period: %)', v_email, COALESCE(v_period_key, 'Current');
      END IF;

      --  Upsert Data
      INSERT INTO pap.nonstaffrecord (
        employee_id, appraisal_id, absence_days, sick_days,
        warning_1, warning_2, warning_3, blockade, created_at, updated_at
      ) VALUES (
        v_emp_id, v_app_id,
        COALESCE((item->>'absence')::int, 0),
        COALESCE((item->>'sick')::int, 0),
        COALESCE((item->>'w1')::boolean, false),
        COALESCE((item->>'w2')::boolean, false),
        COALESCE((item->>'w3')::boolean, false),
        COALESCE((item->>'blockade')::boolean, false),
        now(), now()
      )
      ON CONFLICT (appraisal_id) DO UPDATE SET
        absence_days = EXCLUDED.absence_days,
        sick_days    = EXCLUDED.sick_days,
        warning_1    = EXCLUDED.warning_1,
        warning_2    = EXCLUDED.warning_2,
        warning_3    = EXCLUDED.warning_3,
        blockade     = EXCLUDED.blockade,
        updated_at   = now();

      v_success_count := v_success_count + 1;

    EXCEPTION WHEN OTHERS THEN
      v_fail_count := v_fail_count + 1;
      v_errors := array_append(v_errors, SQLERRM);
    END;
  END LOOP;

  RETURN jsonb_build_object('success', v_success_count, 'failed', v_fail_count, 'errors', v_errors);
END;
$$;

--
-- TOC entry 591 (class 1255 OID 76534)
-- Name: admin_list_supervisors_rr(text, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_list_supervisors_rr(p_kind text, p_q text DEFAULT NULL::text) RETURNS TABLE(employee_id bigint, name text, email text)
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$with cand as (
  select
      u.employee_id,
      coalesce(nullif(u.name,''),
               au.raw_user_meta_data->>'display_name',
               au.email) as name,
      au.email
  from pap."User" u
  join pap.roleassignment ra
    on ra.employee_id = u.employee_id
  join auth.users au
    on au.id = u.auth_user_id
  where case lower(p_kind)
          when 'direct'   then ra.role = 'direct_superior'
          when 'plus_one' then ra.role = 'superior_plus_one'
          else false
        end

)
select c.employee_id, c.name, c.email
from cand c
where p_q is null
   or c.name  ilike '%'||p_q||'%'
   or c.email ilike '%'||p_q||'%'
order by c.name, c.email;

$$;

--
-- TOC entry 653 (class 1255 OID 149616)
-- Name: admin_list_users_rr(text, text, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_list_users_rr(p_q text DEFAULT ''::text, p_dept text DEFAULT ''::text, p_role text DEFAULT ''::text) RETURNS TABLE(employee_id bigint, unit_id bigint, name text, username text, email text, department text, "position" text, company text, direct_id bigint, direct_name text, plus_one_id bigint, plus_one_name text, roles text[], is_deleted boolean)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  RETURN QUERY
  WITH base AS (
    SELECT
      u.employee_id,
      u.unit_id,
      COALESCE(NULLIF(u.name,''), au.raw_user_meta_data->>'display_name', au.email)::text AS name,
      au.email::text AS username,
      au.email::text AS email,
      ou.name::text  AS department,
      u.position::text AS "position",
      u.company::text AS "company",

      -- Superior Info
      r.direct_superior_id AS direct_id,
      ds.name::text        AS direct_name,
      r.superior_plus1_id  AS plus_one_id,
      ps.name::text        AS plus_one_name,

      -- Aggregasi Roles
      COALESCE(
        (SELECT array_agg(ra.role ORDER BY ra.role)
         FROM pap.roleassignment ra
         WHERE ra.employee_id = u.employee_id),
        ARRAY[]::text[]
      ) AS roles,

      COALESCE(u.is_deleted, false) AS is_deleted
    FROM pap."User" u
    JOIN auth.users au ON au.id = u.auth_user_id
    LEFT JOIN pap.organizational_unit ou ON ou.unit_id = u.unit_id
    LEFT JOIN pap.reportrel r ON r.employee_id = u.employee_id AND r.valid_to IS NULL
    LEFT JOIN pap."User" ds ON ds.employee_id = r.direct_superior_id
    LEFT JOIN pap."User" ps ON ps.employee_id = r.superior_plus1_id
  )
  SELECT
    b.employee_id,
    b.unit_id,
    b.name,
    b.username,
    b.email,
    b.department,
    b."position",
    b."company",
    b.direct_id,
    b.direct_name,
    b.plus_one_id,
    b.plus_one_name,
    b.roles,
    b.is_deleted
  FROM base b
  WHERE NOT b.is_deleted
    AND (COALESCE(p_q,'') = '' OR b.name ILIKE '%'||p_q||'%' OR b.email ILIKE '%'||p_q||'%')
    AND (COALESCE(p_dept,'') = '' OR b.department = p_dept)
    AND (COALESCE(p_role,'') = '' OR b.roles @> ARRAY[p_role])
  ORDER BY lower(b.name);
END;
$$;

--
-- TOC entry 542 (class 1255 OID 17689)
-- Name: admin_revoke_role(bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_revoke_role(p_employee bigint, p_role text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$BEGIN
  IF NOT has_role('admin') THEN
    RAISE EXCEPTION 'Forbidden';

END IF;

DELETE FROM RoleAssignment
WHERE
    employee_id = p_employee
    AND role = p_role;

END;

$$;

--
-- TOC entry 630 (class 1255 OID 135734)
-- Name: admin_scoring_appraisal_options_rr(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_scoring_appraisal_options_rr() RETURNS TABLE(appraisal_id bigint, employee_name text, period_label text, employee_id bigint)
    LANGUAGE sql SECURITY DEFINER
    AS $$
  SELECT
    a.appraisal_id,
    COALESCE(u.name, au.email, 'Unknown') AS employee_name,
    p.name AS period_label,
    a.employee_id
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u          ON u.employee_id = a.employee_id
  LEFT JOIN auth.users au       ON au.id = u.auth_user_id
  WHERE
    a.dyn_stage <> 'plan_draft'
    AND a.dyn_stage <> 'COMPLETED'
    AND (p.plan_edit IS NOT TRUE OR p.plan_edit IS NULL)
  ORDER BY
    p.start_at DESC, employee_name;
$$;

--
-- TOC entry 467 (class 1255 OID 36290)
-- Name: admin_set_period_dates(uuid, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_set_period_dates(p_period_id uuid, p_start_at timestamp with time zone, p_end_at timestamp with time zone) RETURNS void
    LANGUAGE sql SECURITY DEFINER
    AS $$
  UPDATE pap.appraisalperiod
  SET start_at = p_start_at, end_at = p_end_at
  WHERE period_id = p_period_id;
$$;

--
-- TOC entry 663 (class 1255 OID 52432)
-- Name: admin_set_plan_edit(uuid, boolean); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_has_role(p_role text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    AS $$
  select exists (
    select 1 from pap.dyn_my_roles() r where r = p_role
  );
$$;

CREATE FUNCTION pap.admin_set_plan_edit(p_period_id uuid, p_enable boolean) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_year int;
  v_has_editable boolean := false;
BEGIN
  -- Cek Admin
  IF NOT pap.dyn_has_role('admin') THEN
    RAISE EXCEPTION 'Forbidden';
  END IF;
  -- Ambil Tahun
  SELECT year INTO v_year FROM pap.appraisalperiod WHERE period_id = p_period_id;
  -- VALIDASI TEMPLATE (Hanya saat menyalakan/TRUE)
  IF p_enable THEN
    SELECT EXISTS (
      SELECT 1
      FROM pap.year_template yt
      LEFT JOIN pap.templateaspect tas ON tas.template_id = yt.staff_template_id AND tas.editable_staff = true
      LEFT JOIN pap.templateaspect tan ON tan.template_id = yt.nonstaff_template_id AND tan.editable_nonstaff = true
      WHERE yt.year = v_year
        AND (tas.aspect_id IS NOT NULL OR tan.aspect_id IS NOT NULL)
    ) INTO v_has_editable;
    IF NOT v_has_editable THEN
      RAISE EXCEPTION 'Template tahun % belum memiliki aspek custom (editable). Tambahkan aspek editable di Template Builder dulu.', v_year;
    END IF;
  END IF;
  -- Update
  UPDATE pap.appraisalperiod
  SET plan_edit = p_enable
  WHERE period_id = p_period_id;
END;
$$;

--
-- TOC entry 530 (class 1255 OID 73330)
-- Name: admin_set_superiors_rr(bigint, bigint, bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_set_superiors_rr(p_employee_id bigint, p_direct_id bigint DEFAULT NULL::bigint, p_plus1_id bigint DEFAULT NULL::bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
begin
  -- hanya admin
  if not has_role('admin') then
    raise exception 'forbidden';
  end if;

  -- tutup baris aktif (jika ada)
  update pap.reportrel
  set valid_to = current_date - 1
  where employee_id = p_employee_id
    and valid_to is null;

  -- buat baris aktif baru
  insert into pap.reportrel(employee_id, direct_superior_id, superior_plus1_id, valid_from, valid_to)
  values (p_employee_id, p_direct_id, p_plus1_id, current_date, null);
end;
$$;

--
-- TOC entry 499 (class 1255 OID 46668)
-- Name: admin_toggle_period(uuid, boolean); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_toggle_period(p_period_id uuid, p_open boolean) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
begin
  update pap.appraisalperiod
  set is_open = p_open
  where period_id = p_period_id;
end;
$$;

--
-- TOC entry 511 (class 1255 OID 143328)
-- Name: admin_update_calibration(bigint, numeric, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_stage_access(p_appraisal_id bigint, p_stage text) RETURNS TABLE(can_view boolean, can_edit boolean, can_submit boolean, can_calibrate boolean)
    LANGUAGE sql
    AS $$
  WITH my_roles AS (
    SELECT r.role_code
    FROM pap.dyn_my_roles() AS r
  ),
  agg AS (
    SELECT
      coalesce(bool_or(w.can_view),   false) AS can_view_raw,
      coalesce(bool_or(w.can_edit),   false) AS can_edit_raw,
      coalesce(bool_or(w.can_submit), false) as can_submit_raw,
      coalesce(bool_or(w.can_calibrate), false) as can_calibrate_raw
    FROM pap.dyn_workflow_actor w
    WHERE w.stage_code = p_stage
      AND w.role_code IN (SELECT role_code FROM my_roles)
  )
  -- Mengembalikan permission murni dari Actor Matrix
  SELECT
    coalesce((select can_view_raw   from agg), false) as can_view,
    coalesce((select can_edit_raw   from agg), false) as can_edit,
    coalesce((select can_submit_raw from agg), false) as can_submit,
    coalesce((select can_calibrate_raw from agg), false) as can_calibrate;
$$;


CREATE FUNCTION pap.dyn_ensure_current_stage(p_appraisal_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
declare
  v_stage   text;
  v_period  uuid;
  v_first   text;
begin
  select a.dyn_stage, a.period_id into v_stage, v_period
  from pap.appraisal a
  where a.appraisal_id = p_appraisal_id;

  if v_stage is not null then
    return v_stage;
  end if;

  select b.first_stage into v_first
  from pap.dyn_workflow_binding b
  where b.period_id = v_period;

  -- tidak ada binding → biarkan NULL, jangan error
  if v_first is null then
    return null;
  end if;

  update pap.appraisal
  set dyn_stage = v_first
  where appraisal_id = p_appraisal_id;

  return v_first;
end;
$$;

CREATE FUNCTION pap.dyn_stage_access(p_appraisal_id bigint) RETURNS TABLE(can_view boolean, can_edit boolean, can_submit boolean, can_calibrate boolean)
    LANGUAGE sql
    AS $$
  -- Cari tahu stage saat ini, lalu panggil fungsi utama di atas
  SELECT * FROM pap.dyn_stage_access(
    p_appraisal_id,
    pap.dyn_ensure_current_stage(p_appraisal_id)
  );
$$;

CREATE FUNCTION pap.admin_update_calibration(p_appraisal_id bigint, p_score numeric, p_note text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
DECLARE
  v_final_score numeric;
  v_current_total numeric;
BEGIN
  --  Cek Izin
  IF NOT EXISTS (
    SELECT 1 FROM pap.dyn_stage_access(p_appraisal_id) WHERE can_calibrate = true
  ) THEN
    RAISE EXCEPTION 'Forbidden: You do not have permission to calibrate.';
  END IF;
  -- Jika input kosong, pakai Total Score
  IF p_score IS NULL THEN
    -- Ambil total score saat ini dari database
    SELECT total_score INTO v_current_total
    FROM pap.appraisal
    WHERE appraisal_id = p_appraisal_id;
    -- Set final score jadi total score
    v_final_score := v_current_total;
  ELSE
    -- Jika diisi, pakai nilai input
    v_final_score := p_score;
  END IF;
  --  Lakukan Update
  UPDATE pap.appraisal
  SET
    calibrated_score = v_final_score,
    calibrated_note  = p_note,
    calibrated_by    = current_employee_id(),
    calibrated_at    = now(),
    updated_at       = now()
  WHERE appraisal_id = p_appraisal_id;
END;
$$;

--
-- TOC entry 495 (class 1255 OID 121152)
-- Name: admin_update_user_profile_rr(bigint, bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_update_user_profile_rr(p_employee_id bigint, p_unit_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  --  Pastikan hanya admin yang bisa menjalankan ini
  IF NOT has_role('admin') THEN
    RAISE EXCEPTION 'Forbidden: Admin access required';
  END IF;

  UPDATE pap."User"
  SET
    unit_id = p_unit_id, -- Hanya update unit_id
    updated_at = now()
  WHERE
    employee_id = p_employee_id;
END;
$$;

--
-- TOC entry 687 (class 1255 OID 121006)
-- Name: admin_update_user_profile_rr(bigint, text, bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_update_user_profile_rr(p_employee_id bigint, p_position text, p_unit_id bigint) RETURNS void
    LANGUAGE sql SECURITY DEFINER
    AS $$
  UPDATE pap."User"
  SET
    "position" = p_position,
    unit_id = p_unit_id,
    updated_at = now()
  WHERE employee_id = p_employee_id;
$$;

--
-- TOC entry 454 (class 1255 OID 149914)
-- Name: admin_upsert_nonstaff_record(uuid, bigint, bigint, integer, integer, boolean, boolean, boolean, boolean); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_upsert_nonstaff_record(p_record_id uuid, p_employee_id bigint, p_appraisal_id bigint, p_absence_days integer, p_sick_days integer, p_warning_1 boolean, p_warning_2 boolean, p_warning_3 boolean, p_blockade boolean) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
DECLARE
  v_is_admin boolean;
  v_is_admin_dept boolean;
  v_my_unit_id bigint;
  v_target_unit_id bigint;
BEGIN
  --  Cek Role
  SELECT
    EXISTS (SELECT 1 FROM pap.dyn_my_roles() r WHERE r.role_code = 'admin'),
    EXISTS (SELECT 1 FROM pap.dyn_my_roles() r WHERE r.role_code = 'admin_dept')
  INTO v_is_admin, v_is_admin_dept;

  IF NOT (v_is_admin OR v_is_admin_dept) THEN
    RAISE EXCEPTION 'Forbidden: Access denied.';
  END IF;
  --  Validasi Admin Dept (Hanya boleh edit unit sendiri)
  IF v_is_admin_dept THEN
    SELECT unit_id INTO v_my_unit_id FROM pap."User" WHERE employee_id = current_employee_id();
    SELECT unit_id INTO v_target_unit_id FROM pap."User" WHERE employee_id = p_employee_id;

    IF v_my_unit_id IS DISTINCT FROM v_target_unit_id THEN
      RAISE EXCEPTION 'Forbidden: You can only edit records for your own department.';
    END IF;
  END IF;

  --  Upsert Logic
  IF p_record_id IS NULL THEN
    -- (UUID biasanya digenerate otomatis oleh gen_random_uuid() di default value tabel)
    INSERT INTO pap.nonstaffrecord (
      employee_id, appraisal_id, absence_days, sick_days,
      warning_1, warning_2, warning_3, blockade,
      created_at, updated_at
    ) VALUES (
      p_employee_id, p_appraisal_id,
      COALESCE(p_absence_days, 0), COALESCE(p_sick_days, 0),
      COALESCE(p_warning_1, false), COALESCE(p_warning_2, false),
      COALESCE(p_warning_3, false), COALESCE(p_blockade, false),
      now(), now()
    )
    ON CONFLICT (appraisal_id) DO UPDATE SET
      absence_days = EXCLUDED.absence_days,
      sick_days    = EXCLUDED.sick_days,
      warning_1    = EXCLUDED.warning_1,
      warning_2    = EXCLUDED.warning_2,
      warning_3    = EXCLUDED.warning_3,
      blockade     = EXCLUDED.blockade,
      updated_at   = now();
  ELSE
    -- UPDATE (Berdasarkan UUID)
    UPDATE pap.nonstaffrecord
    SET
      employee_id  = p_employee_id,
      appraisal_id = p_appraisal_id,
      absence_days = p_absence_days,
      sick_days    = p_sick_days,
      warning_1    = p_warning_1,
      warning_2    = p_warning_2,
      warning_3    = p_warning_3,
      blockade     = p_blockade,
      updated_at   = now()
    WHERE record_id = p_record_id;
  END IF;

END;
$$;

--
-- TOC entry 536 (class 1255 OID 76618)
-- Name: admin_upsert_reportrel_rr(bigint, bigint, bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_upsert_reportrel_rr(p_employee_id bigint, p_direct_id bigint, p_plus1_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
begin
  -- tutup baris aktif jika berubah
  update pap.reportrel
     set valid_to = current_date - 1
   where employee_id = p_employee_id
     and valid_to is null
     and (direct_superior_id is distinct from p_direct_id
       or superior_plus1_id is distinct from p_plus1_id);

  -- buka baris aktif baru jika kombinasi baru
  insert into pap.reportrel(employee_id, direct_superior_id, superior_plus1_id, valid_from)
  select p_employee_id, p_direct_id, p_plus1_id, current_date
  where not exists (
    select 1 from pap.reportrel
     where employee_id = p_employee_id
       and valid_to is null
       and direct_superior_id is not distinct from p_direct_id
       and superior_plus1_id  is not distinct from p_plus1_id
  );
end;
$$;

--
-- TOC entry 636 (class 1255 OID 149682)
-- Name: admin_user_options_for_disciplinary_rr(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_user_options_for_disciplinary_rr() RETURNS TABLE(employee_id bigint, name text, email text, company text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
DECLARE
  v_is_admin boolean;
  v_is_admin_dept boolean;
  v_my_unit_id bigint;
BEGIN
  --  Cek Role
  SELECT
    EXISTS (SELECT 1 FROM pap.dyn_my_roles() r WHERE r.role_code = 'admin'),
    EXISTS (SELECT 1 FROM pap.dyn_my_roles() r WHERE r.role_code = 'admin_dept')
  INTO v_is_admin, v_is_admin_dept;

  -- Ambil Unit ID User yang Login (Jika Admin Dept)
  IF v_is_admin_dept THEN
    SELECT u.unit_id INTO v_my_unit_id
    FROM pap."User" u
    WHERE u.employee_id = current_employee_id();
  END IF;

  --  Query Utama (Digabung menjadi satu agar lebih rapi)
  RETURN QUERY
  SELECT
    u.employee_id,
    -- Prioritas Nama: Profile Name > Metadata Display Name > Email
    COALESCE(NULLIF(u.name,''), au.raw_user_meta_data->>'display_name', au.email)::text AS name,
    au.email::text,
    COALESCE(u.company, '')::text AS company
  FROM pap."User" u
  JOIN auth.users au ON au.id = u.auth_user_id
  WHERE u.is_deleted IS NOT TRUE
    AND (
      v_is_admin -- Admin Global: Lihat Semua
      OR
      (v_is_admin_dept AND u.unit_id = v_my_unit_id) -- Admin Dept: Hanya lihat unit sendiri
    )
  ORDER BY 2;
END;
$$;

--
-- TOC entry 623 (class 1255 OID 121004)
-- Name: admin_user_options_rr(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.admin_user_options_rr() RETURNS TABLE(employee_id bigint, name text, email text)
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'pap', 'extensions'
    AS $$SELECT u.employee_id,
         COALESCE(NULLIF(u.name,''), au.raw_user_meta_data->>'display_name', au.email, 'Unknown') AS name,
         COALESCE(au.email, 'No Email') as email
  FROM pap."User" u
  LEFT JOIN auth.users au ON au.id = u.auth_user_id
  WHERE u.is_deleted IS NOT TRUE
  ORDER BY lower(u.name);$$;
;
;
;
;
;
;
;
;
;
;
;

--
-- TOC entry 635 (class 1255 OID 36320)
-- Name: app_template_set_created_by(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.app_template_set_created_by() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  IF NEW.created_by IS NULL THEN
    SELECT u.employee_id
      INTO NEW.created_by
    FROM pap."User" u
    WHERE u.auth_user_id = auth.uid()
    LIMIT 1;
  END IF;
  RETURN NEW;
END
$$;

--
-- TOC entry 632 (class 1255 OID 155004)
-- Name: check_appraisal_is_open(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.check_appraisal_is_open(p_appraisal_id bigint) RETURNS void
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pap.appraisal a
    JOIN pap.appraisalperiod p ON p.period_id = a.period_id
    WHERE a.appraisal_id = p_appraisal_id AND p.is_open = true
  ) THEN
    RAISE EXCEPTION 'PERIOD_CLOSED: Periode penilaian ini sudah ditutup. Tidak ada perubahan yang diizinkan.';
  END IF;
END;
$$;

--
-- TOC entry 535 (class 1255 OID 17646)
-- Name: compute_response_scores(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.compute_response_scores() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
begin
  new.comment_self     := nullif(new.comment_self, '');
  new.description_self := nullif(new.description_self, '');
  new.updated_at       := now();
  if tg_op = 'INSERT' and new.created_at is null then
    new.created_at := now();
  end if;
  return new;
end;
$$;

--
-- TOC entry 505 (class 1255 OID 17648)
-- Name: compute_staffcustom_scores(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.compute_staffcustom_scores() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
begin
  new.comment_self := nullif(new.comment_self, '');
  new.updated_at   := now();
  if tg_op = 'INSERT' and new.created_at is null then
    new.created_at := now();
  end if;
  return new;
end;
$$;

--
-- TOC entry 550 (class 1255 OID 17642)
-- Name: current_employee_id(); Type: FUNCTION; Schema: pap; Owner: -
--

--
-- TOC entry 647 (class 1255 OID 91602)
-- Name: debug_my_roles_for_email(text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.debug_my_roles_for_email(p_email text) RETURNS text[]
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
  select coalesce(array_agg(distinct ra.role order by ra.role), array[]::text[])
  from pap."User" u
  join auth.users au on au.id = u.auth_user_id
  left join pap.roleassignment ra on ra.employee_id = u.employee_id
  where lower(au.email) = lower(p_email);
$$;

--
-- TOC entry 475 (class 1255 OID 122578)
-- Name: direct_get_plan_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.direct_get_plan_rr(p_appraisal_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare
  v_can record;
  v_json jsonb;
begin
  perform pap.dyn_ensure_current_stage(p_appraisal_id);

  -- cek akses direct superior
  select *
    into v_can
  from pap.dyn_stage_access(p_appraisal_id);

  if v_can is null or v_can.can_view is false then
    raise exception 'Forbidden' using errcode = '42501';
  end if;

  v_json := pap.plan_build_json(p_appraisal_id);
  if v_json is null then
    raise exception 'Appraisal % not found', p_appraisal_id using errcode = 'P0001';
  end if;

  return v_json;
end;
$$;

--
-- TOC entry 604 (class 1255 OID 125832)
-- Name: dyn_advance_workflow(bigint, text, jsonb); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_eval_guard(p_appraisal_id bigint, p_guard_code text, p_extra jsonb) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_employee_id         bigint;
  v_has_plusone         boolean := false;
  v_is_dept_head        boolean := false;
  v_is_manager_or_above boolean := false;
  v_is_staff            boolean := false;
  v_decision            text; -- Variabel untuk menampung decision lowercase
BEGIN
  -- Ambil Employee ID
  SELECT employee_id INTO v_employee_id FROM pap.appraisal WHERE appraisal_id = p_appraisal_id;

  IF v_employee_id IS NULL THEN
    -- Fallback jika appraisal tidak ditemukan
    RETURN false;
  END IF;

  -- Normalisasi Decision ke lowercase untuk perbandingan yang aman
  v_decision := lower(coalesce(p_extra->>'decision', ''));

  -- Cek Atribut Karyawan (Atasan, Jabatan, dll)
  SELECT (superior_plus1_id IS NOT NULL) INTO v_has_plusone
  FROM pap.reportrel WHERE employee_id = v_employee_id AND valid_to IS NULL;

  SELECT
    EXISTS (SELECT 1 FROM pap.roleassignment WHERE employee_id = v_employee_id AND role = 'deptHead'),
    EXISTS (SELECT 1 FROM pap.roleassignment WHERE employee_id = v_employee_id AND role IN ('groupHead','cLevel')),
    EXISTS (SELECT 1 FROM pap.roleassignment WHERE employee_id = v_employee_id AND role IN ('staff','nonstaff'))
  INTO v_is_dept_head, v_is_manager_or_above, v_is_staff;

  -- EVALUASI GUARD
  CASE upper(p_guard_code)
    WHEN 'ALWAYS_TRUE'          THEN RETURN true;
    WHEN 'HAS_PLUSONE'          THEN RETURN coalesce(v_has_plusone, false);
    WHEN 'NO_PLUSONE'           THEN RETURN NOT coalesce(v_has_plusone, false);
    WHEN 'IS_DEPT_HEAD'         THEN RETURN coalesce(v_is_dept_head, false);
    WHEN 'IS_MANAGER_OR_ABOVE'  THEN RETURN coalesce(v_is_manager_or_above, false);

    -- Menggunakan v_decision (lowercase)
    WHEN 'DECISION_IS_APPROVE'  THEN RETURN (v_decision = 'approve');
    WHEN 'DECISION_IS_REQUEST_CHANGES' THEN RETURN (v_decision = 'request_changes');
    WHEN 'DECISION_IS_RETURN'   THEN RETURN (v_decision = 'return');

    ELSE
      -- Jika guard code tidak dikenali, anggap false demi keamanan
      RETURN false;
  END CASE;
END;
$$;


CREATE FUNCTION pap.dyn_next_stage(p_appraisal_id bigint, p_current text, p_extra jsonb DEFAULT '{}'::jsonb) RETURNS text
    LANGUAGE sql STABLE
    AS $$
  SELECT e.to_stage
  FROM   pap.dyn_workflow_edge e
  WHERE  e.from_stage = p_current
    AND  COALESCE(pap.dyn_eval_guard(p_appraisal_id, e.guard_code, p_extra), TRUE)
  ORDER  BY e.priority NULLS LAST, e.to_stage
  LIMIT  1
$$;

CREATE FUNCTION pap.dyn_advance_workflow(p_appraisal_id bigint, p_note text, p_extra jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$DECLARE
  v_from text;

v_to text;

v_me bigint := current_employee_id ();

v_kind_from text;

v_kind_to text;

v_decision text;

BEGIN
  PERFORM pap.check_appraisal_is_open(p_appraisal_id);
  --  Tentukan Stage Saat Ini
  v_from := pap.dyn_current_stage(p_appraisal_id);
  v_decision := lower(coalesce(p_extra->>'decision', ''));
  --  Cari Tujuan Berikutnya
  v_to := pap.dyn_next_stage(p_appraisal_id, v_from, p_extra);
  --  Validasi
  IF v_to IS NULL THEN
    RAISE EXCEPTION 'No eligible transition from stage % with decision %', v_from, (p_extra->>'decision');
  END IF;

  v_kind_from := pap.stage_kind(v_from);
  v_kind_to   := pap.stage_kind(v_to);

  --  Update Appraisal
  UPDATE pap.appraisal
     SET dyn_stage = v_to,
         updated_at = now(),
         scoring_submitted_at = CASE
           WHEN v_kind_from IN ('scoring', 'review') AND v_kind_to NOT IN ('scoring', 'review') THEN now()
           ELSE scoring_submitted_at
         END,
         plan_submitted_at = CASE WHEN v_kind_from = 'plan' AND v_kind_to <> 'plan' THEN now() ELSE plan_submitted_at END,
         plan_status = CASE
             WHEN v_decision = 'approve' THEN 'approved'::text
             WHEN v_decision = 'request_changes' THEN 'returned'::text
             WHEN v_to LIKE 'plan_review%' THEN 'submitted'::text
             ELSE plan_status
         END,
         plan_review_note = CASE WHEN v_decision = 'request_changes' THEN p_note ELSE plan_review_note END,
         plan_reviewed_at = CASE WHEN v_decision IN ('approve', 'request_changes') THEN now() ELSE plan_reviewed_at END,
         plan_reviewed_by = CASE WHEN v_decision IN ('approve', 'request_changes') THEN v_me ELSE plan_reviewed_by END
   WHERE appraisal_id = p_appraisal_id;
  --  Audit Log
  INSERT INTO pap.dyn_workflow_audit(appraisal_id, from_stage, to_stage, note, acted_by)
  VALUES (p_appraisal_id, v_from, v_to, p_note, auth.uid());
  RETURN jsonb_build_object('from_stage', v_from, 'to_stage', v_to, 'note', p_note);
END;

$$;

--
-- TOC entry 569 (class 1255 OID 124294)
-- Name: dyn_advance_workflow(bigint, text, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_advance_workflow(p_appraisal_id bigint, p_note text DEFAULT NULL::text, p_decision text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare
  v_from text;
  v_to   text;
  v_now  timestamptz := now();
  v_uid  uuid := auth.uid();
begin
  -- pastikan appraisal ada
  select a.dyn_stage into v_from
  from pap.appraisal a
  where a.appraisal_id = p_appraisal_id
  for update;  -- lock baris appraisal ini

  if v_from is null then
    raise exception 'P0001: Appraisal % not found or stage is null', p_appraisal_id
      using errcode = 'P0001';
  end if;

  -- cari transisi yang lolos guard
  with cand as (
    select t.*
    from pap.dyn_workflow_transition t
    where t.from_stage = v_from
  ),
  ok as (
    select c.*, row_number() over (order by coalesce(c.priority, 1000)) as rn
    from cand c
    where pap.dyn_eval_guard(c.guard_code, p_appraisal_id, p_decision)
  )
  select o.to_stage
    into v_to
  from ok o
  where o.rn = 1;

  if v_to is null then
    raise exception 'P0002: No valid transition from % (decision=%)', v_from, p_decision
      using errcode = 'P0002';
  end if;

  -- update stage
  update pap.appraisal
  set dyn_stage = v_to
  where appraisal_id = p_appraisal_id;

  -- audit
  insert into pap.dyn_workflow_audit(appraisal_id, acted_by, acted_at, from_stage, to_stage, note)
  values (p_appraisal_id, v_uid, v_now, v_from, v_to, p_note);

  return v_to;
end;
$$;

--
-- TOC entry 637 (class 1255 OID 121626)
-- Name: dyn_current_or_first_stage(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_current_or_first_stage(p_appraisal_id bigint) RETURNS text
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
  select coalesce(a.dyn_stage, b.first_stage)
  from pap.appraisal a
  left join pap.dyn_workflow_binding b on b.period_id = a.period_id
  where a.appraisal_id = p_appraisal_id;
$$;

--
-- TOC entry 648 (class 1255 OID 121538)
-- Name: dyn_current_stage(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_current_stage(p_appraisal_id bigint) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_stage  text;
  v_period uuid;
  v_first  text;
BEGIN
  SELECT dyn_stage, period_id::uuid
    INTO v_stage, v_period
  FROM pap.appraisal
  WHERE appraisal_id = p_appraisal_id;

  IF v_stage IS NOT NULL THEN
    RETURN v_stage;
  END IF;

  SELECT b.first_stage INTO v_first
  FROM pap.dyn_workflow_binding b
  WHERE b.period_id = v_period
  LIMIT 1;

  IF v_first IS NULL THEN
    RAISE EXCEPTION 'No first stage binding for period %', v_period;
  END IF;

  UPDATE pap.appraisal
     SET dyn_stage = v_first
   WHERE appraisal_id = p_appraisal_id;

  RETURN v_first;
END;
$$;

--
-- TOC entry 641 (class 1255 OID 121627)
-- Name: dyn_ensure_current_stage(bigint); Type: FUNCTION; Schema: pap; Owner: -
--


--
-- TOC entry 534 (class 1255 OID 125810)
-- Name: dyn_eval_guard(bigint, text, jsonb); Type: FUNCTION; Schema: pap; Owner: -
--

--
-- TOC entry 518 (class 1255 OID 124272)
-- Name: dyn_eval_guard(text, bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_eval_guard(p_guard_code text, p_appraisal_id bigint, p_decision text DEFAULT NULL::text) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
begin
  if p_guard_code is null or p_guard_code = '' then
    return true;
  end if;

  case upper(p_guard_code)
    when 'ALWAYS_TRUE'              then return true;
    when 'DECISION_IS_APPROVE'      then return lower(coalesce(p_decision,'')) = 'approve';
    when 'DECISION_IS_REQUEST_CHANGES' then return lower(coalesce(p_decision,'')) = 'request_changes';
    else
      -- guard tidak dikenal -> anggap false agar aman
      return false;
  end case;
end;
$$;

--
-- TOC entry 463 (class 1255 OID 110147)
-- Name: dyn_get_accessible_pages(); Type: FUNCTION; Schema: pap; Owner: -
--
--
-- TOC entry 649 (class 1255 OID 104480)
-- Name: dyn_has_permission(text); Type: FUNCTION; Schema: pap; Owner: -
--

--
-- TOC entry 615 (class 1255 OID 106165)
-- Name: dyn_has_role(text); Type: FUNCTION; Schema: pap; Owner: -
--

--
-- TOC entry 539 (class 1255 OID 104850)
-- Name: dyn_init_stage(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_init_stage() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
begin
  if new.dyn_stage is null then
    select b.first_stage into new.dyn_stage
    from pap.dyn_workflow_binding b
    where b.period_id = new.period_id;
  end if;
  return new;
end $$;

--
-- TOC entry 546 (class 1255 OID 106164)
-- Name: dyn_my_roles(); Type: FUNCTION; Schema: pap; Owner: -
--

--
-- TOC entry 473 (class 1255 OID 122234)
-- Name: dyn_next_stage(bigint, jsonb); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_next_stage(p_appraisal_id bigint, p_extra jsonb DEFAULT NULL::jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare
  v_cur_stage text;
  v_next text;
begin
  -- pastikan current stage ada
  select a.dyn_stage into v_cur_stage
  from pap.appraisal a
  where a.appraisal_id = p_appraisal_id;

  if v_cur_stage is null then
    -- inisialisasi dari binding
    select b.first_stage into v_cur_stage
    from pap.appraisal a
    join pap.dyn_workflow_binding b on b.period_id = a.period_id
    where a.appraisal_id = p_appraisal_id;
    if v_cur_stage is null then
      raise exception 'No binding (first_stage) for this appraisal''s period';
    end if;
    update pap.appraisal set dyn_stage = v_cur_stage where appraisal_id = p_appraisal_id;
  end if;

  -- pilih edge yg lolos guard
  with cand as (
    select e.to_stage,
           coalesce(e.guard_code,'ALWAYS_TRUE') as guard_code,
           e.priority
    from pap.dyn_workflow_edge e
    where e.from_stage = v_cur_stage
  ),
  passed as (
    select c.to_stage, c.priority
    from cand c
    where case upper(c.guard_code)
            when 'ALWAYS_TRUE' then true
            else pap.dyn_eval_guard(p_appraisal_id, c.guard_code, coalesce(p_extra,'{}'::jsonb))
         end
  )
  select p.to_stage
    into v_next
  from passed p
  order by p.priority asc
  limit 1;

  return v_next;
end
$$;

--
-- TOC entry 585 (class 1255 OID 104691)
-- Name: dyn_next_stage(bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_next_stage(p_appraisal_id bigint, p_current text) RETURNS text
    LANGUAGE sql STABLE
    AS $$
  SELECT pap.dyn_next_stage(p_appraisal_id, p_current, '{}'::jsonb)
$$;

--
-- TOC entry 521 (class 1255 OID 104936)
-- Name: dyn_next_stage(bigint, text, jsonb); Type: FUNCTION; Schema: pap; Owner: -
--

--
-- TOC entry 589 (class 1255 OID 110262)
-- Name: dyn_next_stage_extra(bigint, text, jsonb); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_next_stage_extra(p_appraisal_id bigint, p_current text, p_extra jsonb) RETURNS text
    LANGUAGE sql
    AS $$
  select e.to_stage
  from   pap.dyn_workflow_edge e
  where  e.from_stage = p_current
    and  coalesce(pap.dyn_eval_guard(p_appraisal_id, e.guard_code::text, p_extra), true)
  order  by e.priority nulls last, e.to_stage
  limit  1
$$;

--
-- TOC entry 593 (class 1255 OID 106688)
-- Name: dyn_page_default_perm(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.dyn_page_default_perm() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
begin
  -- grant 'view_admin_pages' to this page by default (if not already)
  insert into pap.dyn_page_permission(page_id, perm_code)
  values (NEW.page_id, 'view_admin_pages')
  on conflict do nothing;

  return NEW;
end
$$;

--
-- TOC entry 608 (class 1255 OID 147158)
-- Name: dyn_stage_access(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

--
-- TOC entry 621 (class 1255 OID 147157)
-- Name: dyn_stage_access(bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

--
-- TOC entry 520 (class 1255 OID 81369)
-- Name: ensure_appraisal_for_period_rr(uuid); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.ensure_appraisal_for_period_rr(p_period_id uuid) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
declare
  v_emp  bigint := current_employee_id();
  v_app  bigint;
  v_year int;
  v_tpl  uuid;
  v_is_staff    boolean := false;
  v_is_nonstaff boolean := false;
  v_per         record;
begin
  if v_emp is null then
    raise exception 'not_authenticated';
  end if;

  select appraisal_id into v_app
  from pap.appraisal
  where employee_id = v_emp
    and period_id   = p_period_id;

  if v_app is not null then
    return v_app;
  end if;

  select year, staff_template_id, nonstaff_template_id
    into v_per
  from pap.appraisalperiod
  where period_id = p_period_id;

  if v_per.year is null then
    raise exception 'period_not_found';
  end if;

  select exists(select 1 from roleassignment where employee_id=v_emp and role='staff'),
         exists(select 1 from roleassignment where employee_id=v_emp and role='nonstaff')
    into v_is_staff, v_is_nonstaff;

  if v_is_staff then
    select yt.staff_template_id
      into v_tpl
    from pap.year_template yt
    where yt.year = v_per.year;

    if v_tpl is null then
      v_tpl := v_per.staff_template_id;
    end if;
  elsif v_is_nonstaff then
    select yt.nonstaff_template_id
      into v_tpl
    from pap.year_template yt
    where yt.year = v_per.year;

    if v_tpl is null then
      v_tpl := v_per.nonstaff_template_id;
    end if;
  end if;

  if v_tpl is null then
    raise exception 'year_template_missing';
  end if;

  insert into pap.appraisal(employee_id, template_id, period_id)
  values (v_emp, v_tpl, p_period_id)
  returning appraisal_id into v_app;

  return v_app;
end;
$$;

--
-- TOC entry 554 (class 1255 OID 117718)
-- Name: fn_get_subordinate_units(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.fn_get_subordinate_units(p_manager_employee_id bigint) RETURNS TABLE(unit_id bigint)
    LANGUAGE sql STABLE
    AS $$
  WITH RECURSIVE units_under_me AS (
    SELECT um.unit_id
    FROM pap.unit_manager um
    WHERE um.employee_id = p_manager_employee_id
    UNION ALL
    SELECT ou.unit_id
    FROM pap.organizational_unit ou
    JOIN units_under_me uum ON ou.parent_unit_id = uum.unit_id
  )
  SELECT unit_id FROM units_under_me;
$$;

--
-- TOC entry 544 (class 1255 OID 25986)
-- Name: fn_my_employee_id(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.fn_my_employee_id() RETURNS bigint
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
  select u.employee_id::bigint
  from "User" u
  where u.auth_user_id = auth.uid()
$$;

--
-- TOC entry 547 (class 1255 OID 114370)
-- Name: get_appraisal_readonly_view(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_appraisal_readonly_view(p_appraisal_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
DECLARE
  v_emp_id bigint;
  v_me bigint;
  v_plan_app_id bigint;
  v_app_scoring pap.appraisal%ROWTYPE;
  v_json jsonb;
  v_record jsonb;
  v_cal_by_name text;
BEGIN
  --  Ambil Data Appraisal Utama
  SELECT * INTO v_app_scoring FROM pap.appraisal a WHERE a.appraisal_id = p_appraisal_id;
  IF v_app_scoring.appraisal_id IS NULL THEN RAISE EXCEPTION 'Appraisal not found'; END IF;

  v_emp_id := v_app_scoring.employee_id;
  v_me := current_employee_id();

  -- Cek Otorisasi
  IF NOT (pap.dyn_has_role('admin') OR v_emp_id = v_me OR pap.is_superior_of(v_emp_id) OR pap.is_manager_of(v_emp_id)) THEN
    RAISE EXCEPTION 'Forbidden: You do not have permission to view this appraisal';
  END IF;

  v_plan_app_id := pap.get_plan_appraisal_id_for_scoring(p_appraisal_id);

  -- Ambil Disciplinary Record
  SELECT to_jsonb(nsr.*) INTO v_record FROM pap.nonstaffrecord nsr WHERE nsr.appraisal_id = p_appraisal_id;

  --  Ambil Nama Pengkalibrasi (jika ada)
  IF v_app_scoring.calibrated_by IS NOT NULL THEN
    SELECT name INTO v_cal_by_name
    FROM pap."User"
    WHERE employee_id = v_app_scoring.calibrated_by;
  END IF;

  -- Logika Kalkulasi & Build JSON
  WITH aspect_src AS (
    SELECT ta.aspect_id, ta.name, ta.order_index
    FROM pap.templateaspect ta
    WHERE ta.template_id = v_app_scoring.template_id
  ),
  all_items AS (
    -- Item Tetap (Fixed)
    SELECT
      ts.aspect_id, ts.name AS item_name, ts.order_index,
      ts.weight,
      -- Logic Score: +1 > Superior > Self > 0
      COALESCE(ar.score_superior_plus_1, ar.score_superior, ar.score_self, 0) as final_item_score,
      jsonb_build_object(
        'source', 'fixed', 'name', ts.name, 'weight', ts.weight,
        'description_self', ar.description_self,
        'score_self', ar.score_self, 'comment_self', ar.comment_self,
        'score_superior', ar.score_superior, 'comment_superior', ar.comment_superior,
        'score_superior_plus_1', ar.score_superior_plus_1, 'comment_superior_plus_1', ar.comment_superior_plus_1,
        'superior_editor_name', u_sup.name, 'plusone_editor_name', u_p1.name
      ) AS item
    FROM pap.templatesubaspect ts
    LEFT JOIN pap.appraisalresponse ar ON ar.subaspect_id = ts.subaspect_id AND ar.appraisal_id = p_appraisal_id
    LEFT JOIN pap."User" u_sup ON u_sup.employee_id = ar.superior_editor_id
    LEFT JOIN pap."User" u_p1  ON u_p1.employee_id  = ar.plusone_editor_id
    WHERE ts.aspect_id IN (SELECT aspect_id FROM aspect_src)

    UNION ALL

    -- Item Custom
    SELECT
      scs.aspect_id, scs.name AS item_name, NULL::int,
      scs.weight,
      COALESCE(scs.score_superior_plus_1, scs.score_superior, scs.score_self, 0) as final_item_score,
      jsonb_build_object(
        'source', 'custom', 'name', scs.name, 'weight', scs.weight,
        'description_self', scs.description,
        'score_self', scs.score_self, 'comment_self', scs.comment_self,
        'score_superior', scs.score_superior, 'comment_superior', scs.comment_superior,
        'score_superior_plus_1', scs.score_superior_plus_1, 'comment_superior_plus_1', scs.comment_superior_plus_1,
        'superior_editor_name', u_sup.name, 'plusone_editor_name', u_p1.name
      ) AS item
    FROM pap.staffcustomsubaspect scs
    LEFT JOIN pap."User" u_sup ON u_sup.employee_id = scs.superior_editor_id
    LEFT JOIN pap."User" u_p1  ON u_p1.employee_id  = scs.plusone_editor_id
    WHERE (v_plan_app_id IS NOT NULL AND scs.appraisal_id = v_plan_app_id)
       OR (v_plan_app_id IS NULL AND scs.appraisal_id = p_appraisal_id)
  ),
  calc_agg AS (
    -- Hitung Total Score Realtime
    SELECT SUM( (weight / 100.0) * final_item_score ) as total_calc
    FROM all_items
  ),
  grouped_items AS (
    SELECT ai.aspect_id, jsonb_agg(ai.item ORDER BY ai.order_index NULLS LAST, ai.item_name) AS items
    FROM all_items ai GROUP BY ai.aspect_id
  ),
  ordered_aspects AS (
    SELECT jsonb_build_object('aspect_id', a.aspect_id, 'name', a.name, 'items', COALESCE(g.items, '[]'::jsonb)) AS data
    FROM aspect_src a LEFT JOIN grouped_items g ON g.aspect_id = a.aspect_id ORDER BY a.order_index
  )
  SELECT jsonb_build_object(
      'appraisal_id', v_app_scoring.appraisal_id,
      'dyn_stage', v_app_scoring.dyn_stage,
      'total_score', (SELECT COALESCE(total_calc, 0) FROM calc_agg),

      --  Masukkan Data Kalibrasi ke JSON
      'calibrated_score', v_app_scoring.calibrated_score,
      'calibrated_note', v_app_scoring.calibrated_note,
      'calibrated_by_name', v_cal_by_name,

      'employee', jsonb_build_object(
          'employee_id', u.employee_id,
          'name', COALESCE(u.name, au.email),
          'position', COALESCE(u.position, ''),
          'department', COALESCE(ou.name, '')
      ),
      'period', jsonb_build_object(
          'period_id', p.period_id,
          'label', COALESCE(p.name, p.period)
      ),
      'overall_comment_self', v_app_scoring.self_overall_comment,
      'overall_comment_superior', v_app_scoring.superior_overall_comment,
      'overall_comment_plusone', v_app_scoring.plusone_note,
      'disciplinary_record', v_record,
      'aspects', COALESCE((SELECT jsonb_agg(oa.data) FROM ordered_aspects oa), '[]'::jsonb)
  )
  INTO v_json
  FROM pap.appraisal app
  JOIN pap.appraisalperiod p ON p.period_id = app.period_id
  JOIN pap."User" u ON u.employee_id = app.employee_id
  LEFT JOIN auth.users au ON au.id = u.auth_user_id
  LEFT JOIN pap.organizational_unit ou ON ou.unit_id = u.unit_id
  WHERE app.appraisal_id = p_appraisal_id;

  RETURN v_json;
END;
$$;

--
-- TOC entry 506 (class 1255 OID 147322)
-- Name: get_depthead_archive(integer); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_depthead_archive(p_year integer) RETURNS TABLE(appraisal_id bigint, employee_name text, employee_email text, employee_position text, period_label text, year integer, dyn_stage text, total_score numeric, calibrated_score numeric, submitted_at timestamp with time zone, disciplinary_record jsonb)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  RETURN QUERY
  WITH my_subordinate_units AS (
    SELECT u.unit_id
    FROM fn_get_subordinate_units(current_employee_id()) u
  )
  SELECT
    a.appraisal_id,
    COALESCE(u.name, au.email)::text,
    au.email::text,
    COALESCE(u.position,'-')::text,
    p.name::text,
    p.year,
    a.dyn_stage::text,
    COALESCE(a.total_score, 0)::numeric,
    COALESCE(a.calibrated_score, 0)::numeric,
    a.scoring_submitted_at,
    COALESCE((SELECT to_jsonb(nsr.*) FROM pap.nonstaffrecord nsr WHERE nsr.appraisal_id = a.appraisal_id), 'null'::jsonb)
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u ON u.employee_id = a.employee_id
  JOIN auth.users au ON au.id = u.auth_user_id
  WHERE a.dyn_stage = 'COMPLETED'
    AND p.year = p_year
    AND u.unit_id IN (SELECT unit_id FROM my_subordinate_units)
    AND a.employee_id != current_employee_id();
END;
$$;

--
-- TOC entry 645 (class 1255 OID 118849)
-- Name: get_depthead_pending_reviews(text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_depthead_pending_reviews(p_stage_code text) RETURNS TABLE(appraisal_id bigint, employee_name text, employee_email text, employee_position text, period_label text, year integer, dyn_stage text, total_score numeric, submitted_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
BEGIN
  RETURN QUERY
  WITH my_subordinate_units AS (
    SELECT u.unit_id
    FROM fn_get_subordinate_units(current_employee_id()) u
  )
  SELECT
    a.appraisal_id,
    COALESCE(u.name, au.email) AS employee_name,
    au.email AS employee_email,
    COALESCE(u.position,'-')   AS employee_position,
    p.name                     AS period_label,
    p.year,
    a.dyn_stage,
    a.total_score,
    a.scoring_submitted_at AS submitted_at
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u          ON u.employee_id = a.employee_id
  JOIN auth.users au            ON au.id = u.auth_user_id
  WHERE a.dyn_stage = p_stage_code
    AND u.unit_id IN (SELECT unit_id FROM my_subordinate_units)
    AND a.employee_id != current_employee_id();
END;
$$;

--
-- TOC entry 592 (class 1255 OID 118848)
-- Name: get_final_pending_reviews(text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_final_pending_reviews(p_stage_code text) RETURNS TABLE(appraisal_id bigint, employee_name text, employee_email text, employee_position text, period_label text, year integer, dyn_stage text, total_score numeric, submitted_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
BEGIN
  RETURN QUERY
  SELECT
    a.appraisal_id,
    COALESCE(u.name, au.email) AS employee_name,
    au.email AS employee_email,
    COALESCE(u.position,'-')   AS employee_position,
    p.name                     AS period_label,
    p.year,
    a.dyn_stage,
    a.total_score,
    a.scoring_submitted_at AS submitted_at
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u          ON u.employee_id = a.employee_id
  JOIN auth.users au            ON au.id = u.auth_user_id
  WHERE a.dyn_stage = p_stage_code;
END;
$$;

--
-- TOC entry 560 (class 1255 OID 118850)
-- Name: get_grouphead_pending_reviews(text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_grouphead_pending_reviews(p_stage_code text) RETURNS TABLE(appraisal_id bigint, employee_name text, employee_email text, employee_position text, period_label text, year integer, dyn_stage text, total_score numeric, submitted_at timestamp with time zone)
    LANGUAGE sql
    AS $$
  WITH my_subordinate_units AS (
    SELECT u.unit_id
    FROM fn_get_subordinate_units(current_employee_id()) u
  )
  SELECT
    a.appraisal_id,
    COALESCE(u.name, au.email) AS employee_name,
    au.email AS employee_email,
    COALESCE(u.position,'-')   AS employee_position,
    p.name                     AS period_label,
    p.year,
    a.dyn_stage,
    a.total_score,
    a.scoring_submitted_at AS submitted_at
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u          ON u.employee_id = a.employee_id
  JOIN auth.users au            ON au.id = u.auth_user_id
  WHERE a.dyn_stage = p_stage_code
    AND u.unit_id IN (SELECT unit_id FROM my_subordinate_units)
    AND a.employee_id != current_employee_id();
$$;

--
-- TOC entry 644 (class 1255 OID 149980)
-- Name: get_hierarchical_archive(integer); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_hierarchical_archive(p_year integer) RETURNS TABLE(appraisal_id bigint, employee_name text, employee_email text, employee_position text, period_label text, year integer, dyn_stage text, total_score numeric, calibrated_score numeric, submitted_at timestamp with time zone, disciplinary_record jsonb)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
DECLARE
  v_sub_units bigint[];
  v_is_admin boolean;
BEGIN
  v_is_admin := pap.dyn_has_role('admin');

  -- Ambil unit bawahan (recursive)
  SELECT array_agg(unit_id) INTO v_sub_units
  FROM pap.fn_get_subordinate_units(current_employee_id());

  RETURN QUERY
  SELECT
    a.appraisal_id,
    COALESCE(u.name, au.email)::text,
    au.email::text,
    COALESCE(u.position,'-')::text,
    p.name::text,
    p.year,
    a.dyn_stage::text,
    COALESCE(a.total_score, 0)::numeric,
    COALESCE(a.calibrated_score, 0)::numeric,
    a.scoring_submitted_at,
    COALESCE((SELECT to_jsonb(nsr.*) FROM pap.nonstaffrecord nsr WHERE nsr.appraisal_id = a.appraisal_id), 'null'::jsonb)
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u ON u.employee_id = a.employee_id
  JOIN auth.users au ON au.id = u.auth_user_id
  WHERE a.dyn_stage = 'COMPLETED'
    AND p.year = p_year
    AND (
      v_is_admin
      -- Cek apakah unit karyawan ada di bawah user (berlaku utk DeptHead, GroupHead, CLevel)
      OR (u.unit_id = ANY(v_sub_units) AND a.employee_id != current_employee_id())
    );
END;
$$;

--
-- TOC entry 572 (class 1255 OID 147318)
-- Name: get_my_history(integer); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_my_history(p_year integer) RETURNS TABLE(appraisal_id bigint, employee_name text, employee_email text, employee_position text, period_label text, year integer, dyn_stage text, total_score numeric, calibrated_score numeric, submitted_at timestamp with time zone, disciplinary_record jsonb)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  RETURN QUERY
  SELECT
    a.appraisal_id,
    COALESCE(u.name, au.email)::text,
    au.email::text,
    COALESCE(u.position,'-')::text,
    p.name::text,
    p.year,
    a.dyn_stage::text,
    COALESCE(a.total_score, 0)::numeric,
    COALESCE(a.calibrated_score, 0)::numeric,
    a.scoring_submitted_at,
    COALESCE((SELECT to_jsonb(nsr.*) FROM pap.nonstaffrecord nsr WHERE nsr.appraisal_id = a.appraisal_id), 'null'::jsonb)
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u ON u.employee_id = a.employee_id
  JOIN auth.users au ON au.id = u.auth_user_id
  WHERE a.employee_id = current_employee_id()
    AND p.year = p_year
    AND a.dyn_stage = 'COMPLETED'
  ORDER BY p.start_at DESC;
END;
$$;

--
-- TOC entry 575 (class 1255 OID 96442)
-- Name: get_plan_appraisal_id_for_scoring(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_plan_appraisal_id_for_scoring(p_appraisal_id bigint) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
declare
  v_emp   bigint;
  v_year  int;
  v_plan  bigint;
begin
  select a.employee_id, ap.year
    into v_emp, v_year
  from pap.appraisal a
  join pap.appraisalperiod ap on ap.period_id = a.period_id
  where a.appraisal_id = p_appraisal_id;

  if v_emp is null then
    return null;
  end if;

  select a2.appraisal_id
    into v_plan
  from pap.appraisal a2
  join pap.appraisalperiod ap2 on ap2.period_id = a2.period_id
  where a2.employee_id = v_emp
    and ap2.year = v_year
    and coalesce(ap2.plan_edit,false) = true
    and a2.plan_status = 'approved'
  order by a2.appraisal_id desc
  limit 1;

  return v_plan;
end $$;

--
-- TOC entry 619 (class 1255 OID 147320)
-- Name: get_plusone_history(integer); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_plusone_history(p_year integer) RETURNS TABLE(appraisal_id bigint, employee_name text, employee_email text, employee_position text, period_label text, year integer, dyn_stage text, total_score numeric, calibrated_score numeric, submitted_at timestamp with time zone, disciplinary_record jsonb)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  RETURN QUERY
  SELECT
    a.appraisal_id,
    COALESCE(u.name, au.email)::text,
    au.email::text,
    COALESCE(u.position,'-')::text,
    p.name::text,
    p.year,
    a.dyn_stage::text,
    COALESCE(a.total_score, 0)::numeric,
    COALESCE(a.calibrated_score, 0)::numeric,
    a.scoring_submitted_at,
    COALESCE((SELECT to_jsonb(nsr.*) FROM pap.nonstaffrecord nsr WHERE nsr.appraisal_id = a.appraisal_id), 'null'::jsonb)
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u ON u.employee_id = a.employee_id
  JOIN auth.users au ON au.id = u.auth_user_id
  JOIN pap.reportrel r ON r.employee_id = a.employee_id AND r.valid_to IS NULL
  WHERE r.superior_plus1_id = current_employee_id()
    AND p.year = p_year
    AND a.dyn_stage = 'COMPLETED'
  ORDER BY p.start_at DESC, u.name;
END;
$$;

--
-- TOC entry 468 (class 1255 OID 147319)
-- Name: get_superior_history(integer); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.get_superior_history(p_year integer) RETURNS TABLE(appraisal_id bigint, employee_name text, employee_email text, employee_position text, period_label text, year integer, dyn_stage text, total_score numeric, calibrated_score numeric, submitted_at timestamp with time zone, disciplinary_record jsonb)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  RETURN QUERY
  SELECT
    a.appraisal_id,
    COALESCE(u.name, au.email)::text,
    au.email::text,
    COALESCE(u.position,'-')::text,
    p.name::text,
    p.year,
    a.dyn_stage::text,
    COALESCE(a.total_score, 0)::numeric,
    COALESCE(a.calibrated_score, 0)::numeric,
    a.scoring_submitted_at,
    COALESCE((SELECT to_jsonb(nsr.*) FROM pap.nonstaffrecord nsr WHERE nsr.appraisal_id = a.appraisal_id), 'null'::jsonb)
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u ON u.employee_id = a.employee_id
  JOIN auth.users au ON au.id = u.auth_user_id
  JOIN pap.reportrel r ON r.employee_id = a.employee_id AND r.valid_to IS NULL
  WHERE r.direct_superior_id = current_employee_id()
    AND p.year = p_year
    AND a.dyn_stage = 'COMPLETED'
  ORDER BY p.start_at DESC, u.name;
END;
$$;

--
-- TOC entry 553 (class 1255 OID 19056)
-- Name: handle_new_auth_user(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.handle_new_auth_user() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
declare
  v_name text;
begin
  v_name := coalesce(new.raw_user_meta_data->>'name', new.raw_user_meta_data->>'display_name', new.email);
  --  jika user sudah pernah ada tapi statusnya deleted, jangan buat ulang
  if exists(select 1 from pap."User" where auth_user_id = new.id and is_deleted) then
    return new;
  end if;

  insert into pap."User"(auth_user_id, name, is_staff)
  values (new.id, v_name, false)
  on conflict (auth_user_id) do nothing;

  return new;
end;
$$;

--
-- TOC entry 449 (class 1255 OID 17644)
-- Name: has_any_role(text[]); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.has_any_role(p_roles text[]) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
  select exists (
    select 1
    from "roleassignment" ra
    join "User" u on u.employee_id = ra.employee_id
    where u.auth_user_id = auth.uid()
      and ra.role = any(p_roles)
  );
$$;

--
-- TOC entry 670 (class 1255 OID 17643)
-- Name: has_role(text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.has_role(p_role text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
  select exists (
    select 1
    from "roleassignment" ra
    join "User" u on u.employee_id = ra.employee_id
    where u.auth_user_id = auth.uid()
      and ra.role = p_role
  );
$$;

--
-- TOC entry 541 (class 1255 OID 122556)
-- Name: hierarchy_get_plan_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.hierarchy_get_plan_rr(p_appraisal_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$DECLARE
  v_app_scoring pap.appraisal%ROWTYPE;

v_plan_app_id bigint;

v_json jsonb;

v_record jsonb;

v_cal_by_name text;

v_can record;

BEGIN
  --  Cek Akses (Security)
  SELECT * INTO v_can FROM pap.dyn_stage_access(p_appraisal_id);
  IF NOT COALESCE(v_can.can_view, false) THEN
    RAISE EXCEPTION 'Forbidden: You do not have permission to view this appraisal' USING errcode = '42501';
  END IF;
  --  Ambil Data Appraisal
  SELECT * INTO v_app_scoring FROM pap.appraisal WHERE appraisal_id = p_appraisal_id;
  --  Trigger Hitung Ulang (Sync Total Score)
  UPDATE pap.appraisal SET updated_at = now() WHERE appraisal_id = p_appraisal_id;
  --  Ambil ID Plan & Disciplinary
  v_plan_app_id := pap.get_plan_appraisal_id_for_scoring(p_appraisal_id);
  SELECT to_jsonb(nsr.*) INTO v_record FROM pap.nonstaffrecord nsr WHERE nsr.appraisal_id = p_appraisal_id;
  --  Ambil Nama Pengkalibrasi
  IF v_app_scoring.calibrated_by IS NOT NULL THEN
    SELECT name INTO v_cal_by_name FROM pap."User" WHERE employee_id = v_app_scoring.calibrated_by;
  END IF;
  --  BUILD JSON LENGKAP (Fixed & Custom Items)
  WITH aspect_src AS (
    SELECT ta.aspect_id, ta.name, ta.order_index
    FROM pap.templateaspect ta
    WHERE ta.template_id = v_app_scoring.template_id
  ),
  all_items AS (
    --  Item Tetap (Fixed)
    SELECT
      ts.aspect_id, ts.name AS item_name, ts.order_index, ts.weight,
      -- Hitung Final Score Item (Prioritas: +1 > Superior > Self)
      COALESCE(ar.score_superior_plus_1, ar.score_superior, ar.score_self, 0) as final_item_score,
      jsonb_build_object(
        'source', 'fixed',
        'subaspect_id', ts.subaspect_id, 'dynamic_id', null,
        'name', ts.name, 'weight', ts.weight,
        'description_self', ar.description_self,
        'score_self', ar.score_self,
        'comment_self', ar.comment_self,
        'score_superior', ar.score_superior,
        'comment_superior', ar.comment_superior,
        'score_superior_plus_1', ar.score_superior_plus_1,
        'comment_superior_plus_1', ar.comment_superior_plus_1,
        'superior_editor_name', (SELECT name FROM pap."User" WHERE employee_id = ar.superior_editor_id),
        'plusone_editor_name', (SELECT name FROM pap."User" WHERE employee_id = ar.plusone_editor_id)
      ) AS item
    FROM pap.templatesubaspect ts
    LEFT JOIN pap.appraisalresponse ar ON ar.subaspect_id = ts.subaspect_id AND ar.appraisal_id = p_appraisal_id
    WHERE ts.aspect_id IN (SELECT aspect_id FROM aspect_src)
    UNION ALL
    -- Item Kustom (Custom)
    SELECT
      scs.aspect_id, scs.name AS item_name, NULL::int, scs.weight,
      COALESCE(scs.score_superior_plus_1, scs.score_superior, scs.score_self, 0) as final_item_score,
      jsonb_build_object(
        'source', 'custom',
        'subaspect_id', null, 'dynamic_id', scs.dynamic_id,
        'name', scs.name, 'weight', scs.weight,
        'description_self', scs.description,
        'score_self', scs.score_self,
        'comment_self', scs.comment_self,
        'score_superior', scs.score_superior,
        'comment_superior', scs.comment_superior,
        'score_superior_plus_1', scs.score_superior_plus_1,
        'comment_superior_plus_1', scs.comment_superior_plus_1,
        'superior_editor_name', (SELECT name FROM pap."User" WHERE employee_id = scs.superior_editor_id),
        'plusone_editor_name', (SELECT name FROM pap."User" WHERE employee_id = scs.plusone_editor_id)
      ) AS item
    FROM pap.staffcustomsubaspect scs
    WHERE (v_plan_app_id IS NOT NULL AND scs.appraisal_id = v_plan_app_id)
       OR (v_plan_app_id IS NULL AND scs.appraisal_id = p_appraisal_id)
  ),
  calc_agg AS (
    SELECT SUM( (weight / 100.0) * final_item_score ) as total_calc
    FROM all_items
  ),
  grouped_items AS (
    SELECT ai.aspect_id, jsonb_agg(ai.item ORDER BY ai.order_index NULLS LAST, ai.item_name) AS items
    FROM all_items ai GROUP BY ai.aspect_id
  ),
  ordered_aspects AS (
    SELECT jsonb_build_object('aspect_id', a.aspect_id, 'name', a.name, 'items', COALESCE(g.items, '[]'::jsonb)) AS data
    FROM aspect_src a LEFT JOIN grouped_items g ON g.aspect_id = a.aspect_id ORDER BY a.order_index
  )
  --  RETURN FINAL JSON
  SELECT jsonb_build_object(
      'appraisal_id', v_app_scoring.appraisal_id,
      'status', v_app_scoring.dyn_stage,
      'total_score', (SELECT COALESCE(total_calc, 0) FROM calc_agg),
      'calibrated_score', COALESCE(v_app_scoring.calibrated_score, (SELECT COALESCE(total_calc, 0) FROM calc_agg)),
      'calibrated_note', v_app_scoring.calibrated_note,
      'calibrated_by_name', v_cal_by_name,
      'employee', jsonb_build_object(
          'employee_id', u.employee_id,
          'name', COALESCE(u.name, au.email),
          'position', COALESCE(u.position, ''),
          'department', COALESCE(ou.name, '-')
      ),
      'period', jsonb_build_object(
          'period_id', p.period_id,
          'label', COALESCE(p.name, p.period)
      ),
      'overall_comment_self', v_app_scoring.self_overall_comment,
      'overall_comment_superior', v_app_scoring.superior_overall_comment,
      'overall_comment_plusone', v_app_scoring.plusone_note,
      'disciplinary_record', v_record,
      'aspects', COALESCE((SELECT jsonb_agg(oa.data) FROM ordered_aspects oa), '[]'::jsonb)
  )
  INTO v_json
  FROM pap.appraisal app
  JOIN pap.appraisalperiod p ON p.period_id = app.period_id
  JOIN pap."User" u ON u.employee_id = app.employee_id
  LEFT JOIN auth.users au ON au.id = u.auth_user_id
  LEFT JOIN pap.organizational_unit ou ON ou.unit_id = u.unit_id
  WHERE app.appraisal_id = p_appraisal_id;
  RETURN v_json;
END;

$$;

--
-- TOC entry 607 (class 1255 OID 153778)
-- Name: hierarchy_list_all_pending_rr(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.hierarchy_list_all_pending_rr() RETURNS TABLE(appraisal_id bigint, employee_name text, employee_position text, department text, period_label text, submitted_at timestamp with time zone, status text, kind text, total_score numeric, calibrated_score numeric, calibrated_note text, can_calibrate boolean, emp_unit_id bigint, employee_id bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  RETURN QUERY
  WITH
  -- Ambil Role User
  my_roles_cte AS ( SELECT r.role_code FROM pap.dyn_my_roles() r ),

  -- Cek Izin Kalibrasi per Stage
  my_perms AS (
    SELECT wa.stage_code, bool_or(wa.can_calibrate) as can_cal
    FROM pap.dyn_workflow_actor wa
    WHERE wa.role_code IN (SELECT role_code FROM my_roles_cte)
    GROUP BY wa.stage_code
  ),

  -- Ambil Unit Bawahan
  my_subordinate_units AS (
    SELECT u.unit_id FROM pap.fn_get_subordinate_units(pap.current_employee_id()) u
  ),

  -- Flag Role
  my_flags AS (
    SELECT
      EXISTS(SELECT 1 FROM my_roles_cte WHERE role_code = 'admin') as is_admin,
      EXISTS(SELECT 1 FROM my_roles_cte WHERE role_code = 'deptHead') as is_dept,
      EXISTS(SELECT 1 FROM my_roles_cte WHERE role_code = 'groupHead') as is_group,
      EXISTS(SELECT 1 FROM my_roles_cte WHERE role_code = 'cLevel') as is_clevel
  ),

  base AS (
    SELECT
      a.appraisal_id,
      COALESCE(u.name, au.email, 'Unknown')::text AS emp_name,
      COALESCE(u.position,'-')::text AS emp_pos,
      COALESCE(ou.name, '-')::text AS emp_dept,
      p.name::text AS per_lbl,
      COALESCE(
        CASE WHEN pap.stage_kind(a.dyn_stage)='plan' THEN a.plan_submitted_at ELSE a.scoring_submitted_at END,
        a.updated_at
      ) AS sub_at,
      a.dyn_stage::text AS stat,
      pap.stage_kind(a.dyn_stage)::text AS knd,
      a.total_score,
      a.calibrated_score,
      a.calibrated_note,
      u.unit_id AS emp_unit_id,
      a.employee_id,
      -- Permission calibrate
      (COALESCE(mp.can_cal, false) OR (SELECT is_admin FROM my_flags)) as can_cal
    FROM pap.appraisal a
    JOIN pap.appraisalperiod p ON p.period_id = a.period_id
    JOIN pap."User" u ON u.employee_id = a.employee_id
    LEFT JOIN auth.users au ON au.id = u.auth_user_id
    LEFT JOIN pap.organizational_unit ou ON ou.unit_id = u.unit_id
    LEFT JOIN my_perms mp ON mp.stage_code = a.dyn_stage
    WHERE
      a.dyn_stage IS NOT NULL
      AND a.employee_id != pap.current_employee_id()
      AND a.dyn_stage NOT IN ('draft', 'plan_draft', 'scoring_self', 'scoring_direct', 'scoring_plusone', 'COMPLETED', 'cancelled')
  )
  SELECT
    b.appraisal_id, b.emp_name, b.emp_pos, b.emp_dept, b.per_lbl, b.sub_at, b.stat, b.knd,
    b.total_score, b.calibrated_score, b.calibrated_note, b.can_cal, b.emp_unit_id, b.employee_id
  FROM base b, my_flags f
  WHERE (
    ( f.is_dept   AND b.stat IN ('plan_review_dept_head', 'review_dept_head') AND b.emp_unit_id IN (SELECT unit_id FROM my_subordinate_units) )
    OR
    ( f.is_group  AND b.stat IN ('review_group_head') AND b.emp_unit_id IN (SELECT unit_id FROM my_subordinate_units) )
    OR
    ( f.is_clevel AND b.stat IN ('review_cLevel') AND b.emp_unit_id IN (SELECT unit_id FROM my_subordinate_units) )
    OR
    ( f.is_admin  AND b.stat IN ('review_final') )
  )
  ORDER BY b.sub_at DESC NULLS LAST;
END;
$$;

--
-- TOC entry 614 (class 1255 OID 21492)
-- Name: is_admin_sudo(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.is_admin_sudo() RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
begin
  return exists (
    select 1
    from "User" u
    join roleassignment ra on ra.employee_id = u.employee_id
    where u.auth_user_id = auth.uid()
      and ra.role = 'admin'
  );
end;
$$;

--
-- TOC entry 658 (class 1255 OID 122910)
-- Name: is_manager_of(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.is_manager_of(p_employee_id bigint) RETURNS boolean
    LANGUAGE plpgsql STABLE
    AS $$declare
  v_me bigint := current_employee_id();
begin
  if v_me is null then return false; end if;
  if not pap.has_any_role(ARRAY['deptHead'::text, 'groupHead'::text,  'cLevel'::text, 'admin'::text]) then
    return false;
  end if;
  return exists (
    SELECT 1
    FROM pap.fn_get_subordinate_units(v_me) sub_units
    JOIN pap."User" u ON u.unit_id = sub_units.unit_id
    WHERE u.employee_id = p_employee_id
  );
end;

$$;

--
-- TOC entry 472 (class 1255 OID 17645)
-- Name: is_superior_of(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.is_superior_of(p_employee bigint) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_current_user_id bigint;
BEGIN
  -- Dapatkan ID pengguna saat ini dengan aman
  SELECT employee_id INTO v_current_user_id
  FROM pap."User"
  WHERE auth_user_id = auth.uid();

  IF v_current_user_id IS NULL THEN
    RETURN FALSE;
  END IF;

  -- Lakukan pemeriksaan relasi atasan
  RETURN EXISTS (
    SELECT 1
    FROM pap.reportrel rr
    WHERE rr.employee_id = p_employee
      AND rr.valid_to IS NULL
      AND (
        rr.direct_superior_id = v_current_user_id OR
        rr.superior_plus1_id = v_current_user_id
      )
  );
END;
$$;

--
-- TOC entry 628 (class 1255 OID 121516)
-- Name: my_period_overview_rr(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.my_period_overview_rr() RETURNS TABLE(period_id uuid, name text, start_at timestamp with time zone, end_at timestamp with time zone, appraisal_id bigint, dyn_stage text)
    LANGUAGE sql STABLE
    AS $$
  select p.period_id, p.name, p.start_at, p.end_at,
         a.appraisal_id, a.dyn_stage
  from pap.appraisalperiod p
  left join pap.appraisal a
    on a.period_id = p.period_id
   and a.employee_id = pap.current_employee_id()
  order by coalesce(p.start_at, now()), p.name;
$$;

--
-- TOC entry 665 (class 1255 OID 121604)
-- Name: my_period_rows_rr(integer); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.my_period_rows_rr(p_year integer DEFAULT (EXTRACT(year FROM CURRENT_DATE))::integer) RETURNS TABLE(period_id text, label text, start_at date, end_at date, plan_edit boolean, appraisal_id bigint, dyn_stage text)
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
  with me as (
    select u.employee_id
    from pap."User" u
    where u.auth_user_id = auth.uid()
    limit 1
  )
  select
    ap.period_id,
    coalesce(ap.name, ap.period)::text as label,
    ap.start_at,
    ap.end_at,
    coalesce(ap.plan_edit, false) as plan_edit,
    a.appraisal_id,
    a.dyn_stage
  from pap.appraisalperiod ap
  left join me on true
  left join pap.appraisal a
         on a.period_id = ap.period_id
        and a.employee_id = me.employee_id
  where ap.year = p_year
  order by ap.start_at nulls last, ap.name;
$$;

--
-- TOC entry 587 (class 1255 OID 91580)
-- Name: my_roles(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.my_roles() RETURNS text[]
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare
  v_uid    uuid;
  v_emp_id bigint;
  v_roles  text[];
begin
  v_uid := auth.uid();
  if v_uid is null then
    return array['visitor'::text];
  end if;

  select u.employee_id
    into v_emp_id
  from pap."User" u
  where u.auth_user_id = v_uid
  limit 1;

  if v_emp_id is null then
    return array['visitor'::text];
  end if;

  select coalesce(array_agg(distinct ra.role order by ra.role), array[]::text[])
    into v_roles
  from pap.roleassignment ra
  where ra.employee_id = v_emp_id;

  if v_roles is null or array_length(v_roles,1) is null then
    return array['visitor'::text];
  end if;

  return v_roles;
end;
$$;

--
-- TOC entry 598 (class 1255 OID 120924)
-- Name: org_manager_candidates_rr(text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.org_manager_candidates_rr(p_unit_type text) RETURNS TABLE(employee_id bigint, name text, email text, roles text[])
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'pap', 'auth'
    AS $$with need_role as (
    select case upper(p_unit_type)
             when 'DIRECTORATE' then 'cLevel'
             when 'GROUP'       then 'group_head'
             when 'DEPARTMENT'  then 'dept_head'
             else null
           end

as role_code
  )
  select
    u.employee_id,
    coalesce(nullif(u.name,''), au.raw_user_meta_data->>'display_name', au.email) as name,
    au.email,
    (select coalesce(array_agg(ra.role order by ra.role), array[]::text[])
       from pap.roleassignment ra
      where ra.employee_id = u.employee_id) as roles
  from pap."User" u
  join auth.users au on au.id = u.auth_user_id
  join need_role nr on true
  where nr.role_code is null
        or exists (select 1 from pap.roleassignment r
                   where r.employee_id = u.employee_id
                     and r.role = nr.role_code)
  order by lower(name);

$$;

--
-- TOC entry 565 (class 1255 OID 120981)
-- Name: org_manager_set_rr(bigint, bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.org_manager_set_rr(p_unit_id bigint, p_employee_id bigint, p_management_role text) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF p_employee_id IS NULL THEN
    -- Menghapus manager sebuah unit
    DELETE FROM pap.unit_manager WHERE unit_id = p_unit_id;

  ELSE
    -- Upsert: satu manager per unit
    INSERT INTO pap.unit_manager(unit_id, employee_id, management_role)
    VALUES (p_unit_id, p_employee_id, p_management_role)
    ON CONFLICT (unit_id) DO UPDATE
      SET employee_id     = EXCLUDED.employee_id,
          management_role = EXCLUDED.management_role;
  END IF;
END;
$$;

--
-- TOC entry 683 (class 1255 OID 120982)
-- Name: org_unit_set_rr(text, bigint, text, text, bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.org_unit_set_rr(p_action text, p_unit_id bigint, p_name text, p_unit_type text, p_parent_unit_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  IF upper(p_action) = 'DELETE' THEN
    --  Hapus manajer yang tertaut (jika ada)
    DELETE FROM pap.unit_manager WHERE unit_id = p_unit_id;
    --  Baru hapus unitnya
    DELETE FROM pap.organizational_unit WHERE unit_id = p_unit_id;

  ELSIF p_unit_id IS NOT NULL THEN
    --  Jika ID ada, ini adalah UPDATE (memperbarui)
    UPDATE pap.organizational_unit
    SET name = p_name,
        unit_type = p_unit_type,
        parent_unit_id = p_parent_unit_id
    WHERE unit_id = p_unit_id;

  ELSE
    INSERT INTO pap.organizational_unit(name, unit_type, parent_unit_id)
    VALUES (p_name, p_unit_type, p_parent_unit_id);
  END IF;
END;
$$;

--
-- TOC entry 446 (class 1255 OID 122535)
-- Name: plan_build_json(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.plan_build_json(p_appraisal_id bigint) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
declare
  v_app_exists boolean;
  v_plan_id bigint; -- Variabel untuk menyimpan ID Plan
  v_out jsonb;
begin
  --  Cek Existensi
  select exists(select 1 from pap.appraisal where appraisal_id = p_appraisal_id) into v_app_exists;
  if not v_app_exists then raise exception 'Appraisal % not found', p_appraisal_id using errcode = 'P0001'; end if;

  --  Cari ID Plan terkait (jika ada) untuk mengambil Custom Items
  v_plan_id := pap.get_plan_appraisal_id_for_scoring(p_appraisal_id);

  --  Query Utama
  with a as (
    select * from pap.appraisal where appraisal_id = p_appraisal_id
  ),
  emp as (
    select u.employee_id, u.name as full_name, u.position, ou.name as department
    from pap."User" u
    left join pap.organizational_unit ou on ou.unit_id = u.unit_id
    where u.employee_id = (select employee_id from a)
  ),
  per as (
    select p.period_id, (p.year::text || ' - ' || coalesce(p.name, p.period)::text) as label
    from pap.appraisalperiod p
    where p.period_id = (select period_id from a)
  ),
  -- Ambil Item FIXED (dari Appraisal saat ini)
  fixed_items as (
    select
      ts.aspect_id, ts.name, ts.weight, ts.subaspect_id, ts.order_index,
      ar.score_self, ar.comment_self, ar.description_self,
      ar.score_superior, ar.comment_superior,
      ar.score_superior_plus_1, ar.comment_superior_plus_1,
      ar.superior_editor_id, ar.plusone_editor_id
    from pap.templatesubaspect ts
    left join pap.appraisalresponse ar
      on ar.subaspect_id = ts.subaspect_id and ar.appraisal_id = p_appraisal_id
    where ts.aspect_id in (select aspect_id from pap.templateaspect where template_id = (select template_id from a))
  ),
  -- Ambil Item CUSTOM (Dari Appraisal saat ini ATAU dari Plan ID)
  custom_items as (
    select
      scs.aspect_id, scs.name, scs.weight, scs.dynamic_id,
      scs.score_self, scs.comment_self, scs.description as description_self,
      scs.score_superior, scs.comment_superior,
      scs.score_superior_plus_1, scs.comment_superior_plus_1,
      scs.superior_editor_id, scs.plusone_editor_id,
      9999 as order_index
    from pap.staffcustomsubaspect scs
    where scs.appraisal_id = p_appraisal_id
       OR (v_plan_id IS NOT NULL AND scs.appraisal_id = v_plan_id)
  ),
  -- Gabungkan Item
  combined_items as (
    select
      fi.aspect_id,
      jsonb_build_object(
        'source', 'fixed',
        'subaspect_id', fi.subaspect_id,
        'dynamic_id', null,
        'name', fi.name,
        'weight', fi.weight,
        'description_self', fi.description_self,
        'score_self', fi.score_self,
        'comment_self', fi.comment_self,
        'score_superior', fi.score_superior,
        'comment_superior', fi.comment_superior,
        'score_superior_plus_1', fi.score_superior_plus_1,
        'comment_superior_plus_1', fi.comment_superior_plus_1,
        'superior_editor_name', (select name from pap."User" where employee_id = fi.superior_editor_id),
        'plusone_editor_name', (select name from pap."User" where employee_id = fi.plusone_editor_id)
      ) as item_json,
      fi.order_index
    from fixed_items fi
    union all
    select
      ci.aspect_id,
      jsonb_build_object(
        'source', 'custom',
        'subaspect_id', null,
        'dynamic_id', ci.dynamic_id,
        'name', ci.name,
        'weight', ci.weight,
        'description_self', ci.description_self,
        'score_self', ci.score_self,
        'comment_self', ci.comment_self,
        'score_superior', ci.score_superior,
        'comment_superior', ci.comment_superior,
        'score_superior_plus_1', ci.score_superior_plus_1,
        'comment_superior_plus_1', ci.comment_superior_plus_1,
        'superior_editor_name', (select name from pap."User" where employee_id = ci.superior_editor_id),
        'plusone_editor_name', (select name from pap."User" where employee_id = ci.plusone_editor_id)
      ) as item_json,
      ci.order_index
    from custom_items ci
  ),
  -- Agregasi Aspect
  aspects as (
    select
      ta.aspect_id, ta.name, ta.weight, ta.order_index,
      coalesce(
        jsonb_agg(
          ci.item_json
          ORDER BY ci.order_index, (ci.item_json->>'name')
        ) FILTER (WHERE ci.item_json IS NOT NULL),
        '[]'::jsonb
      ) as items
    from pap.templateaspect ta
    left join combined_items ci on ci.aspect_id = ta.aspect_id
    where ta.template_id = (select template_id from a)
    group by ta.aspect_id
  )
  -- Final Result
  select jsonb_build_object(
    'appraisal_id', a.appraisal_id,
    'status', a.dyn_stage,
    'employee', row_to_json(emp),
    'period', row_to_json(per),
    'aspects', (select coalesce(jsonb_agg(jsonb_build_object(
                  'aspect_id', x.aspect_id,
                  'name', x.name,
                  'aspect_weight', x.weight,
                  'items', x.items
                ) order by x.order_index), '[]'::jsonb) from aspects x)
  ) into v_out
  from a, emp, per;

  return v_out;
end;
$$;

--
-- TOC entry 613 (class 1255 OID 80245)
-- Name: plusone_decide(bigint, text, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.plusone_decide(p_appraisal_id bigint, p_decision text, p_comment text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_new_plan_status text;
BEGIN
  IF NOT has_role('superior_plus_one') THEN
    RAISE EXCEPTION 'Forbidden: This action can only be performed by a Superior+1.';
  END IF;

  -- Validasi Input
  IF p_decision NOT IN ('approve', 'request_changes') THEN
    RAISE EXCEPTION 'Invalid decision provided: %', p_decision;
  END IF;

  -- Tentukan status baru berdasarkan keputusan
  v_new_plan_status := CASE
    WHEN p_decision = 'approve' THEN 'approved'
    ELSE 'returned'
  END;

  -- Update tabel appraisal dengan status, catatan, dan ID reviewer
  UPDATE pap.appraisal
  SET
    plan_status = v_new_plan_status,
    plan_reviewed_at = now(),
    plan_review_note = nullif(trim(p_comment), ''),
    plan_reviewed_by = current_employee_id()
  WHERE appraisal_id = p_appraisal_id;

  -- Simpan jejak keputusan di tabel plusone_decision
  INSERT INTO pap.plusone_decision(appraisal_id, decision, comment)
  VALUES (p_appraisal_id, p_decision, nullif(trim(p_comment), ''));

END;
$$;

--
-- TOC entry 661 (class 1255 OID 91750)
-- Name: plusone_decide_plan_rr(bigint, text, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.plusone_decide_plan_rr(p_appraisal_id bigint, p_action text, p_note text DEFAULT ''::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare
  v_me bigint;
  v_emp bigint;
begin
  -- siapa saya?
  select u.employee_id into v_me
  from pap."User" u
  where u.auth_user_id = auth.uid();
  if v_me is null then
    raise exception 'Unknown current user';
  end if;

  -- ambil employee dari appraisal
  select a.employee_id into v_emp
  from pap.appraisal a
  where a.appraisal_id = p_appraisal_id;
  if v_emp is null then
    raise exception 'Appraisal % not found', p_appraisal_id;
  end if;

  -- saya harus plus-one yg valid
  if not exists (
    select 1
    from pap.reportrel r
    where r.employee_id = v_emp
      and r.superior_plus1_id = v_me
      and r.valid_to is null
  ) then
    raise exception 'Forbidden: you are not the Plus-One for this employee';
  end if;

  if p_action = 'request_changes' then
    update pap.appraisal
    set plan_status       = 'returned',
        plan_review_note  = coalesce(p_note,''),
        plan_reviewed_at  = now(),
        plan_reviewed_by  = v_me,
        updated_at        = now()
    where appraisal_id = p_appraisal_id;

    return;
  end if;

  if p_action = 'approve' then
    -- salin item dari plan_item ke staffcustomsubaspect (UPSERT anti-duplikat)
    insert into pap.staffcustomsubaspect
      (dynamic_id, appraisal_id, aspect_id, name, description, weight,
       score_self, comment_self, score_superior, comment_superior,
       scored_at_superior, score_superior_plus_1, comment_superior_plus_1,
       scored_at_superior_plus_1, created_at, updated_at)
    select
      gen_random_uuid(),
      a.appraisal_id,
      pi.aspect_id,
      pi.sub_name,
      pi.description,
      coalesce(pi.weight,0),
      null, null, null, null, null, null, null, null, now(), now()
    from pap.appraisal a
    join pap.plan p            on p.period_id   = a.period_id and p.employee_id = a.employee_id
    join pap.plan_item pi      on pi.plan_id    = p.plan_id
    where a.appraisal_id = p_appraisal_id
      -- hanya yang belum ada di staffcustomsubaspect:
      and not exists (
        select 1
        from pap.staffcustomsubaspect scs
        where scs.appraisal_id = a.appraisal_id
          and scs.aspect_id    = pi.aspect_id
          and scs.name         = pi.sub_name
      );

    -- set status Approved agar tidak muncul lagi di daftar early review
    update pap.appraisal
    set plan_status       = 'approved',
        plan_review_note  = coalesce(p_note,''),
        plan_reviewed_at  = now(),
        plan_reviewed_by  = v_me,
        updated_at        = now()
    where appraisal_id = p_appraisal_id;

    return;
  end if;

  raise exception 'Unknown action: %', p_action;
end;
$$;

--
-- TOC entry 456 (class 1255 OID 90228)
-- Name: plusone_decide_scoring_rr(bigint, text, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.plusone_decide_scoring_rr(p_appraisal_id bigint, p_action text, p_note text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_me uuid := auth.uid();
BEGIN
  IF p_action NOT IN ('approve','request_changes') THEN
    RAISE EXCEPTION 'Invalid action %', p_action;
  END IF;

  -- catat keputusan
  INSERT INTO pap.plusone_decision(appraisal_id, decided_by, decision, comment)
  VALUES (p_appraisal_id, v_me, p_action, p_note);

  -- update status appraisal
  UPDATE pap.appraisal
  SET plusone_status  = CASE WHEN p_action='approve' THEN 'approved' ELSE 'returned' END,
      plusone_note    = COALESCE(p_note, plusone_note),
      plusone_decided_at = now(),
      updated_at      = now()
  WHERE appraisal_id = p_appraisal_id;
END;
$$;

--
-- TOC entry 611 (class 1255 OID 92958)
-- Name: plusone_get_plan_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.plusone_get_plan_rr(p_appraisal_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare
  v_can record;
  v_json jsonb;
begin
  perform pap.dyn_ensure_current_stage(p_appraisal_id);

  -- cek akses +1 (logika tetap lewat dyn_stage_access agar konsisten)
  select *
    into v_can
  from pap.dyn_stage_access(p_appraisal_id);

  if v_can is null or v_can.can_view is false then
    raise exception 'Forbidden' using errcode = '42501';
  end if;

  v_json := pap.plan_build_json(p_appraisal_id);
  if v_json is null then
    raise exception 'Appraisal % not found', p_appraisal_id using errcode = 'P0001';
  end if;

  return v_json;
end;
$$;

--
-- TOC entry 639 (class 1255 OID 101057)
-- Name: plusone_get_scoring_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.plusone_get_scoring_rr(p_appraisal_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$DECLARE
  v_emp_id bigint;

v_app_scoring pap.appraisal % ROWTYPE;

v_me bigint;

v_plan_app_id bigint;

v_json jsonb;

v_disciplinary jsonb;

BEGIN
  SELECT * INTO v_app_scoring FROM pap.appraisal a WHERE a.appraisal_id = p_appraisal_id;
  IF v_app_scoring.appraisal_id IS NULL THEN RAISE EXCEPTION 'Appraisal not found'; END IF;

  -- Ambil Disciplinary Record
  SELECT to_jsonb(nsr.*) INTO v_disciplinary
  FROM pap.nonstaffrecord nsr
  WHERE nsr.appraisal_id = p_appraisal_id;

  v_me := current_employee_id();

  IF NOT EXISTS (
    SELECT 1 FROM pap.reportrel r
    WHERE r.employee_id = v_app_scoring.employee_id
      AND r.valid_to IS NULL
      AND r.superior_plus1_id = v_me
  ) THEN
    RAISE EXCEPTION 'Forbidden: You are not the designated Superior+1.';
  END IF;

  v_plan_app_id := get_plan_appraisal_id_for_scoring(p_appraisal_id);

  SELECT jsonb_build_object(
      'appraisal_id', v_app_scoring.appraisal_id,
      'employee', jsonb_build_object(
          'employee_id', u.employee_id,
          'name', COALESCE(u.name, au.email, 'Unknown'),
          'position', COALESCE(u.position,'-'),
          'department', COALESCE(ou.name,'-')
      ),
      'period', jsonb_build_object('period_id', p.period_id, 'label', COALESCE(p.name, p.period)),
      'overall_comment_self', v_app_scoring.self_overall_comment,
      'overall_comment_superior', v_app_scoring.superior_overall_comment,
      'overall_comment_plusone', v_app_scoring.plusone_note,
      'disciplinary_record', v_disciplinary,
      'aspects', COALESCE((
        SELECT jsonb_agg(ax.data ORDER BY (ax.data->>'order_index')::int)
        FROM (
          SELECT jsonb_build_object(
            'aspect_id', ta.aspect_id, 'name', ta.name, 'order_index', ta.order_index,
            'items', COALESCE((
              SELECT jsonb_agg(it.item ORDER BY it.source, it.name)
              FROM (
                -- FIXED
                SELECT jsonb_build_object(
                  'source', 'fixed', 'subaspect_id', ts.subaspect_id, 'name', ts.name,
                  'description_self', ar.description_self,
                  'score_self', ar.score_self, 'comment_self', ar.comment_self,
                  'score_superior', ar.score_superior, 'comment_superior', ar.comment_superior,
                  'score_superior_plus_1', ar.score_superior_plus_1, 'comment_superior_plus_1', ar.comment_superior_plus_1,
                  'weight', ts.weight
                ) AS item, 'fixed' as source, ts.name as name
                FROM pap.templatesubaspect ts
                LEFT JOIN pap.appraisalresponse ar ON ar.subaspect_id = ts.subaspect_id AND ar.appraisal_id = p_appraisal_id
                WHERE ts.aspect_id = ta.aspect_id
                UNION ALL
                -- CUSTOM
                SELECT jsonb_build_object(
                  'source', 'custom', 'dynamic_id', scs_plan.dynamic_id, 'name', scs_plan.name,
                  'description_self', scs_plan.description,
                  'score_self', scs_plan.score_self, 'comment_self', scs.comment_self,
                  'score_superior', scs.score_superior, 'comment_superior', scs.comment_superior,
                  'score_superior_plus_1', scs.score_superior_plus_1, 'comment_superior_plus_1', scs.comment_superior_plus_1,
                  'weight', scs_plan.weight
                ) AS item, 'custom' as source, scs_plan.name as name
                FROM pap.staffcustomsubaspect scs_plan
                LEFT JOIN pap.staffcustomsubaspect scs ON scs.dynamic_id = scs_plan.dynamic_id
                     AND scs.appraisal_id = CASE WHEN v_plan_app_id = p_appraisal_id THEN p_appraisal_id ELSE v_plan_app_id END
                WHERE v_plan_app_id IS NOT NULL
                  AND scs_plan.appraisal_id = v_plan_app_id
                  AND scs_plan.aspect_id = ta.aspect_id
              ) it
            ), '[]'::jsonb)
          ) AS data
          FROM pap.templateaspect ta WHERE ta.template_id = v_app_scoring.template_id
        ) ax
      ), '[]'::jsonb)
    ) INTO v_json
  FROM pap.appraisal a
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap."User" u ON u.employee_id = v_app_scoring.employee_id
  LEFT JOIN auth.users au ON au.id = u.auth_user_id
  LEFT JOIN pap.organizational_unit ou ON ou.unit_id = u.unit_id
  WHERE a.appraisal_id = p_appraisal_id;

  IF v_json IS NULL THEN RAISE EXCEPTION 'Data construction failed (Result is NULL).'; END IF;
  RETURN v_json;
END;

$$;

--
-- TOC entry 489 (class 1255 OID 135838)
-- Name: plusone_list_all_pending_rr(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.plusone_list_all_pending_rr() RETURNS TABLE(appraisal_id bigint, employee_name text, employee_position text, period_label text, submitted_at timestamp with time zone, kind text, status text)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
  RETURN QUERY
  WITH me AS ( SELECT pap.current_employee_id() AS id ),
  base AS (
    SELECT
      a.appraisal_id,
      COALESCE(u.name, au.email, 'Unknown')::text AS employee_name,
      COALESCE(u.position,'-')::text AS employee_position,
      p.name::text AS period_label,
      COALESCE(
        CASE
           WHEN pap.stage_kind(a.dyn_stage) = 'plan' THEN a.plan_submitted_at
           ELSE a.scoring_submitted_at
        END,
        a.updated_at,
        now()
      ) AS submitted_at,
      pap.stage_kind(a.dyn_stage)::text AS kind,
      a.dyn_stage::text AS status
    FROM pap.appraisal a
    JOIN pap."User" u ON u.employee_id = a.employee_id
    LEFT JOIN auth.users au ON au.id = u.auth_user_id
    JOIN pap.appraisalperiod p ON p.period_id = a.period_id
    JOIN pap.reportrel rr ON rr.employee_id = a.employee_id AND rr.valid_to IS NULL
    JOIN me ON TRUE
    WHERE rr.superior_plus1_id = me.id
      AND a.dyn_stage IN ('plan_review_plusone', 'scoring_plusone')
  ) SELECT * FROM base ORDER BY submitted_at DESC NULLS LAST;
END;
$$;

--
-- TOC entry 549 (class 1255 OID 78912)
-- Name: plusone_list_pending_reviews(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.plusone_list_pending_reviews() RETURNS TABLE(appraisal_id bigint, employee_name text, employee_position text, period_label text, plan_submitted_at timestamp with time zone, status text)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_my_emp_id bigint;
BEGIN
  v_my_emp_id := current_employee_id();

  RETURN QUERY
  SELECT
    a.appraisal_id,
    -- Ambil email dari tabel auth.users (aliased as au)
    coalesce(u.name, au.email) AS employee_name,
    u.position AS employee_position,
    p.name AS period_label,
    a.plan_submitted_at,
    a.plan_status AS status
  FROM pap.appraisal a
  JOIN pap."User" u ON u.employee_id = a.employee_id
  -- Tambahkan JOIN ke tabel auth.users
  JOIN auth.users au ON u.auth_user_id = au.id
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  JOIN pap.reportrel rr ON rr.employee_id = a.employee_id
  WHERE
    rr.superior_plus1_id = v_my_emp_id
    AND rr.valid_to IS NULL
    AND a.plan_status = 'submitted'
  ORDER BY
    a.plan_submitted_at ASC;
END;
$$;

--
-- TOC entry 689 (class 1255 OID 91666)
-- Name: plusone_list_reviews_rr(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.plusone_list_reviews_rr() RETURNS TABLE(appraisal_id bigint, employee_name text, period_label text, period_kind text, submitted_at timestamp with time zone, status text)
    LANGUAGE sql
    AS $$
  SELECT a.appraisal_id, u.name AS employee_name,
         p.name AS period_label,
         CASE WHEN p.plan_edit THEN 'early' ELSE 'scoring' END AS period_kind,
         CASE WHEN p.plan_edit THEN a.plan_submitted_at ELSE a.score_submitted_at END AS submitted_at,
         'submitted'::text AS status
  FROM pap.appraisal a
  JOIN pap."User" u ON u.employee_id = a.employee_id
  JOIN pap.appraisalperiod p ON p.period_id = a.period_id
  WHERE a.plusone_status = 'waiting'
  ORDER BY submitted_at NULLS LAST, employee_name;
$$;

--
-- TOC entry 557 (class 1255 OID 111744)
-- Name: rbac_get_user_roles_by_employee(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rbac_get_user_roles_by_employee(p_employee_id bigint) RETURNS text[]
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
  RETURN COALESCE(
    (SELECT array_agg(ra.role)
     FROM pap.roleassignment ra
     WHERE ra.employee_id = p_employee_id),
    ARRAY[]::text[]
  );
END;
$$;

--
-- TOC entry 556 (class 1255 OID 111885)
-- Name: rbac_list_roles(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rbac_list_roles() RETURNS TABLE(role_code text, name text)
    LANGUAGE sql STABLE
    AS $$
  select r.role_code, coalesce(r.role_name, r.role_code) as name
  from pap.dyn_role r
  order by r.role_code;
$$;

--
-- TOC entry 493 (class 1255 OID 111743)
-- Name: rbac_set_user_roles_by_employee(bigint, text[]); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rbac_set_user_roles_by_employee(p_employee_id bigint, p_roles text[]) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
  -- Hapus semua peran lama dari 'roleassignment'
  DELETE FROM pap.roleassignment ra
  WHERE ra.employee_id = p_employee_id;

  --  Sisipkan peran baru ke 'roleassignment'
  IF array_length(p_roles, 1) > 0 THEN
    INSERT INTO pap.roleassignment (employee_id, role)
    SELECT p_employee_id, unnest(p_roles);
  END IF;

END;
$$;

--
-- TOC entry 643 (class 1255 OID 121005)
-- Name: reportrel_get_current_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.reportrel_get_current_rr(p_employee_id bigint) RETURNS TABLE(employee_id bigint, direct_superior_id bigint, superior_plus1_id bigint)
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
  SELECT r.employee_id, r.direct_superior_id, r.superior_plus1_id
  FROM pap.reportrel r
  WHERE r.employee_id = p_employee_id AND r.valid_to IS NULL
  LIMIT 1;
$$;

--
-- TOC entry 509 (class 1255 OID 121028)
-- Name: reportrel_set_supervisors_rr(bigint, bigint, bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.reportrel_set_supervisors_rr(p_employee_id bigint, p_direct_id bigint, p_plusone_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
BEGIN
  --  Tutup relasi lama yang valid (jika berbeda)
  UPDATE pap.reportrel
  SET valid_to = current_date
  WHERE employee_id = p_employee_id
    AND valid_to IS NULL
    AND (
      direct_superior_id IS DISTINCT FROM p_direct_id
      OR superior_plus1_id IS DISTINCT FROM p_plusone_id
    );

  --  Buka relasi baru (hanya jika tidak ada relasi aktif yang identik)
  INSERT INTO pap.reportrel(employee_id, direct_superior_id, superior_plus1_id, valid_from, valid_to)
  SELECT p_employee_id, p_direct_id, p_plusone_id, current_date, null
  WHERE NOT EXISTS (
    SELECT 1 FROM pap.reportrel
    WHERE employee_id = p_employee_id
      AND valid_to IS NULL
      AND direct_superior_id IS NOT DISTINCT FROM p_direct_id
      AND superior_plus1_id IS NOT DISTINCT FROM p_plusone_id
  );
END;
$$;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 397 (class 1259 OID 17538)
-- Name: staffcustomsubaspect; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 677 (class 1255 OID 70928)
-- Name: rpc_add_staff_custom(bigint, uuid, text, text, numeric); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_add_staff_custom(p_appraisal_id bigint, p_aspect_id uuid, p_name text, p_description text, p_weight numeric DEFAULT NULL::numeric) RETURNS pap.staffcustomsubaspect
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare
  v_row staffcustomsubaspect;
begin
  insert into pap.staffcustomsubaspect(appraisal_id, aspect_id, name, description, weight)
  values (p_appraisal_id, p_aspect_id, trim(p_name), nullif(p_description, ''), coalesce(p_weight, 0))
  returning * into v_row;

  return v_row;

exception
  when unique_violation then
    raise exception 'An item with the same name already exists for this aspect';
end
$$;

--
-- TOC entry 453 (class 1255 OID 26170)
-- Name: rpc_delete_staff_custom(bigint, uuid, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_delete_staff_custom(p_appraisal_id bigint, p_aspect_id uuid, p_name text) RETURNS void
    LANGUAGE plpgsql
    AS $$
begin
  delete from pap.staffcustomsubaspect
  where appraisal_id = p_appraisal_id
    and aspect_id    = p_aspect_id
    and name         = p_name;
end;
$$;

--
-- TOC entry 618 (class 1255 OID 72100)
-- Name: rpc_review_early_plan_approve(bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_review_early_plan_approve(p_appraisal_id bigint, p_note text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare v_reviewer int; v_stat text;
begin
  v_reviewer := fn_my_employee_id();
  -- validasi reviewer adalah plus-one dari pemilik appraisal
  perform 1
  from appraisal a
  join reportrel r on r.employee_id = a.employee_id
  where a.appraisal_id = p_appraisal_id and r.superior_plus1_id = v_reviewer;
  if not found then raise exception 'not plus-one reviewer'; end if;

  select plan_status into v_stat from appraisal where appraisal_id = p_appraisal_id for update;
  if v_stat <> 'submitted' then raise exception 'status must be submitted'; end if;

  update appraisal
     set plan_status = 'approved',
         plan_reviewed_at = now(),
         plan_review_note = p_note,
         plan_reviewed_by = v_reviewer
   where appraisal_id = p_appraisal_id;
end $$;

--
-- TOC entry 660 (class 1255 OID 72101)
-- Name: rpc_review_early_plan_return(bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_review_early_plan_return(p_appraisal_id bigint, p_note text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare v_reviewer int; v_stat text;
begin
  v_reviewer := fn_my_employee_id();
  perform 1
  from appraisal a
  join reportrel r on r.employee_id = a.employee_id
  where a.appraisal_id = p_appraisal_id and r.superior_plus1_id = v_reviewer;
  if not found then raise exception 'not plus-one reviewer'; end if;

  select plan_status into v_stat from appraisal where appraisal_id = p_appraisal_id for update;
  if v_stat <> 'submitted' then raise exception 'status must be submitted'; end if;

  update appraisal
     set plan_status = 'returned',
         plan_reviewed_at = now(),
         plan_review_note = coalesce(p_note,'Please revise'),
         plan_reviewed_by = v_reviewer
   where appraisal_id = p_appraisal_id;
end $$;

--
-- TOC entry 548 (class 1255 OID 26167)
-- Name: rpc_set_ds_response(bigint, uuid, numeric, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_set_ds_response(p_appraisal_id bigint, p_subaspect_id uuid, p_score numeric, p_comment text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql
    AS $$
begin
  insert into pap.appraisalresponse(
    appraisal_id, subaspect_id,
    score_superior, comment_superior, updated_at
  )
  values (p_appraisal_id, p_subaspect_id, p_score, p_comment, now())
  on conflict (appraisal_id, subaspect_id)
  do update set
    score_superior   = excluded.score_superior,
    comment_superior = excluded.comment_superior,
    updated_at       = now();
end;
$$;

--
-- TOC entry 656 (class 1255 OID 139905)
-- Name: rpc_set_plusone_custom(bigint, uuid, numeric, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_set_plusone_custom(p_appraisal_id bigint, p_dynamic_id uuid, p_score numeric, p_comment text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
  UPDATE pap.staffcustomsubaspect
  SET
    score_superior_plus_1 = p_score,
    comment_superior_plus_1 = p_comment,
    plusone_editor_id = pap.current_employee_id(),
    updated_at = now()
  WHERE dynamic_id = p_dynamic_id;
END;
$$;

--
-- TOC entry 624 (class 1255 OID 139904)
-- Name: rpc_set_plusone_response(bigint, uuid, numeric, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_set_plusone_response(p_appraisal_id bigint, p_subaspect_id uuid, p_score numeric, p_comment text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
  INSERT INTO pap.appraisalresponse (
    appraisal_id, subaspect_id,
    score_superior_plus_1, comment_superior_plus_1,
    plusone_editor_id, updated_at
  )
  VALUES (
    p_appraisal_id, p_subaspect_id,
    p_score, p_comment,
    pap.current_employee_id(), now()
  )
  ON CONFLICT (appraisal_id, subaspect_id)
  DO UPDATE SET
    score_superior_plus_1 = EXCLUDED.score_superior_plus_1,
    comment_superior_plus_1 = EXCLUDED.comment_superior_plus_1,
    plusone_editor_id = EXCLUDED.plusone_editor_id,
    updated_at = now();
END;
$$;

--
-- TOC entry 524 (class 1255 OID 81452)
-- Name: rpc_set_self_custom(bigint, uuid, text, numeric, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_set_self_custom(p_appraisal_id bigint, p_aspect_id uuid, p_name text, p_score numeric, p_comment text) RETURNS void
    LANGUAGE plpgsql
    AS $$
declare
  v_emp bigint := current_employee_id();
  v_row pap.staffcustomsubaspect%rowtype;
begin
  select s.* into v_row
  from pap.staffcustomsubaspect s
  join pap.appraisal a on a.appraisal_id = s.appraisal_id
  where s.appraisal_id = p_appraisal_id
    and s.aspect_id    = p_aspect_id
    and s.name         = p_name
    and a.employee_id  = v_emp
  limit 1;

  if v_row.appraisal_id is null then
    raise exception 'custom item not found or not yours';
  end if;

  update pap.staffcustomsubaspect
     set score_self   = p_score,
         comment_self = nullif(p_comment,''),
         updated_at   = now()
   where appraisal_id = v_row.appraisal_id
     and aspect_id    = v_row.aspect_id
     and name         = v_row.name;
end; $$;

--
-- TOC entry 491 (class 1255 OID 96608)
-- Name: rpc_set_self_custom(bigint, uuid, text, numeric, text, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_set_self_custom(p_appraisal_id bigint, p_aspect_id uuid, p_name text, p_score numeric, p_comment text, p_description text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
declare
  v_emp        bigint := current_employee_id();
  v_row        pap.staffcustomsubaspect%rowtype;
  v_target_app bigint := p_appraisal_id;  -- default: pakai appraisal_id yang dikirim
begin
  if p_score is null or nullif(trim(p_comment),'') is null then
    raise exception 'score and comment are required';
  end if;

  --  Coba cari item custom di appraisal yang dikirim
  select s.* into v_row
  from pap.staffcustomsubaspect s
  join pap.appraisal a on a.appraisal_id = s.appraisal_id
  where s.appraisal_id = v_target_app
    and s.aspect_id    = p_aspect_id
    and s.name         = p_name
    and a.employee_id  = v_emp
  limit 1;

  --  Kalau tidak ketemu, kemungkinan kita sedang di halaman Scoring.
  --    Redirect ke appraisal Early Plan (approved) tahun yang sama.
  if not found then
    v_target_app := pap.get_plan_appraisal_id_for_scoring(p_appraisal_id);

    if v_target_app is null then
      raise exception 'custom item not found or not yours';
    end if;

    select s.* into v_row
    from pap.staffcustomsubaspect s
    join pap.appraisal a on a.appraisal_id = s.appraisal_id
    where s.appraisal_id = v_target_app
      and s.aspect_id    = p_aspect_id
      and s.name         = p_name
      and a.employee_id  = v_emp
    limit 1;

    if not found then
      raise exception 'custom item not found or not yours';
    end if;
  end if;

  --  Update nilai self (tanpa ubah struktur/bobot)
  update pap.staffcustomsubaspect
     set score_self   = p_score,
         comment_self = nullif(p_comment,''),
         description  = coalesce(p_description, description),
         updated_at   = now()
   where appraisal_id = v_row.appraisal_id
     and aspect_id    = v_row.aspect_id
     and name         = v_row.name;
end
$$;

--
-- TOC entry 684 (class 1255 OID 26166)
-- Name: rpc_set_self_response(bigint, uuid, numeric, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_set_self_response(p_appraisal_id bigint, p_subaspect_id uuid, p_score numeric, p_comment text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql
    AS $$
begin
  insert into pap.appraisalresponse(
    appraisal_id, subaspect_id,
    score_self, comment_self, updated_at
  )
  values (p_appraisal_id, p_subaspect_id, p_score, p_comment, now())
  on conflict (appraisal_id, subaspect_id)
  do update set
    score_self   = excluded.score_self,
    comment_self = excluded.comment_self,
    updated_at   = now();
end;
$$;

--
-- TOC entry 492 (class 1255 OID 82772)
-- Name: rpc_set_self_response(bigint, uuid, numeric, text, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_set_self_response(p_appraisal_id bigint, p_subaspect_id uuid, p_score numeric, p_comment text, p_description text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$BEGIN
  INSERT INTO pap.appraisalresponse(
    appraisal_id, subaspect_id,
    score_self, comment_self, description_self,
    created_at, updated_at
  )
  VALUES (
    p_appraisal_id, p_subaspect_id,
    p_score, nullif(p_comment,''), nullif(p_description,''),
    now(), now()
  )
  ON CONFLICT (appraisal_id, subaspect_id)
  DO UPDATE SET
    score_self       = EXCLUDED.score_self,
    comment_self     = EXCLUDED.comment_self,
    description_self = COALESCE(EXCLUDED.description_self, pap.appraisalresponse.description_self),
    updated_at       = now();
END;
$$;

--
-- TOC entry 640 (class 1255 OID 26168)
-- Name: rpc_set_sp1_response(bigint, uuid, numeric); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_set_sp1_response(p_appraisal_id bigint, p_subaspect_id uuid, p_score numeric) RETURNS void
    LANGUAGE plpgsql
    AS $$
begin
  insert into pap.appraisalresponse(
    appraisal_id, subaspect_id,
    score_superior_plus_1, updated_at
  )
  values (p_appraisal_id, p_subaspect_id, p_score, now())
  on conflict (appraisal_id, subaspect_id)
  do update set
    score_superior_plus_1 = excluded.score_superior_plus_1,
    updated_at            = now();
end;
$$;

--
-- TOC entry 504 (class 1255 OID 88932)
-- Name: rpc_set_superior_response(bigint, text, uuid, numeric, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_set_superior_response(p_appraisal_id bigint, p_source text, p_id uuid, p_score numeric, p_comment text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_owner_id bigint;
  v_me       bigint;
BEGIN
  SELECT employee_id INTO v_owner_id
  FROM pap.appraisal
  WHERE appraisal_id = p_appraisal_id;

  IF v_owner_id IS NULL THEN
    RAISE EXCEPTION 'Appraisal not found';
  END IF;

  SELECT employee_id INTO v_me
  FROM pap."User" WHERE auth_user_id = auth.uid();

  IF NOT EXISTS (
    SELECT 1 FROM pap.reportrel
    WHERE employee_id = v_owner_id AND valid_to IS NULL AND direct_superior_id = v_me
  ) THEN
    RAISE EXCEPTION 'Forbidden';
  END IF;

  IF p_source = 'fixed' THEN
    UPDATE pap.appraisalresponse
       SET score_superior = p_score,
           comment_superior = p_comment,
           updated_at = now()
     WHERE appraisal_id = p_appraisal_id
       AND subaspect_id  = p_id;

    IF NOT FOUND THEN
      -- ensure row exists if employee had no draft row yet
      INSERT INTO pap.appraisalresponse(appraisal_id, subaspect_id, score_superior, comment_superior, created_at, updated_at)
      VALUES (p_appraisal_id, p_id, p_score, p_comment, now(), now())
      ON CONFLICT (appraisal_id, subaspect_id) DO UPDATE
        SET score_superior = EXCLUDED.score_superior,
            comment_superior = EXCLUDED.comment_superior,
            updated_at = now();
    END IF;

  ELSIF p_source = 'custom' THEN
    UPDATE pap.staffcustomsubaspect
       SET score_superior = p_score,
           comment_superior = p_comment,
           updated_at = now()
     WHERE appraisal_id = p_appraisal_id
       AND dynamic_id    = p_id;

  ELSE
    RAISE EXCEPTION 'Unknown source %', p_source;
  END IF;
END;
$$;

--
-- TOC entry 616 (class 1255 OID 70844)
-- Name: rpc_submit_early_plan(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_submit_early_plan(p_appraisal_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare v_emp int; v_stat text;
begin
  select employee_id, plan_status into v_emp, v_stat
  from appraisal where appraisal_id = p_appraisal_id for update;
  if v_emp is distinct from fn_my_employee_id() then
    raise exception 'not owner';
  end if;
  if v_stat <> 'draft' and v_stat <> 'returned' then
    raise exception 'cannot submit from status %', v_stat;
  end if;

  update appraisal
    set plan_status = 'submitted',
        plan_submitted_at = now()
  where appraisal_id = p_appraisal_id;
end $$;

--
-- TOC entry 559 (class 1255 OID 88954)
-- Name: rpc_submit_superior_scoring(bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_submit_superior_scoring(p_appraisal_id bigint, p_overall_comment text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_owner_id bigint;
  v_me       bigint;
BEGIN
  SELECT employee_id INTO v_owner_id
  FROM pap.appraisal
  WHERE appraisal_id = p_appraisal_id;
  IF v_owner_id IS NULL THEN
    RAISE EXCEPTION 'Appraisal not found';
  END IF;
  SELECT employee_id INTO v_me
  FROM pap."User" WHERE auth_user_id = auth.uid();
  IF NOT EXISTS (
    SELECT 1 FROM pap.reportrel
    WHERE employee_id = v_owner_id AND valid_to IS NULL AND direct_superior_id = v_me
  ) THEN
    RAISE EXCEPTION 'Forbidden';
  END IF;
  UPDATE pap.appraisal
     SET superior_overall_comment = COALESCE(p_overall_comment, superior_overall_comment),
         -- superior_scored_at       = now(), -- <-- KOLOM INI TIDAK ADA
         updated_at               = now()
   WHERE appraisal_id = p_appraisal_id;
END;
$$;

--
-- TOC entry 562 (class 1255 OID 122212)
-- Name: rpc_upsert_staff_custom(bigint, uuid, text, numeric, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_upsert_staff_custom(p_appraisal_id bigint, p_aspect_id uuid, p_name text, p_weight numeric, p_description text) RETURNS pap.staffcustomsubaspect
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pap'
    AS $$
declare
  v_row pap.staffcustomsubaspect;
begin
  insert into pap.staffcustomsubaspect(appraisal_id, aspect_id, name, description, weight, updated_at)
  values (p_appraisal_id, p_aspect_id, trim(p_name), nullif(p_description,''), coalesce(p_weight,0), now())
  on conflict (appraisal_id, aspect_id, name)
  do update set
    description = excluded.description,
    weight      = excluded.weight,
    updated_at  = now()
  returning * into v_row;

  return v_row;
end
$$;

--
-- TOC entry 551 (class 1255 OID 70822)
-- Name: rpc_validate_custom_weights(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.rpc_validate_custom_weights(p_appraisal_id bigint) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
declare
  rec record;
  issues jsonb := '[]'::jsonb;
  ok boolean := true;
  epsilon numeric := 0.001; -- Toleransi untuk perbandingan float
begin
  for rec in
    select
      ta.aspect_id,
      ta.name,
      ta.weight::numeric as aspect_weight,
      coalesce(s.custom_total, 0)::numeric as custom_total
    from pap.appraisal a
    join pap.templateaspect ta
      on ta.template_id = a.template_id
    left join (
      select aspect_id, sum(weight)::numeric as custom_total
      from pap.staffcustomsubaspect
      where appraisal_id = p_appraisal_id
      group by aspect_id
    ) s on s.aspect_id = ta.aspect_id
    where a.appraisal_id = p_appraisal_id
      and (coalesce(ta.editable_staff,false) or coalesce(ta.editable_nonstaff,false))
  loop
    --  Gunakan toleransi (epsilon) saat membandingkan
    if abs(rec.custom_total - rec.aspect_weight) > epsilon then
      ok := false;
      issues := issues || jsonb_build_array(
        jsonb_build_object(
          'aspect_id',   rec.aspect_id,
          'aspect_name', rec.name,
          'expected',    rec.aspect_weight,
          'actual',      rec.custom_total
        )
      );
    end if;
  end loop;
  return jsonb_build_object('ok', ok, 'issues', issues);
end;
$$;

--
-- TOC entry 459 (class 1255 OID 81430)
-- Name: scoring_get_form_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.scoring_get_form_rr(p_appraisal_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$declare
  v_emp bigint := current_employee_id();

v_app record;

v_aspects jsonb;

v_plan_app bigint;

v_disciplinary jsonb;

begin
  select a.appraisal_id, a.employee_id, a.template_id,
         p.period_id, coalesce(p.name, p.period) as period_label,
         a.plan_status, a.self_overall_comment
    into v_app
  from pap.appraisal a
  join pap.appraisalperiod p on p.period_id = a.period_id
  where a.appraisal_id = p_appraisal_id;
  if v_app.appraisal_id is null then raise exception 'appraisal not found'; end if;
  if v_app.employee_id is distinct from v_emp then raise exception 'not owner'; end if;
  -- Ambil Disciplinary Record
  SELECT to_jsonb(nsr.*) INTO v_disciplinary
  FROM pap.nonstaffrecord nsr
  WHERE nsr.appraisal_id = p_appraisal_id;
  -- plan appraisal yang approved untuk tahun yang sama
  v_plan_app := get_plan_appraisal_id_for_scoring(p_appraisal_id);
  v_aspects := (
    select coalesce(jsonb_agg(
      jsonb_build_object(
        'aspect_id',     ta.aspect_id,
        'name',          ta.name,
        'aspect_weight', ta.weight::numeric,
        'items', coalesce((
          select jsonb_agg(x order by (x->>'name'))
          from (
            -- fixed (tetap)
            select jsonb_build_object(
              'source',       'fixed',
              'subaspect_id', ts.subaspect_id,
              'name',         ts.name,
              'description',  null,
              'weight',       ts.weight::numeric,
              'score_self',   ar.score_self,
              'comment_self', ar.comment_self
            ) as x
            from pap.templatesubaspect ts
            left join pap.appraisalresponse ar
              on ar.appraisal_id = p_appraisal_id
             and ar.subaspect_id = ts.subaspect_id
            where ts.aspect_id = ta.aspect_id
            union all
            -- custom (diambil dari PLAN APPROVED, bukan appraisal scoring)
            select jsonb_build_object(
              'source',       'custom',
              'dynamic_id',   scs.dynamic_id,
              'name',         scs.name,
              'description',  scs.description,
              'weight',       scs.weight::numeric,
              'score_self',   scs.score_self,
              'comment_self', scs.comment_self
            ) as x
            from pap.staffcustomsubaspect scs
            where v_plan_app is not null
              and scs.appraisal_id = v_plan_app
              and scs.aspect_id    = ta.aspect_id
          ) q
        ), '[]'::jsonb)
      )
      order by ta.order_index
    ), '[]'::jsonb)
    from pap.templateaspect ta
    where ta.template_id = v_app.template_id
  );
  return jsonb_build_object(
    'appraisal_id', p_appraisal_id,
    'period',       v_app.period_label,
    'self_overall_comment', v_app.self_overall_comment,
    'disciplinary_record', v_disciplinary,
    'aspects',      v_aspects
  );
end$$;


--
-- TOC entry 395 (class 1259 OID 17483)
-- Name: appraisal; Type: TABLE; Schema: pap; Owner: -
--


--
-- TOC entry 413 (class 1259 OID 93000)
-- Name: scoring_items_vw; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.scoring_items_vw AS
 SELECT a.appraisal_id,
    ta.aspect_id,
    ta.name AS aspect_name,
    ta.weight AS aspect_weight,
    ta.order_index AS aspect_order,
    'fixed'::text AS source,
    ts.subaspect_id,
    NULL::uuid AS dynamic_id,
    ts.name AS item_name,
    NULL::text AS description_self,
    ts.weight AS item_weight,
    ar.score_self,
    ar.comment_self,
    ar.score_superior,
    ar.comment_superior,
    ts.order_index AS item_order
   FROM (((pap.appraisal a
     JOIN pap.templateaspect ta ON ((ta.template_id = a.template_id)))
     JOIN pap.templatesubaspect ts ON ((ts.aspect_id = ta.aspect_id)))
     LEFT JOIN pap.appraisalresponse ar ON (((ar.appraisal_id = a.appraisal_id) AND (ar.subaspect_id = ts.subaspect_id))))
UNION ALL
 SELECT a.appraisal_id,
    ta.aspect_id,
    ta.name AS aspect_name,
    ta.weight AS aspect_weight,
    ta.order_index AS aspect_order,
    'custom'::text AS source,
    NULL::uuid AS subaspect_id,
    scs.dynamic_id,
    scs.name AS item_name,
    scs.description AS description_self,
    scs.weight AS item_weight,
    scs.score_self,
    scs.comment_self,
    scs.score_superior,
    scs.comment_superior,
    1000 AS item_order
   FROM ((pap.appraisal a
     JOIN pap.staffcustomsubaspect scs ON ((scs.appraisal_id = a.appraisal_id)))
     JOIN pap.templateaspect ta ON ((ta.aspect_id = scs.aspect_id)));


--
-- TOC entry 631 (class 1255 OID 93026)
-- Name: scoring_items_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.scoring_items_rr(p_appraisal_id bigint) RETURNS SETOF pap.scoring_items_vw
    LANGUAGE sql STABLE
    AS $$
  select *
  from pap.scoring_items_vw
  where appraisal_id = p_appraisal_id
  order by aspect_order, item_order, item_name;
$$;

--
-- TOC entry 583 (class 1255 OID 81498)
-- Name: scoring_submit_self_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.scoring_submit_self_rr(p_appraisal_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
begin
  -- delegasi ke fungsi di atas agar perilaku konsisten
  perform pap.self_submit_scoring_rr(p_appraisal_id);
end
$$;

--
-- TOC entry 477 (class 1255 OID 96652)
-- Name: self_submit_scoring_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.self_submit_scoring_rr(p_appraisal_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
declare
  v_emp bigint := current_employee_id();
  v_owner bigint;
begin
  select employee_id into v_owner
  from pap.appraisal
  where appraisal_id = p_appraisal_id
  for update;

  if v_owner is null then
    raise exception 'appraisal not found';
  end if;
  if v_owner is distinct from v_emp then
    raise exception 'not owner';
  end if;

  update pap.appraisal
     set status = 'submitted',
         submitted_by_employee = true,
         updated_at = now()
   where appraisal_id = p_appraisal_id;
end
$$;

--
-- TOC entry 461 (class 1255 OID 79120)
-- Name: set_template_audit_fields(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.set_template_audit_fields() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_current_employee_id bigint;
BEGIN
  -- Dapatkan ID employee dari pengguna yang sedang login
  SELECT employee_id INTO v_current_employee_id
  FROM pap."User"
  WHERE auth_user_id = auth.uid()
  LIMIT 1;
  -- Jika ini adalah baris BARU , catat siapa pembuatnya
  IF (TG_OP = 'INSERT') THEN
    NEW.created_by := v_current_employee_id;
  END IF;
  -- Jika baris ini di-UPDATE, catat siapa yang mengedit dan kapan
  -- (Ini akan berfungsi untuk semua update, termasuk yang pertama kali)
  NEW.edited_by := v_current_employee_id;
  NEW.edited_at := now();

  RETURN NEW;
END;
$$;

--
-- TOC entry 659 (class 1255 OID 40786)
-- Name: set_template_edited(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.set_template_edited() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
begin
  new.edited_at := now();
  return new;
end $$;

--
-- TOC entry 606 (class 1255 OID 122042)
-- Name: stage_kind(text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.stage_kind(p_stage text) RETURNS text
    LANGUAGE sql IMMUTABLE
    AS $$
select case
         when p_stage ilike 'plan_%'      then 'plan'
         when p_stage ilike 'scoring_%'   then 'scoring'
         when p_stage ilike 'review_%'    then 'scoring'
         else 'other'
       end;
$$;

--
-- TOC entry 673 (class 1255 OID 101056)
-- Name: superior_get_scoring_rr(bigint); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.superior_get_scoring_rr(p_appraisal_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$DECLARE
  v_app pap.appraisal%ROWTYPE;

v_json jsonb;

v_plan_id bigint;

BEGIN
  SELECT * INTO v_app FROM pap.appraisal WHERE appraisal_id = p_appraisal_id;
  v_plan_id := pap.get_plan_appraisal_id_for_scoring(p_appraisal_id);

  SELECT jsonb_build_object(
      'appraisal_id', v_app.appraisal_id,
      'period', jsonb_build_object('label', (SELECT name FROM pap.appraisalperiod WHERE period_id = v_app.period_id)),
      'employee', (SELECT jsonb_build_object('name', name, 'position', position) FROM pap."User" WHERE employee_id = v_app.employee_id),

      'overall_comment_self', v_app.self_overall_comment,
      'overall_comment_superior', v_app.superior_overall_comment,

      'disciplinary_record', (SELECT to_jsonb(n.*) FROM pap.nonstaffrecord n WHERE n.appraisal_id = p_appraisal_id),
      'aspects', (
        SELECT jsonb_agg(jsonb_build_object(
            'aspect_id', ta.aspect_id, 'name', ta.name,
            'items', (
              SELECT jsonb_agg(item ORDER BY item->>'source', item->>'name') FROM (
                -- FIXED ITEMS (Ambil score_self & comment_self)
                SELECT jsonb_build_object(
                  'source', 'fixed', 'subaspect_id', ts.subaspect_id, 'name', ts.name,
                  'description_self', ar.description_self,
                  'score_self', ar.score_self,
                  'comment_self', ar.comment_self,
                  'score_superior', ar.score_superior,
                  'comment_superior', ar.comment_superior
                ) AS item
                FROM pap.templatesubaspect ts
                LEFT JOIN pap.appraisalresponse ar ON ar.subaspect_id = ts.subaspect_id AND ar.appraisal_id = p_appraisal_id
                WHERE ts.aspect_id = ta.aspect_id
                UNION ALL
                -- CUSTOM ITEMS
                SELECT jsonb_build_object(
                  'source', 'custom', 'dynamic_id', scs.dynamic_id, 'name', scs.name,
                  'description_self', scs.description,
                  'score_self', scs.score_self,
                  'comment_self', scs.comment_self,
                  'score_superior', scs.score_superior,
                  'comment_superior', scs.comment_superior
                ) AS item
                FROM pap.staffcustomsubaspect scs
                WHERE (v_plan_id IS NOT NULL AND scs.appraisal_id = v_plan_id)
                   OR (v_plan_id IS NULL AND scs.appraisal_id = p_appraisal_id)
                  AND scs.aspect_id = ta.aspect_id
              ) sub
            )
        ) ORDER BY ta.order_index)
        FROM pap.templateaspect ta WHERE ta.template_id = v_app.template_id
      )
  ) INTO v_json;
  RETURN v_json;
END;

$$;

--
-- TOC entry 515 (class 1255 OID 135816)
-- Name: superior_list_all_pending_rr(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.superior_list_all_pending_rr() RETURNS TABLE(appraisal_id bigint, employee_name text, employee_position text, period_label text, submitted_at timestamp with time zone, kind text, status text)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
  RETURN QUERY
  WITH me AS ( SELECT pap.current_employee_id() AS id ),
  base AS (
    SELECT
      a.appraisal_id,
      COALESCE(u.name, au.email, 'Unknown')::text AS employee_name,
      COALESCE(u.position,'-')::text AS employee_position,
      p.name::text AS period_label,
      COALESCE(
        CASE
           WHEN pap.stage_kind(a.dyn_stage) = 'plan' THEN a.plan_submitted_at
           ELSE a.scoring_submitted_at
        END,
        a.updated_at,
        now()
      ) AS submitted_at,
      pap.stage_kind(a.dyn_stage)::text AS kind,
      a.dyn_stage::text AS status
    FROM pap.appraisal a
    JOIN pap."User" u ON u.employee_id = a.employee_id
    LEFT JOIN auth.users au ON au.id = u.auth_user_id
    JOIN pap.appraisalperiod p ON p.period_id = a.period_id
    JOIN pap.reportrel rr ON rr.employee_id = a.employee_id AND rr.valid_to IS NULL
    JOIN me ON TRUE
    WHERE rr.direct_superior_id = me.id
      AND a.dyn_stage IN ('plan_review_direct', 'scoring_direct')
  ) SELECT * FROM base ORDER BY submitted_at DESC NULLS LAST;
END;
$$;

--
-- TOC entry 497 (class 1255 OID 88976)
-- Name: superior_list_scoring_pending_rr(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.superior_list_scoring_pending_rr() RETURNS TABLE(appraisal_id bigint, employee_name text, employee_position text, period_label text, submitted_at timestamp with time zone, status text)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
declare
  v_emp bigint;
begin
  -- siapa user sekarang (employee_id)
  select employee_id into v_emp
  from pap."User"
  where auth_user_id = auth.uid();

  if v_emp is null then
    raise exception 'not authenticated';
  end if;

  return query
  select
    a.appraisal_id,
    coalesce(u.name, au.email) as employee_name,
    coalesce(u.position, '')   as employee_position,
    p.name                     as period_label,

    /* submitted_at: best-effort timestamp ketika karyawan sudah submit */
    case
      when a.submitted_by_employee then
        coalesce(
          -- ambil waktu terakhir dari jawaban self fixed
          (select max(ar.updated_at) from pap.appraisalresponse ar
            where ar.appraisal_id = a.appraisal_id and ar.score_self is not null),
          -- atau dari custom
          (select max(scs.updated_at) from pap.staffcustomsubaspect scs
            where scs.appraisal_id = a.appraisal_id and scs.score_self is not null),
          -- fallback ke updated_at appraisal
          a.updated_at
        )
      else null
    end as submitted_at,

    'submitted'::text as status

  from pap.appraisal a
  join pap.appraisalperiod p on p.period_id = a.period_id
  join pap."User" u          on u.employee_id = a.employee_id
  join auth.users au            on au.id = u.auth_user_id
  join pap.reportrel r       on r.employee_id = a.employee_id
                               and r.valid_to is null
  where r.direct_superior_id = v_emp
    -- hanya yang sudah dikirim karyawan
    and coalesce(a.submitted_by_employee, false) = true
    and coalesce(a.submitted_by_superior, false) = false
  order by submitted_at desc nulls last, u.name;

end;
$$;

--
-- TOC entry 457 (class 1255 OID 139816)
-- Name: superior_set_response_rr(bigint, uuid, boolean, numeric, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.superior_set_response_rr(p_appraisal_id bigint, p_item_id uuid, p_is_custom boolean, p_score numeric, p_comment text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$DECLARE
  v_editor_id bigint := current_employee_id();
BEGIN
  IF NOT p_is_custom THEN
    -- FIXED ITEM
    INSERT INTO pap.appraisalresponse (
      appraisal_id, subaspect_id, score_superior, comment_superior, superior_editor_id, created_at, updated_at
    ) VALUES (
      p_appraisal_id, p_item_id, p_score, nullif(p_comment,''), v_editor_id, now(), now()
    )
    ON CONFLICT (appraisal_id, subaspect_id) DO UPDATE SET
      score_superior     = EXCLUDED.score_superior,
      comment_superior   = EXCLUDED.comment_superior,
      superior_editor_id = v_editor_id,
      updated_at         = now();
  ELSE
    -- CUSTOM ITEM
    UPDATE pap.staffcustomsubaspect
    SET
      score_superior = p_score,
      comment_superior = nullif(p_comment,''),
      superior_editor_id = v_editor_id,
      updated_at = now()
    WHERE dynamic_id = p_item_id;
  END IF;
END;

$$;

--
-- TOC entry 480 (class 1255 OID 91688)
-- Name: superior_submit_scoring_rr(bigint, text); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.superior_submit_scoring_rr(p_appraisal_id bigint, p_overall_comment text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_emp_id bigint;
  v_me     bigint;
BEGIN
  SELECT a.employee_id INTO v_emp_id
  FROM pap.appraisal a
  WHERE a.appraisal_id = p_appraisal_id;
  IF v_emp_id IS NULL THEN
    RAISE EXCEPTION 'Appraisal % not found', p_appraisal_id;
  END IF;

  SELECT u.employee_id INTO v_me
  FROM pap."User" u
  WHERE u.auth_user_id = auth.uid();
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Unknown current user';
  END IF;

  IF NOT EXISTS (
      SELECT 1
      FROM pap.reportrel r
      WHERE r.employee_id = v_emp_id
        AND r.valid_to IS NULL
        AND r.direct_superior_id = v_me
  ) THEN
    RAISE EXCEPTION 'Forbidden: not the direct superior for this appraisal';
  END IF;

  UPDATE pap.appraisal
  SET superior_overall_comment = COALESCE(p_overall_comment, superior_overall_comment),
      -- score_submitted_at       = now(),
      submitted_by_superior    = true,
      plusone_status           = 'waiting',
      updated_at               = now()
  WHERE appraisal_id = p_appraisal_id;
END;
$$;

--
-- TOC entry 451 (class 1255 OID 84095)
-- Name: tg_set_updated_at(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.tg_set_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
begin
  new.updated_at := now();
  if tg_op = 'INSERT' and new.created_at is null then
    new.created_at := now();
  end if;
  return new;
end $$;

--
-- TOC entry 487 (class 1255 OID 136136)
-- Name: trg_calculate_appraisal_total(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.trg_calculate_appraisal_total() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_app_id bigint;
  v_total numeric := 0;
BEGIN
  v_app_id := COALESCE(NEW.appraisal_id, OLD.appraisal_id);

  -- Hitung Total (Fixed Items)
  -- Rumus Benar: (Score * Weight) / 100
  SELECT COALESCE(SUM(
    (
      COALESCE(ar.score_superior_plus_1, ar.score_superior, ar.score_self, 0)
      * tsa.weight
    ) / 100.0
  ), 0)
  INTO v_total
  FROM pap.appraisalresponse ar
  JOIN pap.templatesubaspect tsa ON tsa.subaspect_id = ar.subaspect_id
  WHERE ar.appraisal_id = v_app_id;
  -- Hitung Total (Custom Items)
  v_total := v_total + COALESCE((
    SELECT SUM(
      (
        COALESCE(scs.score_superior_plus_1, scs.score_superior, scs.score_self, 0)
        * scs.weight
      ) / 100.0
    )
    FROM pap.staffcustomsubaspect scs
    WHERE scs.appraisal_id = v_app_id
       OR scs.appraisal_id IN (
           SELECT a2.appraisal_id
           FROM pap.appraisal a1
           JOIN pap.appraisalperiod p1 ON p1.period_id = a1.period_id
           JOIN pap.appraisal a2 ON a2.employee_id = a1.employee_id
           JOIN pap.appraisalperiod p2 ON p2.period_id = a2.period_id
           WHERE a1.appraisal_id = v_app_id
             AND p2.year = p1.year
             AND p2.plan_edit = true
       )
  ), 0);
  -- Update Tabel Utama
  UPDATE pap.appraisal
  SET total_score = v_total,
      updated_at = now()
  WHERE appraisal_id = v_app_id;

  RETURN NULL;
END;
$$;

--
-- TOC entry 625 (class 1255 OID 29560)
-- Name: trg_scs_guard(); Type: FUNCTION; Schema: pap; Owner: -
--

CREATE FUNCTION pap.trg_scs_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
declare
  v_app      pap.appraisal%rowtype;
  v_period   pap.appraisalperiod%rowtype;
  v_aspect   pap.templateaspect%rowtype;
  v_used     numeric;
  v_new_w    numeric;
  v_is_staff boolean := false;
  v_is_non   boolean := false;
  v_struct_changed boolean := false;
begin
  new.name := trim(coalesce(new.name, ''));
  if coalesce(new.weight,0) < 0 then
    raise exception 'Weight must be >= 0';
  end if;
  new.updated_at := now();
  if tg_op = 'INSERT' and new.created_at is null then
    new.created_at := now();
  end if;

  v_struct_changed := case
    when tg_op = 'INSERT' then true
    when tg_op = 'UPDATE' then (new.name is distinct from old.name)
                         or (new.weight is distinct from old.weight)
                         or (new.description is distinct from old.description)
    else false end;

  select * into v_app from pap.appraisal a where a.appraisal_id = coalesce(new.appraisal_id, old.appraisal_id);
  if v_app.appraisal_id is null then
    raise exception 'Appraisal not found';
  end if;

  select * into v_period from pap.appraisalperiod p where p.period_id = v_app.period_id;

  if not v_struct_changed then
    return new;
  end if;

  if not coalesce(v_period.plan_edit,false) then
    raise exception 'Custom structure can only be edited in plan (early) period';
  end if;
  if not coalesce(v_period.is_open,false) then
    raise exception 'The plan (early) window is closed';
  end if;

  select t.* into v_aspect
    from pap.templateaspect t
   where t.aspect_id = new.aspect_id
     and t.template_id = v_app.template_id;
  if not found then
    raise exception 'Aspect does not belong to the appraisal template';
  end if;

  select exists(select 1 from pap.roleassignment ra where ra.employee_id=v_app.employee_id and ra.role='staff'),
         exists(select 1 from pap.roleassignment ra where ra.employee_id=v_app.employee_id and ra.role='nonstaff')
    into v_is_staff, v_is_non;
  if v_is_staff and not coalesce(v_aspect.editable_staff,false) then
    raise exception 'Aspect is not editable for staff';
  end if;
  if v_is_non and not coalesce(v_aspect.editable_nonstaff,false) then
    raise exception 'Aspect is not editable for nonstaff';
  end if;

  v_new_w := coalesce(new.weight,0);
  /* Hanya hitung item yang namanya TIDAK SAMA */
  select coalesce(sum(s.weight),0)
    into v_used
  from pap.staffcustomsubaspect s
  where s.appraisal_id = new.appraisal_id
    and s.aspect_id    = new.aspect_id
    and s.name <> new.name;
  /* Gunakan toleransi (epsilon) untuk perbandingan float */
  if (v_used + v_new_w) > (v_aspect.weight + 0.001) then
    raise exception 'Total custom weight (%.2f) exceeds aspect weight (%.2f)', (v_used+v_new_w), v_aspect.weight;
  end if;
  return new;
end
$$;

--
-- TOC entry 385 (class 1259 OID 17364)
-- Name: User; Type: TABLE; Schema: pap; Owner: -

--
-- TOC entry 384 (class 1259 OID 17363)
-- Name: User_employee_id_seq; Type: SEQUENCE; Schema: pap; Owner: -
--

ALTER TABLE pap."User" ALTER COLUMN employee_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME pap."User_employee_id_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

--
-- TOC entry 394 (class 1259 OID 17482)
-- Name: appraisal_appraisal_id_seq; Type: SEQUENCE; Schema: pap; Owner: -
--

ALTER TABLE pap.appraisal
ALTER COLUMN appraisal_id
ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME pap.appraisal_appraisal_id_seq START
    WITH
        1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1
);

--
-- TOC entry 398 (class 1259 OID 17571)
-- Name: appraisalcomments; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 390 (class 1259 OID 17427)
-- Name: appraisalperiod; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 391 (class 1259 OID 17436)
-- Name: appraisaltemplate; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 399 (class 1259 OID 17591)
-- Name: approvals; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 430 (class 1259 OID 110340)
-- Name: dyn_guard_catalog; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 416 (class 1259 OID 104390)
-- Name: dyn_role; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 431 (class 1259 OID 110592)
-- Name: dyn_roles; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.dyn_roles AS
SELECT role_code, COALESCE(role_name, role_code) AS name
FROM pap.dyn_role r;

--
-- TOC entry 419 (class 1259 OID 104550)
-- Name: dyn_workflow_actor; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 423 (class 1259 OID 106351)
-- Name: dyn_workflow_audit; Type: TABLE; Schema: pap; Owner: -
--
--
-- TOC entry 422 (class 1259 OID 106350)
-- Name: dyn_workflow_audit_audit_id_seq; Type: SEQUENCE; Schema: pap; Owner: -
--

CREATE SEQUENCE pap.dyn_workflow_audit_audit_id_seq START
WITH
    1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1;

--
-- TOC entry 4953 (class 0 OID 0)
-- Dependencies: 422
-- Name: dyn_workflow_audit_audit_id_seq; Type: SEQUENCE OWNED BY; Schema: pap; Owner: -
--

ALTER SEQUENCE pap.dyn_workflow_audit_audit_id_seq OWNED BY pap.dyn_workflow_audit.audit_id;

--
-- TOC entry 421 (class 1259 OID 104565)
-- Name: dyn_workflow_binding; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 420 (class 1259 OID 104564)
-- Name: dyn_workflow_binding_binding_id_seq; Type: SEQUENCE; Schema: pap; Owner: -
--

CREATE SEQUENCE pap.dyn_workflow_binding_binding_id_seq START
WITH
    1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1;

--
-- TOC entry 4954 (class 0 OID 0)
-- Dependencies: 420
-- Name: dyn_workflow_binding_binding_id_seq; Type: SEQUENCE OWNED BY; Schema: pap; Owner: -
--

ALTER SEQUENCE pap.dyn_workflow_binding_binding_id_seq OWNED BY pap.dyn_workflow_binding.binding_id;

--
-- TOC entry 418 (class 1259 OID 104532)
-- Name: dyn_workflow_edge; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 429 (class 1259 OID 110284)
-- Name: dyn_workflow_edge_edge_id_seq; Type: SEQUENCE; Schema: pap; Owner: -
--

CREATE SEQUENCE pap.dyn_workflow_edge_edge_id_seq START
WITH
    1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1;

--
-- TOC entry 4955 (class 0 OID 0)
-- Dependencies: 429
-- Name: dyn_workflow_edge_edge_id_seq; Type: SEQUENCE OWNED BY; Schema: pap; Owner: -
--

ALTER SEQUENCE pap.dyn_workflow_edge_edge_id_seq OWNED BY pap.dyn_workflow_edge.edge_id;

--
-- TOC entry 417 (class 1259 OID 104524)
-- Name: dyn_workflow_stage; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 400 (class 1259 OID 17611)
-- Name: nonstaffrecord; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 433 (class 1259 OID 114261)
-- Name: organizational_unit; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 438 (class 1259 OID 120947)
-- Name: org_units_v; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.org_units_v AS
SELECT u.unit_id, u.name, u.unit_type, u.parent_unit_id, pu.name AS parent_name
FROM (
        pap.organizational_unit u
        LEFT JOIN pap.organizational_unit pu ON (
            (pu.unit_id = u.parent_unit_id)
        )
    );

--
-- TOC entry 432 (class 1259 OID 114260)
-- Name: organizational_unit_unit_id_seq; Type: SEQUENCE; Schema: pap; Owner: -
--

ALTER TABLE pap.organizational_unit
ALTER COLUMN unit_id
ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME pap.organizational_unit_unit_id_seq START
    WITH
        1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1
);

--
-- TOC entry 410 (class 1259 OID 73269)
-- Name: plusone_decision; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 409 (class 1259 OID 73268)
-- Name: plusone_decision_decision_id_seq; Type: SEQUENCE; Schema: pap; Owner: -
--

CREATE SEQUENCE pap.plusone_decision_decision_id_seq START
WITH
    1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1;

--
-- TOC entry 4956 (class 0 OID 0)
-- Dependencies: 409
-- Name: plusone_decision_decision_id_seq; Type: SEQUENCE OWNED BY; Schema: pap; Owner: -
--

ALTER SEQUENCE pap.plusone_decision_decision_id_seq OWNED BY pap.plusone_decision.decision_id;

--
-- TOC entry 387 (class 1259 OID 17382)
-- Name: roleassignment; Type: TABLE; Schema: pap; Owner: -
--
--
-- TOC entry 440 (class 1259 OID 120955)
-- Name: rbac_users_roles_v; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.rbac_users_roles_v AS
 SELECT employee_id,
    COALESCE(NULLIF(name, ''::text), (( SELECT au.email
           FROM auth.users au
          WHERE (au.id = u.auth_user_id)))::text, (( SELECT au.email
           FROM auth.users au
          WHERE (au.id = u.auth_user_id)))::text) AS name,
    ( SELECT au.email
           FROM auth.users au
          WHERE (au.id = u.auth_user_id)) AS email,
    COALESCE(( SELECT array_agg(ra.role ORDER BY ra.role) AS array_agg
           FROM pap.roleassignment ra
          WHERE (ra.employee_id = u.employee_id)), ARRAY[]::text[]) AS roles
   FROM pap."User" u;

--
-- TOC entry 389 (class 1259 OID 17401)
-- Name: reportrel; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 388 (class 1259 OID 17400)
-- Name: reportrel_id_seq; Type: SEQUENCE; Schema: pap; Owner: -
--

ALTER TABLE pap.reportrel
ALTER COLUMN id
ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME pap.reportrel_id_seq START
    WITH
        1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1
);

--
-- TOC entry 386 (class 1259 OID 17381)
-- Name: roleassignment_id_seq; Type: SEQUENCE; Schema: pap; Owner: -
--

ALTER TABLE pap.roleassignment
ALTER COLUMN id
ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME pap.roleassignment_id_seq START
    WITH
        1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1
);

--
-- TOC entry 434 (class 1259 OID 114325)
-- Name: unit_manager; Type: TABLE; Schema: pap; Owner: -
--

--
-- TOC entry 439 (class 1259 OID 120951)
-- Name: unit_managers_v; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.unit_managers_v AS
 SELECT um.unit_id,
    ou.name AS unit_name,
    um.employee_id,
    u.name AS employee_name,
    um.management_role
   FROM ((pap.unit_manager um
     JOIN pap.organizational_unit ou ON ((ou.unit_id = um.unit_id)))
     JOIN pap."User" u ON ((u.employee_id = um.employee_id)));

--
-- TOC entry 408 (class 1259 OID 62538)
-- Name: v_appraisal_progress; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.v_appraisal_progress AS
 SELECT ap.period_id,
    p.year,
    COALESCE(p.name, ''::text) AS period,
    count(*) AS total_appraisals,
    count(*) FILTER (WHERE (ap.status = 'draft'::pap.app_status)) AS draft_count,
    count(*) FILTER (WHERE (ap.status = 'in_review'::pap.app_status)) AS in_review_count,
    count(*) FILTER (WHERE (ap.status = 'submitted'::pap.app_status)) AS submitted_count,
    count(*) FILTER (WHERE (ap.status = 'finalized'::pap.app_status)) AS finalized_count,
    count(*) FILTER (WHERE COALESCE(ap.submitted_by_employee, false)) AS self_submitted,
    count(*) FILTER (WHERE COALESCE(ap.submitted_by_superior, false)) AS superior_submitted,
    count(*) FILTER (WHERE COALESCE(ap.submitted_by_plus1, false)) AS plusone_submitted
   FROM (pap.appraisal ap
     LEFT JOIN pap.appraisalperiod p ON ((p.period_id = ap.period_id)))
  GROUP BY ap.period_id, p.year, p.name;

--
-- TOC entry 405 (class 1259 OID 40814)
-- Name: v_periods_flex; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.v_periods_flex AS
SELECT
    period_id,
    year,
    name AS period,
    is_active,
    is_open,
    start_at,
    end_at
FROM pap.appraisalperiod;

--
-- TOC entry 436 (class 1259 OID 120202)
-- Name: v_user_roles; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.v_user_roles AS
 SELECT u.employee_id,
    u.name,
    au.email,
    ou.name AS department,
    u."position",
    COALESCE(array_agg(DISTINCT ra.role ORDER BY ra.role), ARRAY[]::text[]) AS roles
   FROM (((pap."User" u
     LEFT JOIN auth.users au ON ((au.id = u.auth_user_id)))
     LEFT JOIN pap.organizational_unit ou ON ((ou.unit_id = u.unit_id)))
     LEFT JOIN pap.roleassignment ra ON ((u.employee_id = ra.employee_id)))
  WHERE ((u.is_deleted = false) OR (u.is_deleted IS NULL))
  GROUP BY u.employee_id, u.name, au.email, ou.name, u."position";

--
-- TOC entry 412 (class 1259 OID 76446)
-- Name: v_user_supervisors; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.v_user_supervisors AS
 SELECT e.employee_id,
    e.name AS employee_name,
    r.direct_superior_id,
    ds.name AS direct_superior_name,
    r.superior_plus1_id,
    po.name AS superior_plus1_name
   FROM (((pap."User" e
     LEFT JOIN pap.reportrel r ON (((r.employee_id = e.employee_id) AND (r.valid_to IS NULL))))
     LEFT JOIN pap."User" ds ON ((ds.employee_id = r.direct_superior_id)))
     LEFT JOIN pap."User" po ON ((po.employee_id = r.superior_plus1_id)));

--
-- TOC entry 411 (class 1259 OID 74574)
-- Name: v_users_with_superiors_rr; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.v_users_with_superiors_rr AS
 SELECT u.employee_id,
    COALESCE(NULLIF(u.name, ''::text), (au.raw_user_meta_data ->> 'display_name'::text), (au.email)::text) AS full_name,
    au.email,
    rr.direct_superior_id,
    ds.name AS direct_superior_name,
    rr.superior_plus1_id,
    po.name AS superior_plus1_name
   FROM ((((pap."User" u
     LEFT JOIN auth.users au ON ((au.id = u.auth_user_id)))
     LEFT JOIN LATERAL ( SELECT r.direct_superior_id,
            r.superior_plus1_id
           FROM pap.reportrel r
          WHERE ((r.employee_id = u.employee_id) AND (r.valid_to IS NULL))
         LIMIT 1) rr ON (true))
     LEFT JOIN pap."User" ds ON ((ds.employee_id = rr.direct_superior_id)))
     LEFT JOIN pap."User" po ON ((po.employee_id = rr.superior_plus1_id)));

--
-- TOC entry 443 (class 1259 OID 121672)
-- Name: workflow_binding; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.workflow_binding AS
SELECT
    binding_id,
    period_id,
    first_stage
FROM pap.dyn_workflow_binding;

--
-- TOC entry 442 (class 1259 OID 121648)
-- Name: workflow_edge; Type: VIEW; Schema: pap; Owner: -
--

CREATE VIEW pap.workflow_edge AS
SELECT
    from_stage,
    to_stage,
    guard_code,
    priority,
    edge_id
FROM pap.dyn_workflow_edge;

--
-- TOC entry 407 (class 1259 OID 46627)
-- Name: year_template; Type: TABLE; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_audit ALTER COLUMN audit_id SET DEFAULT nextval('pap.dyn_workflow_audit_audit_id_seq'::regclass);

--
-- TOC entry 4114 (class 2604 OID 104568)
-- Name: dyn_workflow_binding binding_id; Type: DEFAULT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_binding ALTER COLUMN binding_id SET DEFAULT nextval('pap.dyn_workflow_binding_binding_id_seq'::regclass);

--
-- TOC entry 4110 (class 2604 OID 110285)
-- Name: dyn_workflow_edge edge_id; Type: DEFAULT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_edge ALTER COLUMN edge_id SET DEFAULT nextval('pap.dyn_workflow_edge_edge_id_seq'::regclass);

--
-- TOC entry 4100 (class 2604 OID 73272)
-- Name: plusone_decision decision_id; Type: DEFAULT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.plusone_decision ALTER COLUMN decision_id SET DEFAULT nextval('pap.plusone_decision_decision_id_seq'::regclass);



SELECT pg_catalog.setval ( 'pap."User_employee_id_seq"', 42, true );

--
-- TOC entry 4961 (class 0 OID 0)
-- Dependencies: 394
-- Name: appraisal_appraisal_id_seq; Type: SEQUENCE SET; Schema: pap; Owner: -
--

SELECT pg_catalog.setval (
        'pap.appraisal_appraisal_id_seq', 60, true
    );

--
-- TOC entry 4962 (class 0 OID 0)
-- Dependencies: 422
-- Name: dyn_workflow_audit_audit_id_seq; Type: SEQUENCE SET; Schema: pap; Owner: -
--

SELECT pg_catalog.setval (
        'pap.dyn_workflow_audit_audit_id_seq', 173, true
    );

--
-- TOC entry 4963 (class 0 OID 0)
-- Dependencies: 420
-- Name: dyn_workflow_binding_binding_id_seq; Type: SEQUENCE SET; Schema: pap; Owner: -
--

SELECT pg_catalog.setval (
        'pap.dyn_workflow_binding_binding_id_seq', 5, true
    );

--
-- TOC entry 4964 (class 0 OID 0)
-- Dependencies: 429
-- Name: dyn_workflow_edge_edge_id_seq; Type: SEQUENCE SET; Schema: pap; Owner: -
--

SELECT pg_catalog.setval (
        'pap.dyn_workflow_edge_edge_id_seq', 40, true
    );

--
-- TOC entry 4965 (class 0 OID 0)
-- Dependencies: 432
-- Name: organizational_unit_unit_id_seq; Type: SEQUENCE SET; Schema: pap; Owner: -
--

SELECT pg_catalog.setval (
        'pap.organizational_unit_unit_id_seq', 28, true
    );

--
-- TOC entry 4966 (class 0 OID 0)
-- Dependencies: 409
-- Name: plusone_decision_decision_id_seq; Type: SEQUENCE SET; Schema: pap; Owner: -
--

SELECT pg_catalog.setval (
        'pap.plusone_decision_decision_id_seq', 2, true
    );

--
-- TOC entry 4967 (class 0 OID 0)
-- Dependencies: 388
-- Name: reportrel_id_seq; Type: SEQUENCE SET; Schema: pap; Owner: -
--

SELECT pg_catalog.setval ( 'pap.reportrel_id_seq', 72, true );

--
-- TOC entry 4968 (class 0 OID 0)
-- Dependencies: 386
-- Name: roleassignment_id_seq; Type: SEQUENCE SET; Schema: pap; Owner: -
--

SELECT pg_catalog.setval ( 'pap.roleassignment_id_seq', 280, true );

--
-- TOC entry 4294 (class 2606 OID 17375)
-- Name: User User_auth_user_id_key; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap."User"
    ADD CONSTRAINT "User_auth_user_id_key" UNIQUE (auth_user_id);

--
-- TOC entry 4296 (class 2606 OID 17373)
-- Name: User User_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap."User"
    ADD CONSTRAINT "User_pkey" PRIMARY KEY (employee_id);

--
-- TOC entry 4332 (class 2606 OID 17493)
-- Name: appraisal appraisal_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisal
ADD CONSTRAINT appraisal_pkey PRIMARY KEY (appraisal_id);

--
-- TOC entry 4354 (class 2606 OID 17579)
-- Name: appraisalcomments appraisalcomments_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalcomments
ADD CONSTRAINT appraisalcomments_pkey PRIMARY KEY (comment_id);

--
-- TOC entry 4316 (class 2606 OID 17434)
-- Name: appraisalperiod appraisalperiod_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalperiod
ADD CONSTRAINT appraisalperiod_pkey PRIMARY KEY (period_id);

--
-- TOC entry 4341 (class 2606 OID 17524)
-- Name: appraisalresponse appraisalresponse_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalresponse
ADD CONSTRAINT appraisalresponse_pkey PRIMARY KEY (response_id);

--
-- TOC entry 4343 (class 2606 OID 153546)
-- Name: appraisalresponse appraisalresponse_unique_subaspect; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalresponse
ADD CONSTRAINT appraisalresponse_unique_subaspect UNIQUE (appraisal_id, subaspect_id);

--
-- TOC entry 4323 (class 2606 OID 17445)
-- Name: appraisaltemplate appraisaltemplate_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisaltemplate
ADD CONSTRAINT appraisaltemplate_pkey PRIMARY KEY (template_id);

--
-- TOC entry 4357 (class 2606 OID 17599)
-- Name: approvals approvals_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.approvals
ADD CONSTRAINT approvals_pkey PRIMARY KEY (approval_id);

--
-- TOC entry 4434 (class 2606 OID 110346)
-- Name: dyn_guard_catalog dyn_guard_catalog_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_guard_catalog
ADD CONSTRAINT dyn_guard_catalog_pkey PRIMARY KEY (guard_code);

--
-- TOC entry 4396 (class 2606 OID 104396)
-- Name: dyn_role dyn_role_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_role
ADD CONSTRAINT dyn_role_pkey PRIMARY KEY (role_code);

--
-- TOC entry 4408 (class 2606 OID 104558)
-- Name: dyn_workflow_actor dyn_workflow_actor_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_actor
ADD CONSTRAINT dyn_workflow_actor_pkey PRIMARY KEY (stage_code, role_code);

--
-- TOC entry 4417 (class 2606 OID 106360)
-- Name: dyn_workflow_audit dyn_workflow_audit_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_audit
ADD CONSTRAINT dyn_workflow_audit_pkey PRIMARY KEY (audit_id);

--
-- TOC entry 4413 (class 2606 OID 104574)
-- Name: dyn_workflow_binding dyn_workflow_binding_period_id_key; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_binding
ADD CONSTRAINT dyn_workflow_binding_period_id_key UNIQUE (period_id);

--
-- TOC entry 4415 (class 2606 OID 104572)
-- Name: dyn_workflow_binding dyn_workflow_binding_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_binding
ADD CONSTRAINT dyn_workflow_binding_pkey PRIMARY KEY (binding_id);

--
-- TOC entry 4401 (class 2606 OID 110296)
-- Name: dyn_workflow_edge dyn_workflow_edge_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_edge
ADD CONSTRAINT dyn_workflow_edge_pkey PRIMARY KEY (edge_id);

--
-- TOC entry 4398 (class 2606 OID 104531)
-- Name: dyn_workflow_stage dyn_workflow_stage_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_stage
ADD CONSTRAINT dyn_workflow_stage_pkey PRIMARY KEY (stage_code);

--
-- TOC entry 4361 (class 2606 OID 17623)
-- Name: nonstaffrecord nonstaffrecord_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.nonstaffrecord
ADD CONSTRAINT nonstaffrecord_pkey PRIMARY KEY (record_id);

--
-- TOC entry 4437 (class 2606 OID 114267)
-- Name: organizational_unit organizational_unit_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.organizational_unit
ADD CONSTRAINT organizational_unit_pkey PRIMARY KEY (unit_id);

--
-- TOC entry 4380 (class 2606 OID 73279)
-- Name: plusone_decision plusone_decision_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.plusone_decision
ADD CONSTRAINT plusone_decision_pkey PRIMARY KEY (decision_id);

--
-- TOC entry 4312 (class 2606 OID 17409)
-- Name: reportrel reportrel_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.reportrel
ADD CONSTRAINT reportrel_pkey PRIMARY KEY (id);

--
-- TOC entry 4302 (class 2606 OID 17390)
-- Name: roleassignment roleassignment_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.roleassignment
ADD CONSTRAINT roleassignment_pkey PRIMARY KEY (id);

--
-- TOC entry 4304 (class 2606 OID 17392)
-- Name: roleassignment roleassignment_unique; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.roleassignment
ADD CONSTRAINT roleassignment_unique UNIQUE (employee_id, role);

--
-- TOC entry 4349 (class 2606 OID 17545)
-- Name: staffcustomsubaspect staffcustomsubaspect_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.staffcustomsubaspect
ADD CONSTRAINT staffcustomsubaspect_pkey PRIMARY KEY (dynamic_id);

--
-- TOC entry 4327 (class 2606 OID 17460)
-- Name: templateaspect templateaspect_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.templateaspect
ADD CONSTRAINT templateaspect_pkey PRIMARY KEY (aspect_id);

--
-- TOC entry 4330 (class 2606 OID 17475)
-- Name: templatesubaspect templatesubaspect_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.templatesubaspect
ADD CONSTRAINT templatesubaspect_pkey PRIMARY KEY (subaspect_id);

--
-- TOC entry 4306 (class 2606 OID 97800)
-- Name: roleassignment unique_employee_role; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.roleassignment
ADD CONSTRAINT unique_employee_role UNIQUE (employee_id, role);

--
-- TOC entry 4440 (class 2606 OID 114331)
-- Name: unit_manager unit_manager_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.unit_manager
ADD CONSTRAINT unit_manager_pkey PRIMARY KEY (unit_id, employee_id);

--
-- TOC entry 4442 (class 2606 OID 121389)
-- Name: unit_manager unit_manager_unit_id_key; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.unit_manager
ADD CONSTRAINT unit_manager_unit_id_key UNIQUE (unit_id);

--
-- TOC entry 4339 (class 2606 OID 17495)
-- Name: appraisal uq_appraisal; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisal
ADD CONSTRAINT uq_appraisal UNIQUE (
    employee_id,
    template_id,
    period_id
);

--
-- TOC entry 4320 (class 2606 OID 43220)
-- Name: appraisalperiod uq_appraisalperiod_year_name; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalperiod
ADD CONSTRAINT uq_appraisalperiod_year_name UNIQUE (year, name);

--
-- TOC entry 4363 (class 2606 OID 17625)
-- Name: nonstaffrecord uq_nonstaff_per_appraisal; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.nonstaffrecord
ADD CONSTRAINT uq_nonstaff_per_appraisal UNIQUE (appraisal_id);

--
-- TOC entry 4346 (class 2606 OID 17526)
-- Name: appraisalresponse uq_resp; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalresponse
ADD CONSTRAINT uq_resp UNIQUE (appraisal_id, subaspect_id);

--
-- TOC entry 4378 (class 2606 OID 46633)
-- Name: year_template year_template_pkey; Type: CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.year_template
ADD CONSTRAINT year_template_pkey PRIMARY KEY (year);

--
-- TOC entry 4399 (class 1259 OID 121723)
-- Name: dyn_workflow_edge_from_prio_idx; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX dyn_workflow_edge_from_prio_idx ON pap.dyn_workflow_edge USING btree (from_stage, priority);

--
-- TOC entry 4333 (class 1259 OID 17511)
-- Name: idx_appraisal_employee; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_appraisal_employee ON pap.appraisal USING btree (employee_id);

--
-- TOC entry 4334 (class 1259 OID 17512)
-- Name: idx_appraisal_period; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_appraisal_period ON pap.appraisal USING btree (period_id);

--
-- TOC entry 4335 (class 1259 OID 90142)
-- Name: idx_appraisal_plusone_status; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_appraisal_plusone_status ON pap.appraisal USING btree (plusone_status);

--
-- TOC entry 4336 (class 1259 OID 90141)
-- Name: idx_appraisal_score_submitted; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_appraisal_score_submitted ON pap.appraisal USING btree (score_submitted_at);

--
-- TOC entry 4337 (class 1259 OID 17513)
-- Name: idx_appraisal_status; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_appraisal_status ON pap.appraisal USING btree (status);

--
-- TOC entry 4317 (class 1259 OID 36289)
-- Name: idx_appraisalperiod_end_at; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_appraisalperiod_end_at ON pap.appraisalperiod USING btree (end_at);

--
-- TOC entry 4318 (class 1259 OID 36288)
-- Name: idx_appraisalperiod_start_at; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_appraisalperiod_start_at ON pap.appraisalperiod USING btree (start_at);

--
-- TOC entry 4324 (class 1259 OID 36319)
-- Name: idx_appraisaltemplate_created_by; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_appraisaltemplate_created_by ON pap.appraisaltemplate USING btree (created_by);

--
-- TOC entry 4358 (class 1259 OID 17610)
-- Name: idx_approvals_appraisal; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_approvals_appraisal ON pap.approvals USING btree (appraisal_id);

--
-- TOC entry 4325 (class 1259 OID 17466)
-- Name: idx_aspect_template; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_aspect_template ON pap.templateaspect USING btree (template_id);

--
-- TOC entry 4355 (class 1259 OID 17590)
-- Name: idx_comments_appraisal; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_comments_appraisal ON pap.appraisalcomments USING btree (appraisal_id);

--
-- TOC entry 4402 (class 1259 OID 110298)
-- Name: idx_edge_from; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_edge_from ON pap.dyn_workflow_edge USING btree (from_stage);

--
-- TOC entry 4359 (class 1259 OID 17641)
-- Name: idx_nonstaff_employee; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_nonstaff_employee ON pap.nonstaffrecord USING btree (employee_id);

--
-- TOC entry 4435 (class 1259 OID 114273)
-- Name: idx_org_unit_parent; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_org_unit_parent ON pap.organizational_unit USING btree (parent_unit_id);

--
-- TOC entry 4307 (class 1259 OID 17426)
-- Name: idx_reportrel_superiors; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_reportrel_superiors ON pap.reportrel USING btree (
    direct_superior_id,
    superior_plus1_id
);

--
-- TOC entry 4344 (class 1259 OID 17537)
-- Name: idx_response_appraisal; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_response_appraisal ON pap.appraisalresponse USING btree (appraisal_id);

--
-- TOC entry 4299 (class 1259 OID 17398)
-- Name: idx_roleassignment_employee; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_roleassignment_employee ON pap.roleassignment USING btree (employee_id);

--
-- TOC entry 4300 (class 1259 OID 17399)
-- Name: idx_roleassignment_role; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_roleassignment_role ON pap.roleassignment USING btree (role);

--
-- TOC entry 4347 (class 1259 OID 17556)
-- Name: idx_staffcustom_appraisal; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_staffcustom_appraisal ON pap.staffcustomsubaspect USING btree (appraisal_id);

--
-- TOC entry 4328 (class 1259 OID 17481)
-- Name: idx_subaspect_aspect; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_subaspect_aspect ON pap.templatesubaspect USING btree (aspect_id);

--
-- TOC entry 4438 (class 1259 OID 114342)
-- Name: idx_unit_manager_emp; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_unit_manager_emp ON pap.unit_manager USING btree (employee_id);

--
-- TOC entry 4297 (class 1259 OID 19058)
-- Name: idx_user_auth; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_user_auth ON pap."User" USING btree (auth_user_id);

--
-- TOC entry 4298 (class 1259 OID 114324)
-- Name: idx_user_unit; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX idx_user_unit ON pap."User" USING btree (unit_id);

--
-- TOC entry 4409 (class 1259 OID 106427)
-- Name: ix_dyn_actor_role; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX ix_dyn_actor_role ON pap.dyn_workflow_actor USING btree (role_code);

--
-- TOC entry 4410 (class 1259 OID 106426)
-- Name: ix_dyn_actor_stage; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX ix_dyn_actor_stage ON pap.dyn_workflow_actor USING btree (stage_code);

--
-- TOC entry 4403 (class 1259 OID 106428)
-- Name: ix_dyn_edge_from; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX ix_dyn_edge_from ON pap.dyn_workflow_edge USING btree (from_stage);

--
-- TOC entry 4404 (class 1259 OID 110297)
-- Name: ix_dyn_edge_guard; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX ix_dyn_edge_guard ON pap.dyn_workflow_edge USING btree (guard_code);

--
-- TOC entry 4411 (class 1259 OID 104808)
-- Name: ix_dyn_wa_stage; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX ix_dyn_wa_stage ON pap.dyn_workflow_actor USING btree (stage_code);

--
-- TOC entry 4405 (class 1259 OID 104807)
-- Name: ix_dyn_we_from; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX ix_dyn_we_from ON pap.dyn_workflow_edge USING btree (from_stage, priority);

--
-- TOC entry 4308 (class 1259 OID 73307)
-- Name: ix_reportrel_direct; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX ix_reportrel_direct ON pap.reportrel USING btree (direct_superior_id)
WHERE (valid_to IS NULL);

--
-- TOC entry 4309 (class 1259 OID 73306)
-- Name: ix_reportrel_employee; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX ix_reportrel_employee ON pap.reportrel USING btree (employee_id)
WHERE (valid_to IS NULL);

--
-- TOC entry 4310 (class 1259 OID 73308)
-- Name: ix_reportrel_plus1; Type: INDEX; Schema: pap; Owner: -
--

CREATE INDEX ix_reportrel_plus1 ON pap.reportrel USING btree (superior_plus1_id)
WHERE (valid_to IS NULL);

--
-- TOC entry 4321 (class 1259 OID 40813)
-- Name: uq_appraisalperiod_year_periodname; Type: INDEX; Schema: pap; Owner: -
--

CREATE UNIQUE INDEX uq_appraisalperiod_year_periodname ON pap.appraisalperiod USING btree (year, name);

--
-- TOC entry 4406 (class 1259 OID 110299)
-- Name: uq_edge_trip; Type: INDEX; Schema: pap; Owner: -
--

CREATE UNIQUE INDEX uq_edge_trip ON pap.dyn_workflow_edge USING btree (
    from_stage,
    to_stage,
    guard_code
);

--
-- TOC entry 4313 (class 1259 OID 17425)
-- Name: uq_reportrel_active; Type: INDEX; Schema: pap; Owner: -
--

CREATE UNIQUE INDEX uq_reportrel_active ON pap.reportrel USING btree (employee_id)
WHERE (valid_to IS NULL);

--
-- TOC entry 4350 (class 1259 OID 29559)
-- Name: uq_scs_app_aspect_name; Type: INDEX; Schema: pap; Owner: -
--

CREATE UNIQUE INDEX uq_scs_app_aspect_name ON pap.staffcustomsubaspect USING btree (
    appraisal_id,
    aspect_id,
    lower(name)
);

--
-- TOC entry 4351 (class 1259 OID 124546)
-- Name: uq_scs_unique; Type: INDEX; Schema: pap; Owner: -
--

CREATE UNIQUE INDEX uq_scs_unique ON pap.staffcustomsubaspect USING btree (appraisal_id, aspect_id, name);

--
-- TOC entry 4314 (class 1259 OID 76424)
-- Name: ux_reportrel_active; Type: INDEX; Schema: pap; Owner: -
--

CREATE UNIQUE INDEX ux_reportrel_active ON pap.reportrel USING btree (employee_id)
WHERE (valid_to IS NULL);

--
-- TOC entry 4352 (class 1259 OID 26113)
-- Name: ux_staffcustomsubaspect_app_aspect_name; Type: INDEX; Schema: pap; Owner: -
--

CREATE UNIQUE INDEX ux_staffcustomsubaspect_app_aspect_name ON pap.staffcustomsubaspect USING btree (appraisal_id, aspect_id, name);

-- TOC entry 4528 (class 2620 OID 46733)
-- Name: appraisalperiod _ap_mark_plan_edit; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER _ap_mark_plan_edit BEFORE INSERT OR UPDATE ON pap.appraisalperiod FOR EACH ROW EXECUTE FUNCTION pap._ap_mark_plan_edit();

--
-- TOC entry 4536 (class 2620 OID 136421)
-- Name: staffcustomsubaspect on_custom_score_change; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER on_custom_score_change AFTER INSERT OR DELETE OR UPDATE ON pap.staffcustomsubaspect FOR EACH ROW EXECUTE FUNCTION pap.trg_calculate_appraisal_total();

--
-- TOC entry 4533 (class 2620 OID 136420)
-- Name: appraisalresponse on_response_score_change; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER on_response_score_change AFTER INSERT OR DELETE OR UPDATE ON pap.appraisalresponse FOR EACH ROW EXECUTE FUNCTION pap.trg_calculate_appraisal_total();

--
-- TOC entry 4529 (class 2620 OID 79121)
-- Name: appraisaltemplate on_template_audit; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER on_template_audit BEFORE INSERT OR UPDATE ON pap.appraisaltemplate FOR EACH ROW EXECUTE FUNCTION pap.set_template_audit_fields();

--
-- TOC entry 4537 (class 2620 OID 70800)
-- Name: staffcustomsubaspect scs_guard; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER scs_guard BEFORE INSERT OR UPDATE ON pap.staffcustomsubaspect FOR EACH ROW EXECUTE FUNCTION pap.trg_scs_guard();

--
-- TOC entry 4530 (class 2620 OID 36321)
-- Name: appraisaltemplate trg_app_template_set_created_by; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER trg_app_template_set_created_by BEFORE INSERT ON pap.appraisaltemplate FOR EACH ROW EXECUTE FUNCTION pap.app_template_set_created_by();

--
-- TOC entry 4534 (class 2620 OID 84096)
-- Name: appraisalresponse trg_appraisalresponse_set_updated_at; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER trg_appraisalresponse_set_updated_at BEFORE INSERT OR UPDATE ON pap.appraisalresponse FOR EACH ROW EXECUTE FUNCTION pap.tg_set_updated_at();

--
-- TOC entry 4531 (class 2620 OID 40787)
-- Name: appraisaltemplate trg_appraisaltemplate_edited; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER trg_appraisaltemplate_edited BEFORE UPDATE ON pap.appraisaltemplate FOR EACH ROW EXECUTE FUNCTION pap.set_template_edited();

--
-- TOC entry 4532 (class 2620 OID 121494)
-- Name: appraisal trg_dyn_init_stage; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER trg_dyn_init_stage BEFORE INSERT ON pap.appraisal FOR EACH ROW EXECUTE FUNCTION pap.dyn_init_stage();

--
-- TOC entry 4535 (class 2620 OID 17647)
-- Name: appraisalresponse trg_response_scores; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER trg_response_scores BEFORE INSERT OR UPDATE ON pap.appraisalresponse FOR EACH ROW EXECUTE FUNCTION pap.compute_response_scores();

--
-- TOC entry 4538 (class 2620 OID 81474)
-- Name: staffcustomsubaspect trg_scs_guard; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER trg_scs_guard BEFORE INSERT OR UPDATE ON pap.staffcustomsubaspect FOR EACH ROW EXECUTE FUNCTION pap.trg_scs_guard();

--
-- TOC entry 4539 (class 2620 OID 122000)
-- Name: staffcustomsubaspect trg_scs_guard_biu; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER trg_scs_guard_biu BEFORE INSERT OR UPDATE ON pap.staffcustomsubaspect FOR EACH ROW EXECUTE FUNCTION pap.trg_scs_guard();

--
-- TOC entry 4540 (class 2620 OID 70906)
-- Name: staffcustomsubaspect trg_scs_guard_i; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER trg_scs_guard_i BEFORE INSERT ON pap.staffcustomsubaspect FOR EACH ROW EXECUTE FUNCTION pap.trg_scs_guard();

--
-- TOC entry 4541 (class 2620 OID 70907)
-- Name: staffcustomsubaspect trg_scs_guard_u; Type: TRIGGER; Schema: pap; Owner: -
--

CREATE TRIGGER trg_scs_guard_u BEFORE UPDATE ON pap.staffcustomsubaspect FOR EACH ROW EXECUTE FUNCTION pap.trg_scs_guard();

--
-- TOC entry 4474 (class 2606 OID 17376)
-- Name: User User_auth_user_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap."User"
    ADD CONSTRAINT "User_auth_user_id_fkey" FOREIGN KEY (auth_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;

--
-- TOC entry 4475 (class 2606 OID 114319)
-- Name: User User_unit_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap."User"
    ADD CONSTRAINT "User_unit_id_fkey" FOREIGN KEY (unit_id) REFERENCES pap.organizational_unit(unit_id);

--
-- TOC entry 4485 (class 2606 OID 17496)
-- Name: appraisal appraisal_employee_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisal
    ADD CONSTRAINT appraisal_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES pap."User"(employee_id) ON DELETE CASCADE;

--
-- TOC entry 4486 (class 2606 OID 17506)
-- Name: appraisal appraisal_period_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisal
ADD CONSTRAINT appraisal_period_id_fkey FOREIGN KEY (period_id) REFERENCES pap.appraisalperiod (period_id) ON DELETE RESTRICT;

--
-- TOC entry 4487 (class 2606 OID 17501)
-- Name: appraisal appraisal_template_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisal
ADD CONSTRAINT appraisal_template_id_fkey FOREIGN KEY (template_id) REFERENCES pap.appraisaltemplate (template_id) ON DELETE RESTRICT;

--
-- TOC entry 4496 (class 2606 OID 17580)
-- Name: appraisalcomments appraisalcomments_appraisal_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalcomments
ADD CONSTRAINT appraisalcomments_appraisal_id_fkey FOREIGN KEY (appraisal_id) REFERENCES pap.appraisal (appraisal_id) ON DELETE CASCADE;

--
-- TOC entry 4497 (class 2606 OID 17585)
-- Name: appraisalcomments appraisalcomments_by_user_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalcomments
    ADD CONSTRAINT appraisalcomments_by_user_fkey FOREIGN KEY (by_user) REFERENCES pap."User"(employee_id) ON DELETE SET NULL;

--
-- TOC entry 4488 (class 2606 OID 17527)
-- Name: appraisalresponse appraisalresponse_appraisal_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalresponse
ADD CONSTRAINT appraisalresponse_appraisal_id_fkey FOREIGN KEY (appraisal_id) REFERENCES pap.appraisal (appraisal_id) ON DELETE CASCADE;

--
-- TOC entry 4489 (class 2606 OID 120253)
-- Name: appraisalresponse appraisalresponse_plusone_editor_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalresponse
    ADD CONSTRAINT appraisalresponse_plusone_editor_id_fkey FOREIGN KEY (plusone_editor_id) REFERENCES pap."User"(employee_id);

--
-- TOC entry 4490 (class 2606 OID 17532)
-- Name: appraisalresponse appraisalresponse_subaspect_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalresponse
ADD CONSTRAINT appraisalresponse_subaspect_id_fkey FOREIGN KEY (subaspect_id) REFERENCES pap.templatesubaspect (subaspect_id) ON DELETE RESTRICT;

--
-- TOC entry 4491 (class 2606 OID 120248)
-- Name: appraisalresponse appraisalresponse_superior_editor_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisalresponse
    ADD CONSTRAINT appraisalresponse_superior_editor_id_fkey FOREIGN KEY (superior_editor_id) REFERENCES pap."User"(employee_id);

--
-- TOC entry 4481 (class 2606 OID 36314)
-- Name: appraisaltemplate appraisaltemplate_created_by_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisaltemplate
    ADD CONSTRAINT appraisaltemplate_created_by_fkey FOREIGN KEY (created_by) REFERENCES pap."User"(employee_id) ON UPDATE CASCADE ON DELETE SET NULL;

--
-- TOC entry 4482 (class 2606 OID 40781)
-- Name: appraisaltemplate appraisaltemplate_edited_by_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.appraisaltemplate
    ADD CONSTRAINT appraisaltemplate_edited_by_fkey FOREIGN KEY (edited_by) REFERENCES pap."User"(employee_id) ON UPDATE CASCADE ON DELETE SET NULL;

--
-- TOC entry 4498 (class 2606 OID 17600)
-- Name: approvals approvals_appraisal_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.approvals
ADD CONSTRAINT approvals_appraisal_id_fkey FOREIGN KEY (appraisal_id) REFERENCES pap.appraisal (appraisal_id) ON DELETE CASCADE;

--
-- TOC entry 4499 (class 2606 OID 17605)
-- Name: approvals approvals_approved_by_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.approvals
    ADD CONSTRAINT approvals_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES pap."User"(employee_id) ON DELETE SET NULL;

--
-- TOC entry 4514 (class 2606 OID 104559)
-- Name: dyn_workflow_actor dyn_workflow_actor_stage_code_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_actor
ADD CONSTRAINT dyn_workflow_actor_stage_code_fkey FOREIGN KEY (stage_code) REFERENCES pap.dyn_workflow_stage (stage_code) ON DELETE CASCADE;

--
-- TOC entry 4515 (class 2606 OID 104580)
-- Name: dyn_workflow_binding dyn_workflow_binding_first_stage_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_binding
ADD CONSTRAINT dyn_workflow_binding_first_stage_fkey FOREIGN KEY (first_stage) REFERENCES pap.dyn_workflow_stage (stage_code);

--
-- TOC entry 4516 (class 2606 OID 104575)
-- Name: dyn_workflow_binding dyn_workflow_binding_period_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_binding
ADD CONSTRAINT dyn_workflow_binding_period_id_fkey FOREIGN KEY (period_id) REFERENCES pap.appraisalperiod (period_id);

--
-- TOC entry 4511 (class 2606 OID 104540)
-- Name: dyn_workflow_edge dyn_workflow_edge_from_stage_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_edge
ADD CONSTRAINT dyn_workflow_edge_from_stage_fkey FOREIGN KEY (from_stage) REFERENCES pap.dyn_workflow_stage (stage_code) ON DELETE CASCADE;

--
-- TOC entry 4512 (class 2606 OID 121718)
-- Name: dyn_workflow_edge dyn_workflow_edge_guard_fk; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_edge
ADD CONSTRAINT dyn_workflow_edge_guard_fk FOREIGN KEY (guard_code) REFERENCES pap.dyn_guard_catalog (guard_code) ON UPDATE CASCADE ON DELETE SET NULL;

--
-- TOC entry 4513 (class 2606 OID 104545)
-- Name: dyn_workflow_edge dyn_workflow_edge_to_stage_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.dyn_workflow_edge
ADD CONSTRAINT dyn_workflow_edge_to_stage_fkey FOREIGN KEY (to_stage) REFERENCES pap.dyn_workflow_stage (stage_code) ON DELETE CASCADE;

--
-- TOC entry 4500 (class 2606 OID 17631)
-- Name: nonstaffrecord nonstaffrecord_appraisal_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.nonstaffrecord
ADD CONSTRAINT nonstaffrecord_appraisal_id_fkey FOREIGN KEY (appraisal_id) REFERENCES pap.appraisal (appraisal_id) ON DELETE CASCADE;

--
-- TOC entry 4501 (class 2606 OID 17636)
-- Name: nonstaffrecord nonstaffrecord_created_by_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.nonstaffrecord
    ADD CONSTRAINT nonstaffrecord_created_by_fkey FOREIGN KEY (created_by) REFERENCES pap."User"(employee_id) ON DELETE SET NULL;

--
-- TOC entry 4502 (class 2606 OID 17626)
-- Name: nonstaffrecord nonstaffrecord_employee_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.nonstaffrecord
    ADD CONSTRAINT nonstaffrecord_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES pap."User"(employee_id) ON DELETE CASCADE;

--
-- TOC entry 4517 (class 2606 OID 114268)
-- Name: organizational_unit organizational_unit_parent_unit_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.organizational_unit
ADD CONSTRAINT organizational_unit_parent_unit_id_fkey FOREIGN KEY (parent_unit_id) REFERENCES pap.organizational_unit (unit_id);

--
-- TOC entry 4506 (class 2606 OID 73280)
-- Name: plusone_decision plusone_decision_appraisal_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.plusone_decision
ADD CONSTRAINT plusone_decision_appraisal_id_fkey FOREIGN KEY (appraisal_id) REFERENCES pap.appraisal (appraisal_id) ON DELETE CASCADE;

--
-- TOC entry 4478 (class 2606 OID 17415)
-- Name: reportrel reportrel_direct_superior_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.reportrel
    ADD CONSTRAINT reportrel_direct_superior_id_fkey FOREIGN KEY (direct_superior_id) REFERENCES pap."User"(employee_id) ON DELETE RESTRICT;

--
-- TOC entry 4479 (class 2606 OID 17410)
-- Name: reportrel reportrel_employee_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.reportrel
    ADD CONSTRAINT reportrel_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES pap."User"(employee_id) ON DELETE CASCADE;

--
-- TOC entry 4480 (class 2606 OID 17420)
-- Name: reportrel reportrel_superior_plus1_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.reportrel
    ADD CONSTRAINT reportrel_superior_plus1_id_fkey FOREIGN KEY (superior_plus1_id) REFERENCES pap."User"(employee_id) ON DELETE RESTRICT;

--
-- TOC entry 4476 (class 2606 OID 17393)
-- Name: roleassignment roleassignment_employee_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.roleassignment
    ADD CONSTRAINT roleassignment_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES pap."User"(employee_id) ON DELETE CASCADE;

--
-- TOC entry 4477 (class 2606 OID 121174)
-- Name: roleassignment roleassignment_role_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.roleassignment
ADD CONSTRAINT roleassignment_role_fkey FOREIGN KEY (role) REFERENCES pap.dyn_role (role_code) ON DELETE CASCADE;

--
-- TOC entry 4492 (class 2606 OID 17546)
-- Name: staffcustomsubaspect staffcustomsubaspect_appraisal_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.staffcustomsubaspect
ADD CONSTRAINT staffcustomsubaspect_appraisal_id_fkey FOREIGN KEY (appraisal_id) REFERENCES pap.appraisal (appraisal_id) ON DELETE CASCADE;

--
-- TOC entry 4493 (class 2606 OID 17551)
-- Name: staffcustomsubaspect staffcustomsubaspect_aspect_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.staffcustomsubaspect
ADD CONSTRAINT staffcustomsubaspect_aspect_id_fkey FOREIGN KEY (aspect_id) REFERENCES pap.templateaspect (aspect_id) ON DELETE CASCADE;

--
-- TOC entry 4494 (class 2606 OID 120263)
-- Name: staffcustomsubaspect staffcustomsubaspect_plusone_editor_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.staffcustomsubaspect
    ADD CONSTRAINT staffcustomsubaspect_plusone_editor_id_fkey FOREIGN KEY (plusone_editor_id) REFERENCES pap."User"(employee_id);

--
-- TOC entry 4495 (class 2606 OID 120258)
-- Name: staffcustomsubaspect staffcustomsubaspect_superior_editor_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.staffcustomsubaspect
    ADD CONSTRAINT staffcustomsubaspect_superior_editor_id_fkey FOREIGN KEY (superior_editor_id) REFERENCES pap."User"(employee_id);

--
-- TOC entry 4483 (class 2606 OID 17461)
-- Name: templateaspect templateaspect_template_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.templateaspect
ADD CONSTRAINT templateaspect_template_id_fkey FOREIGN KEY (template_id) REFERENCES pap.appraisaltemplate (template_id) ON DELETE CASCADE;

--
-- TOC entry 4484 (class 2606 OID 17476)
-- Name: templatesubaspect templatesubaspect_aspect_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.templatesubaspect
ADD CONSTRAINT templatesubaspect_aspect_id_fkey FOREIGN KEY (aspect_id) REFERENCES pap.templateaspect (aspect_id) ON DELETE CASCADE;

--
-- TOC entry 4518 (class 2606 OID 114337)
-- Name: unit_manager unit_manager_employee_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.unit_manager
    ADD CONSTRAINT unit_manager_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES pap."User"(employee_id);

--
-- TOC entry 4519 (class 2606 OID 114332)
-- Name: unit_manager unit_manager_unit_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.unit_manager
ADD CONSTRAINT unit_manager_unit_id_fkey FOREIGN KEY (unit_id) REFERENCES pap.organizational_unit (unit_id);

--
-- TOC entry 4504 (class 2606 OID 46639)
-- Name: year_template year_template_nonstaff_template_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.year_template
ADD CONSTRAINT year_template_nonstaff_template_id_fkey FOREIGN KEY (nonstaff_template_id) REFERENCES pap.appraisaltemplate (template_id) ON DELETE SET NULL;

--
-- TOC entry 4505 (class 2606 OID 46634)
-- Name: year_template year_template_staff_template_id_fkey; Type: FK CONSTRAINT; Schema: pap; Owner: -
--

ALTER TABLE ONLY pap.year_template
ADD CONSTRAINT year_template_staff_template_id_fkey FOREIGN KEY (staff_template_id) REFERENCES pap.appraisaltemplate (template_id) ON DELETE SET NULL;

CREATE POLICY "Allow authenticated read access to organizational units" ON pap.organizational_unit FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4788 (class 3256 OID 122996)
-- Name: unit_manager Allow authenticated read access to unit managers; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY "Allow authenticated read access to unit managers" ON pap.unit_manager FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4726 (class 0 OID 17364)
-- Dependencies: 385
-- Name: User; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap."User" ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4791 (class 3256 OID 126056)
-- Name: dyn_workflow_actor actor_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY actor_sel ON pap.dyn_workflow_actor FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4757 (class 3256 OID 17665)
-- Name: appraisalperiod ap_cud; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ap_cud ON pap.appraisalperiod USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4756 (class 3256 OID 17664)
-- Name: appraisalperiod ap_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ap_sel ON pap.appraisalperiod FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4764 (class 3256 OID 17673)
-- Name: appraisal app_ins; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY app_ins ON pap.appraisal FOR INSERT WITH CHECK ((pap.has_any_role(ARRAY['admin'::text, 'staff'::text, 'nonstaff'::text]) AND (pap.has_role('admin'::text) OR (employee_id = pap.current_employee_id()))));

--
-- TOC entry 4799 (class 3256 OID 126232)
-- Name: appraisal app_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY app_sel ON pap.appraisal FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4819 (class 3256 OID 126678)
-- Name: appraisal app_upd; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY app_upd ON pap.appraisal FOR UPDATE USING ((pap.has_role('admin'::text) OR (employee_id = pap.current_employee_id()) OR pap.is_superior_of(employee_id) OR pap.is_manager_of(employee_id))) WITH CHECK ((pap.has_role('admin'::text) OR (employee_id = pap.current_employee_id()) OR pap.is_superior_of(employee_id) OR pap.is_manager_of(employee_id)));

--
-- TOC entry 4733 (class 0 OID 17483)
-- Dependencies: 395
-- Name: appraisal; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.appraisal ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4736 (class 0 OID 17571)
-- Dependencies: 398
-- Name: appraisalcomments; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.appraisalcomments ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4729 (class 0 OID 17427)
-- Dependencies: 390
-- Name: appraisalperiod; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.appraisalperiod ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4734 (class 0 OID 17514)
-- Dependencies: 396
-- Name: appraisalresponse; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.appraisalresponse ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4730 (class 0 OID 17436)
-- Dependencies: 391
-- Name: appraisaltemplate; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.appraisaltemplate ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4737 (class 0 OID 17591)
-- Dependencies: 399
-- Name: approvals; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.approvals ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4769 (class 3256 OID 17684)
-- Name: approvals apv_cud; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY apv_cud ON pap.approvals USING (pap.has_any_role(ARRAY['admin'::text, 'direct_superior'::text, 'superior_plus_one'::text])) WITH CHECK (pap.has_any_role(ARRAY['admin'::text, 'direct_superior'::text, 'superior_plus_one'::text]));

--
-- TOC entry 4768 (class 3256 OID 17683)
-- Name: approvals apv_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY apv_sel ON pap.approvals FOR SELECT USING ((pap.has_role('admin'::text) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = approvals.appraisal_id) AND ((a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id)))))));

--
-- TOC entry 4828 (class 3256 OID 128031)
-- Name: appraisalresponse ar_cud; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ar_cud ON pap.appraisalresponse USING ((pap.has_role('admin'::text) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = appraisalresponse.appraisal_id) AND ((a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id) OR pap.is_manager_of(a.employee_id))))))) WITH CHECK ((pap.has_role('admin'::text) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = appraisalresponse.appraisal_id) AND ((a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id) OR pap.is_manager_of(a.employee_id)))))));

--
-- TOC entry 4827 (class 3256 OID 128030)
-- Name: appraisalresponse ar_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ar_sel ON pap.appraisalresponse FOR SELECT USING ((pap.has_role('admin'::text) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = appraisalresponse.appraisal_id) AND ((a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id) OR pap.is_manager_of(a.employee_id)))))));

--
-- TOC entry 4759 (class 3256 OID 17667)
-- Name: appraisaltemplate at_cud; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY at_cud ON pap.appraisaltemplate USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4758 (class 3256 OID 17666)
-- Name: appraisaltemplate at_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY at_sel ON pap.appraisaltemplate FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4754 (class 3256 OID 121935)
-- Name: dyn_workflow_audit audit_insert_authenticated; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY audit_insert_authenticated ON pap.dyn_workflow_audit FOR
INSERT
    TO authenticated
WITH
    CHECK (true);

--
-- TOC entry 4755 (class 3256 OID 121936)
-- Name: dyn_workflow_audit audit_select_authenticated; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY audit_select_authenticated ON pap.dyn_workflow_audit FOR
SELECT TO authenticated USING (true);

--
-- TOC entry 4767 (class 3256 OID 17682)
-- Name: appraisalcomments cm_ins; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY cm_ins ON pap.appraisalcomments FOR INSERT WITH CHECK ((pap.has_any_role(ARRAY['admin'::text, 'staff'::text, 'nonstaff'::text, 'direct_superior'::text, 'superior_plus_one'::text]) AND (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = appraisalcomments.appraisal_id) AND ((a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id)))))));

--
-- TOC entry 4766 (class 3256 OID 17681)
-- Name: appraisalcomments cm_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY cm_sel ON pap.appraisalcomments FOR SELECT USING ((pap.has_role('admin'::text) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = appraisalcomments.appraisal_id) AND ((a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id)))))));

--
-- TOC entry 4814 (class 3256 OID 104764)
-- Name: dyn_role dyn_admin_full; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_admin_full ON pap.dyn_role USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4818 (class 3256 OID 104771)
-- Name: dyn_workflow_actor dyn_admin_full_wa; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_admin_full_wa ON pap.dyn_workflow_actor USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4787 (class 3256 OID 104772)
-- Name: dyn_workflow_binding dyn_admin_full_wb; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_admin_full_wb ON pap.dyn_workflow_binding USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4817 (class 3256 OID 104770)
-- Name: dyn_workflow_edge dyn_admin_full_we; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_admin_full_we ON pap.dyn_workflow_edge USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4816 (class 3256 OID 104769)
-- Name: dyn_workflow_stage dyn_admin_full_ws; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_admin_full_ws ON pap.dyn_workflow_stage USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4782 (class 3256 OID 104774)
-- Name: dyn_role dyn_read_all_role; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_read_all_role ON pap.dyn_role FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4822 (class 3256 OID 104780)
-- Name: dyn_workflow_actor dyn_read_all_wa; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_read_all_wa ON pap.dyn_workflow_actor FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4823 (class 3256 OID 104781)
-- Name: dyn_workflow_binding dyn_read_all_wb; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_read_all_wb ON pap.dyn_workflow_binding FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4821 (class 3256 OID 104779)
-- Name: dyn_workflow_edge dyn_read_all_we; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_read_all_we ON pap.dyn_workflow_edge FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4820 (class 3256 OID 104778)
-- Name: dyn_workflow_stage dyn_read_all_ws; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_read_all_ws ON pap.dyn_workflow_stage FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4824 (class 3256 OID 106206)
-- Name: dyn_role dyn_read_roles; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_read_roles ON pap.dyn_role FOR SELECT USING (true);

--
-- TOC entry 4742 (class 0 OID 104390)
-- Dependencies: 416
-- Name: dyn_role; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.dyn_role ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4826 (class 3256 OID 106652)
-- Name: dyn_role dyn_role_admin_all; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_role_admin_all ON pap.dyn_role TO authenticated USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4798 (class 3256 OID 106667)
-- Name: dyn_role dyn_role_read_all; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_role_read_all ON pap.dyn_role FOR
SELECT TO authenticated USING (true);

--
-- TOC entry 4831 (class 3256 OID 106659)
-- Name: dyn_workflow_actor dyn_wf_actor_admin_all; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_wf_actor_admin_all ON pap.dyn_workflow_actor TO authenticated USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4834 (class 3256 OID 106662)
-- Name: dyn_workflow_audit dyn_wf_audit_insert_only_via_func; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_wf_audit_insert_only_via_func ON pap.dyn_workflow_audit FOR INSERT TO authenticated WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4833 (class 3256 OID 106661)
-- Name: dyn_workflow_audit dyn_wf_audit_read; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_wf_audit_read ON pap.dyn_workflow_audit FOR SELECT TO authenticated USING (pap.has_role('admin'::text));

--
-- TOC entry 4832 (class 3256 OID 106660)
-- Name: dyn_workflow_binding dyn_wf_bind_admin_all; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_wf_bind_admin_all ON pap.dyn_workflow_binding TO authenticated USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4830 (class 3256 OID 106658)
-- Name: dyn_workflow_edge dyn_wf_edge_admin_all; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_wf_edge_admin_all ON pap.dyn_workflow_edge TO authenticated USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4829 (class 3256 OID 106657)
-- Name: dyn_workflow_stage dyn_wf_stage_admin_all; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_wf_stage_admin_all ON pap.dyn_workflow_stage TO authenticated USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4745 (class 0 OID 104550)
-- Dependencies: 419
-- Name: dyn_workflow_actor; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.dyn_workflow_actor ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4747 (class 0 OID 106351)
-- Dependencies: 423
-- Name: dyn_workflow_audit; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.dyn_workflow_audit ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4753 (class 3256 OID 121849)
-- Name: dyn_workflow_audit dyn_workflow_audit_ins; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_workflow_audit_ins ON pap.dyn_workflow_audit FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = dyn_workflow_audit.appraisal_id) AND (pap.has_role('admin'::text) OR (a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id))))));

--
-- TOC entry 4750 (class 3256 OID 121848)
-- Name: dyn_workflow_audit dyn_workflow_audit_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_workflow_audit_sel ON pap.dyn_workflow_audit FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = dyn_workflow_audit.appraisal_id) AND (pap.has_role('admin'::text) OR (a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id))))));

--
-- TOC entry 4746 (class 0 OID 104565)
-- Dependencies: 421
-- Name: dyn_workflow_binding; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.dyn_workflow_binding ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4744 (class 0 OID 104532)
-- Dependencies: 418
-- Name: dyn_workflow_edge; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.dyn_workflow_edge ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4743 (class 0 OID 104524)
-- Dependencies: 417
-- Name: dyn_workflow_stage; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.dyn_workflow_stage ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4825 (class 3256 OID 106209)
-- Name: dyn_role dyn_write_roles; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY dyn_write_roles ON pap.dyn_role USING (pap.dyn_has_role('admin'::text));

--
-- TOC entry 4785 (class 3256 OID 25988)
-- Name: staffcustomsubaspect modify_own_custom; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY modify_own_custom ON pap.staffcustomsubaspect USING (
    (
        EXISTS (
            SELECT 1
            FROM pap.appraisal a
            WHERE (
                    (
                        a.appraisal_id = staffcustomsubaspect.appraisal_id
                    )
                    AND (
                        a.employee_id = pap.fn_my_employee_id ()
                    )
                )
        )
    )
)
WITH
    CHECK (
        (
            EXISTS (
                SELECT 1
                FROM pap.appraisal a
                WHERE (
                        (
                            a.appraisal_id = staffcustomsubaspect.appraisal_id
                        )
                        AND (
                            a.employee_id = pap.fn_my_employee_id ()
                        )
                    )
            )
        )
    );

--
-- TOC entry 4738 (class 0 OID 17611)
-- Dependencies: 400
-- Name: nonstaffrecord; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.nonstaffrecord ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4771 (class 3256 OID 17686)
-- Name: nonstaffrecord ns_ins; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ns_ins ON pap.nonstaffrecord FOR INSERT WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4770 (class 3256 OID 17685)
-- Name: nonstaffrecord ns_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ns_sel ON pap.nonstaffrecord FOR SELECT USING ((pap.has_role('admin'::text) OR (employee_id = pap.current_employee_id()) OR (EXISTS ( SELECT 1
   FROM pap.reportrel rr
  WHERE ((rr.employee_id = nonstaffrecord.employee_id) AND (rr.valid_to IS NULL) AND ((rr.direct_superior_id = pap.current_employee_id()) OR (rr.superior_plus1_id = pap.current_employee_id())))))));

--
-- TOC entry 4772 (class 3256 OID 17687)
-- Name: nonstaffrecord ns_upd; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ns_upd ON pap.nonstaffrecord FOR UPDATE USING (pap.has_role('admin'::text));

--
-- TOC entry 4789 (class 3256 OID 126054)
-- Name: organizational_unit org_unit_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY org_unit_sel ON pap.organizational_unit FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4783 (class 3256 OID 21501)
-- Name: roleassignment ra_del; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ra_del ON pap.roleassignment FOR DELETE USING (
    (
        pap.is_admin_sudo ()
        OR (
            employee_id = pap.current_employee_id ()
        )
    )
);

--
-- TOC entry 4775 (class 3256 OID 21499)
-- Name: roleassignment ra_ins; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ra_ins ON pap.roleassignment FOR
INSERT
WITH
    CHECK (pap.is_admin_sudo ());

--
-- TOC entry 4797 (class 3256 OID 126168)
-- Name: roleassignment ra_sel_authenticated_read; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ra_sel_authenticated_read ON pap.roleassignment FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4776 (class 3256 OID 21500)
-- Name: roleassignment ra_upd; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY ra_upd ON pap.roleassignment FOR
UPDATE USING (pap.is_admin_sudo ());

--
-- TOC entry 4765 (class 3256 OID 121958)
-- Name: dyn_workflow_audit read_all_audit; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY read_all_audit ON pap.dyn_workflow_audit FOR
SELECT USING (true);

--
-- TOC entry 4728 (class 0 OID 17401)
-- Dependencies: 389
-- Name: reportrel; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.reportrel ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4792 (class 3256 OID 126057)
-- Name: dyn_role role_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY role_sel ON pap.dyn_role FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4727 (class 0 OID 17382)
-- Dependencies: 387
-- Name: roleassignment; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.roleassignment ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4811 (class 3256 OID 76643)
-- Name: reportrel rr_del; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY rr_del ON pap.reportrel FOR DELETE USING (pap.has_role('admin'::text));

--
-- TOC entry 4809 (class 3256 OID 76641)
-- Name: reportrel rr_ins; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY rr_ins ON pap.reportrel FOR INSERT WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4808 (class 3256 OID 76640)
-- Name: reportrel rr_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY rr_sel ON pap.reportrel FOR SELECT USING ((pap.has_role('admin'::text) OR (employee_id = pap.current_employee_id()) OR (direct_superior_id = pap.current_employee_id()) OR (superior_plus1_id = pap.current_employee_id())));

--
-- TOC entry 4810 (class 3256 OID 76642)
-- Name: reportrel rr_upd; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY rr_upd ON pap.reportrel FOR UPDATE USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4837 (class 3256 OID 128034)
-- Name: staffcustomsubaspect sc_cud; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY sc_cud ON pap.staffcustomsubaspect USING ((pap.has_role('admin'::text) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = staffcustomsubaspect.appraisal_id) AND ((a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id) OR pap.is_manager_of(a.employee_id))))))) WITH CHECK ((pap.has_role('admin'::text) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = staffcustomsubaspect.appraisal_id) AND ((a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id) OR pap.is_manager_of(a.employee_id)))))));

--
-- TOC entry 4836 (class 3256 OID 128033)
-- Name: staffcustomsubaspect sc_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY sc_sel ON pap.staffcustomsubaspect FOR SELECT USING ((pap.has_role('admin'::text) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = staffcustomsubaspect.appraisal_id) AND ((a.employee_id = pap.current_employee_id()) OR pap.is_superior_of(a.employee_id) OR pap.is_manager_of(a.employee_id)))))));

--
-- TOC entry 4807 (class 3256 OID 29567)
-- Name: staffcustomsubaspect scs_delete; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY scs_delete ON pap.staffcustomsubaspect FOR DELETE TO authenticated USING (
    (
        EXISTS (
            SELECT 1
            FROM (
                    pap.appraisal a
                    JOIN pap.appraisalperiod p ON ((p.period_id = a.period_id))
                )
            WHERE (
                    (
                        a.appraisal_id = staffcustomsubaspect.appraisal_id
                    )
                    AND (
                        a.employee_id = pap.current_employee_id ()
                    )
                    AND (
                        COALESCE(p.plan_edit, false) = true
                    )
                )
        )
    )
);

--
-- TOC entry 4805 (class 3256 OID 29563)
-- Name: staffcustomsubaspect scs_insert; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY scs_insert ON pap.staffcustomsubaspect FOR
INSERT
    TO authenticated
WITH
    CHECK (
        (
            EXISTS (
                SELECT 1
                FROM (
                        pap.appraisal a
                        JOIN pap.appraisalperiod p ON ((p.period_id = a.period_id))
                    )
                WHERE (
                        (
                            a.appraisal_id = staffcustomsubaspect.appraisal_id
                        )
                        AND (
                            a.employee_id = pap.current_employee_id ()
                        )
                        AND (
                            COALESCE(p.plan_edit, false) = true
                        )
                    )
            )
        )
    );

--
-- TOC entry 4812 (class 3256 OID 93088)
-- Name: staffcustomsubaspect scs_read_own; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY scs_read_own ON pap.staffcustomsubaspect FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (pap.appraisal a
     JOIN pap."User" u ON ((u.employee_id = a.employee_id)))
  WHERE ((a.appraisal_id = staffcustomsubaspect.appraisal_id) AND (u.auth_user_id = auth.uid())))));

--
-- TOC entry 4813 (class 3256 OID 93090)
-- Name: staffcustomsubaspect scs_read_superiors; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY scs_read_superiors ON pap.staffcustomsubaspect FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM ((pap.appraisal a
     JOIN pap.reportrel r ON (((r.employee_id = a.employee_id) AND (r.valid_to IS NULL))))
     JOIN pap."User" u ON ((u.auth_user_id = auth.uid())))
  WHERE ((a.appraisal_id = staffcustomsubaspect.appraisal_id) AND ((r.direct_superior_id = u.employee_id) OR (r.superior_plus1_id = u.employee_id))))));

--
-- TOC entry 4800 (class 3256 OID 29562)
-- Name: staffcustomsubaspect scs_select; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY scs_select ON pap.staffcustomsubaspect FOR SELECT TO authenticated USING ((pap.has_role('admin'::text) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = staffcustomsubaspect.appraisal_id) AND (a.employee_id = pap.current_employee_id())))) OR (EXISTS ( SELECT 1
   FROM pap.appraisal a
  WHERE ((a.appraisal_id = staffcustomsubaspect.appraisal_id) AND pap.is_superior_of(a.employee_id))))));

--
-- TOC entry 4806 (class 3256 OID 29565)
-- Name: staffcustomsubaspect scs_update; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY scs_update ON pap.staffcustomsubaspect FOR
UPDATE TO authenticated USING (
    (
        EXISTS (
            SELECT 1
            FROM (
                    pap.appraisal a
                    JOIN pap.appraisalperiod p ON ((p.period_id = a.period_id))
                )
            WHERE (
                    (
                        a.appraisal_id = staffcustomsubaspect.appraisal_id
                    )
                    AND (
                        a.employee_id = pap.current_employee_id ()
                    )
                    AND (
                        COALESCE(p.plan_edit, false) = true
                    )
                )
        )
    )
)
WITH
    CHECK (
        (
            EXISTS (
                SELECT 1
                FROM (
                        pap.appraisal a
                        JOIN pap.appraisalperiod p ON ((p.period_id = a.period_id))
                    )
                WHERE (
                        (
                            a.appraisal_id = staffcustomsubaspect.appraisal_id
                        )
                        AND (
                            a.employee_id = pap.current_employee_id ()
                        )
                        AND (
                            COALESCE(p.plan_edit, false) = true
                        )
                    )
            )
        )
    );

--
-- TOC entry 4784 (class 3256 OID 25987)
-- Name: staffcustomsubaspect select_own_custom; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY select_own_custom ON pap.staffcustomsubaspect FOR
SELECT USING (
        (
            EXISTS (
                SELECT 1
                FROM pap.appraisal a
                WHERE (
                        (
                            a.appraisal_id = staffcustomsubaspect.appraisal_id
                        )
                        AND (
                            a.employee_id = pap.fn_my_employee_id ()
                        )
                    )
            )
        )
    );

--
-- TOC entry 4735 (class 0 OID 17538)
-- Dependencies: 397
-- Name: staffcustomsubaspect; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.staffcustomsubaspect ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4761 (class 3256 OID 17669)
-- Name: templateaspect tas_cud; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY tas_cud ON pap.templateaspect USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4760 (class 3256 OID 17668)
-- Name: templateaspect tas_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY tas_sel ON pap.templateaspect FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4731 (class 0 OID 17451)
-- Dependencies: 392
-- Name: templateaspect; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.templateaspect ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4732 (class 0 OID 17467)
-- Dependencies: 393
-- Name: templatesubaspect; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.templatesubaspect ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4835 (class 3256 OID 121430)
-- Name: User tpl_user_lookup; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY tpl_user_lookup ON pap."User" FOR SELECT USING ((EXISTS ( SELECT 1
   FROM pap.appraisaltemplate t
  WHERE ((t.created_by = "User".employee_id) OR (t.edited_by = "User".employee_id)))));

--
-- TOC entry 4763 (class 3256 OID 17671)
-- Name: templatesubaspect tsu_cud; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY tsu_cud ON pap.templatesubaspect USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4762 (class 3256 OID 17670)
-- Name: templatesubaspect tsu_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY tsu_sel ON pap.templatesubaspect FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4790 (class 3256 OID 126055)
-- Name: unit_manager unit_mgr_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY unit_mgr_sel ON pap.unit_manager FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4752 (class 3256 OID 17655)
-- Name: User user_ins; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY user_ins ON pap."User" FOR INSERT WITH CHECK ((pap.has_role('admin'::text) OR (auth.uid() = auth_user_id)));

--
-- TOC entry 4815 (class 3256 OID 79036)
-- Name: User user_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY user_sel ON pap."User" FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4751 (class 3256 OID 17654)
-- Name: User user_upd; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY user_upd ON pap."User" FOR UPDATE USING ((pap.has_role('admin'::text) OR (auth.uid() = auth_user_id)));

--
-- TOC entry 4795 (class 3256 OID 126104)
-- Name: dyn_workflow_binding wf_binding_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY wf_binding_sel ON pap.dyn_workflow_binding FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4794 (class 3256 OID 126103)
-- Name: dyn_workflow_edge wf_edge_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY wf_edge_sel ON pap.dyn_workflow_edge FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4796 (class 3256 OID 126105)
-- Name: dyn_guard_catalog wf_guard_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY wf_guard_sel ON pap.dyn_guard_catalog FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4793 (class 3256 OID 126102)
-- Name: dyn_workflow_stage wf_stage_sel; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY wf_stage_sel ON pap.dyn_workflow_stage FOR SELECT USING ((auth.role() = 'authenticated'::text));

--
-- TOC entry 4741 (class 0 OID 46627)
-- Dependencies: 407
-- Name: year_template; Type: ROW SECURITY; Schema: pap; Owner: -
--

ALTER TABLE pap.year_template ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 4804 (class 3256 OID 46647)
-- Name: year_template year_template_delete_admin; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY year_template_delete_admin ON pap.year_template FOR DELETE TO authenticated USING (pap.has_role('admin'::text));

--
-- TOC entry 4802 (class 3256 OID 46645)
-- Name: year_template year_template_insert_admin; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY year_template_insert_admin ON pap.year_template FOR INSERT TO authenticated WITH CHECK (pap.has_role('admin'::text));

--
-- TOC entry 4801 (class 3256 OID 46644)
-- Name: year_template year_template_read_all; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY year_template_read_all ON pap.year_template FOR
SELECT TO authenticated USING (true);

--
-- TOC entry 4803 (class 3256 OID 46646)
-- Name: year_template year_template_update_admin; Type: POLICY; Schema: pap; Owner: -
--

CREATE POLICY year_template_update_admin ON pap.year_template FOR UPDATE TO authenticated USING (pap.has_role('admin'::text)) WITH CHECK (pap.has_role('admin'::text));