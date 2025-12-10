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

CREATE TYPE pap.app_status AS ENUM (
    'draft',
    'in_review',
    'submitted',
    'finalized',
    'archived'
);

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

--
-- TOC entry 534 (class 1255 OID 125810)
-- Name: dyn_eval_guard(bigint, text, jsonb); Type: FUNCTION; Schema: pap; Owner: -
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
;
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


COPY pap."User" (employee_id, auth_user_id, name, "position", location, is_staff, created_at, updated_at, is_deleted, unit_id, company) FROM stdin;
5	27894435-c069-462e-ae56-0d40b07c01f6	John Smith	\N	\N	f	2025-08-14 04:17:35.446839+00	2025-08-14 04:17:35.446839+00	f	\N	\N
7	edf403b7-95a1-4874-a21c-be6450ee98cd	localdirect	\N	\N	f	2025-08-14 05:33:03.20708+00	2025-08-14 05:33:03.20708+00	f	\N	\N
8	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	superior	\N	\N	f	2025-10-09 06:27:00.41801+00	2025-10-09 06:27:00.41801+00	f	\N	\N
23	bb569faf-3088-42dc-a8ee-f302a50868f9	Direct One	\N	\N	f	2025-11-07 09:17:54.127945+00	2025-11-21 03:13:53.61047+00	f	6	\N
2	b92ef6cd-c12b-4425-b451-ef33ed4d75f7	Staff Uji	Officer	\N	t	2025-08-12 07:26:24.058813+00	2025-08-12 07:26:24.058813+00	t	\N	\N
4	9e05123b-f9fb-44dc-ae93-fa0e18af00bd	Dexter Moon	\N	\N	f	2025-08-14 02:22:51.173605+00	2025-08-14 02:22:51.173605+00	t	\N	\N
21	92cabbb7-fb68-4b31-abbe-4b8a13870397	Direct Two	\N	\N	f	2025-11-04 16:26:26.971052+00	2025-11-24 02:29:57.323735+00	f	20	\N
10	79bc5caa-edf3-4a21-a054-79dbbd920b21	Admini	\N	\N	f	2025-10-14 15:19:17.643352+00	2025-11-24 02:30:43.247136+00	f	6	\N
42	e34a96f8-4b2a-42b5-9814-6c4de83ce802	Ubaidilah Blongkod	\N	\N	f	2025-11-30 16:47:40.537904+00	2025-11-30 16:49:29.404515+00	f	6	\N
29	303bc449-5796-40b9-b369-c0b0236bf05d	Adam Jaya Putra	\N	\N	f	2025-11-29 16:37:48.515921+00	2025-12-03 18:10:29.200165+00	f	5	\N
19	f8538fd9-0d97-4712-a5f9-0eb1ff3a4d7e	Clevel Two	\N	\N	f	2025-11-04 16:25:04.736263+00	2025-11-07 08:59:17.212407+00	f	25	\N
24	e34ab93b-3750-49dc-9b10-8d864ee01070	Plus Two	\N	\N	f	2025-11-07 09:18:21.183734+00	2025-11-21 03:14:49.075995+00	f	20	PT MSM
20	60066634-3561-4505-88c2-444ef1cf4646	Nonstaff Two	\N	\N	f	2025-11-04 16:25:50.768667+00	2025-11-14 13:41:46.166275+00	f	20	PT MSM
16	22e422a2-e36c-4f5e-8663-413916b737dd	Group One	\N	\N	f	2025-11-04 16:22:56.120945+00	2025-11-07 09:02:58.50001+00	f	9	PT MSM
14	12737970-2066-449a-bf3b-e9dc771ae7c0	Dept Head Two	\N	\N	f	2025-11-04 16:21:54.032546+00	2025-11-07 09:02:39.337914+00	f	20	\N
9	b1654034-c8b1-424e-b112-96f9b457edec	Admin Test	\N	\N	f	2025-10-14 15:03:52.529743+00	2025-10-14 15:03:52.529743+00	t	\N	\N
17	6e139210-6c29-4b2a-a3f3-94cd471e51da	Group Two	\N	\N	f	2025-11-04 16:23:24.756271+00	2025-11-07 09:03:09.021815+00	f	24	\N
11	24f72287-466c-414f-9f50-5db89150d0a2	Staff	\N	\N	f	2025-10-17 00:45:22.558517+00	2025-11-07 09:14:26.654462+00	f	6	\N
18	0d403512-0826-4ef0-9265-e9fff3ef7631	Clevel One	\N	\N	f	2025-11-04 16:24:35.849824+00	2025-11-07 10:43:16.737203+00	f	5	\N
28	92ab262a-4fe6-42f4-8027-19edf33ed3d7	R. Haryo Saptono	\N	\N	f	2025-11-29 16:37:12.968949+00	2025-11-29 17:22:14.957816+00	f	9	\N
6	cb6ddc57-cfb3-4f15-bbfa-765bce27e4ef	localstaff	\N	\N	f	2025-08-14 05:11:49.07626+00	2025-11-08 13:38:34.355726+00	f	6	\N
15	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	Dept Head One	\N	\N	f	2025-11-04 16:22:28.29752+00	2025-11-07 09:02:18.654869+00	f	6	\N
37	4b3c231b-8ab2-4933-8905-f4119b218eff	Scott G. Atkinson	\N	\N	f	2025-11-29 16:50:00.266382+00	2025-11-29 17:22:34.862031+00	f	25	\N
35	6e381d86-84a6-412f-a4ad-174e3c016c3f	Widi Jatmiko	\N	\N	f	2025-11-29 16:48:25.782491+00	2025-11-29 17:24:00.258229+00	f	14	\N
27	3f1cf7c4-d7a2-48e1-998c-935402f851c5	Yudi Andreas	\N	\N	f	2025-11-29 16:36:18.586262+00	2025-11-29 17:24:25.582528+00	f	6	\N
33	b85438d2-9c39-40c0-b2de-bf15ffba6a9a	Anwar Maharun	\N	\N	f	2025-11-29 16:46:39.645738+00	2025-11-29 17:25:31.304217+00	f	14	\N
39	144a5953-4c70-4a0b-8069-418d4d7c4650	Billy Lontoh	\N	\N	f	2025-11-29 16:52:32.038737+00	2025-11-29 17:25:54.474207+00	f	6	\N
38	5d1373b5-2d21-4a61-a977-5b851a83f9e6	Cicilia Kakauhe	\N	\N	f	2025-11-29 16:51:44.996393+00	2025-11-29 17:26:05.487041+00	f	6	\N
32	81dba336-1eb0-45fd-a53f-f40b5c4dce11	Demis Lilolambung	\N	\N	f	2025-11-29 16:45:45.597488+00	2025-11-29 17:26:18.09995+00	f	14	\N
31	6325f148-c4cf-4a56-9a61-7410bf29635f	Eduardo Antoni	\N	\N	f	2025-11-29 16:44:23.236495+00	2025-11-29 17:26:34.848862+00	f	14	\N
25	4abbd0db-4ea4-48bd-966b-3ffdce25fcd0	Griffin Kolengen	\N	\N	f	2025-11-29 16:34:33.877392+00	2025-11-29 17:26:49.165404+00	f	6	\N
30	16927fc6-1901-40b5-9291-feb3116fe2a8	Hermansyah D. W.	\N	\N	f	2025-11-29 16:43:13.92699+00	2025-11-29 17:27:09.142437+00	f	9	\N
36	b88dbc88-1f6a-4a28-8cba-77ee95d76d1f	Jamie L. Gould	\N	\N	f	2025-11-29 16:49:20.232041+00	2025-11-29 17:27:21.922069+00	f	23	\N
41	b0a3b5bc-264b-4977-9d42-47b171eb9c99	Marsiyah	\N	\N	f	2025-11-29 16:55:58.998683+00	2025-11-29 17:28:23.315742+00	f	14	\N
40	fcb71457-1407-4034-9b98-eaced1cbdc43	Kristika Kolengen	\N	\N	f	2025-11-29 16:55:13.14344+00	2025-11-29 17:28:48.208442+00	f	14	\N
34	964c2f00-e0ed-49b7-8af4-e8fe181fb9de	Moudy Sepang	\N	\N	f	2025-11-29 16:47:22.938569+00	2025-11-29 17:29:07.792764+00	f	14	\N
26	572ad6a8-8537-4e48-bd76-1a3d95ea5c03	Stiewart Raturandang	\N	\N	f	2025-11-29 16:35:20.910205+00	2025-11-29 17:29:29.631531+00	f	6	\N
13	cd5b0054-22c8-4fa1-8f9b-4f8bb9eb1e3a	Staff Two	\N	\N	f	2025-10-28 17:02:57.550718+00	2025-11-09 03:48:13.949611+00	f	6	PT MSM
22	ae39a963-be28-4a95-91df-0ee1cdaed5e1	Plus One	\N	\N	f	2025-11-04 16:26:59.272838+00	2025-11-07 09:13:47.643744+00	f	6	PT MSM
12	828ab3da-114b-4cac-b382-eac0b6fae94b	Non Staff	\N	\N	f	2025-10-28 17:02:15.489892+00	2025-11-18 06:40:02.979478+00	f	6	PT MSM
\.

--
-- TOC entry 4877 (class 0 OID 17483)
-- Dependencies: 395
-- Data for Name: appraisal; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.appraisal (appraisal_id, employee_id, template_id, period_id, submitted_by_employee, submitted_by_superior, submitted_by_plus1, total_score, status, created_at, updated_at, plan_status, plan_submitted_at, plan_reviewed_at, plan_review_note, plan_reviewed_by, superior_overall_comment, score_submitted_at, plusone_status, plusone_note, plusone_decided_at, scoring_submitted_at, self_overall_comment, dyn_stage, calibrated_score, calibrated_note, calibrated_by, calibrated_at) FROM stdin;
51	18	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-11-29 16:25:35.272625+00	2025-11-29 16:25:35.272625+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
6	6	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	t	f	f	4.400	submitted	2025-10-01 01:27:11.353246+00	2025-11-24 02:58:29.64427+00	approved	\N	2025-11-24 02:58:29.64427+00	return	8	333	2025-10-14 08:24:41.750574+00	approved	lanjut	2025-10-14 08:26:02.992189+00	2025-11-24 02:58:29.64427+00	\N	COMPLETED	\N	\N	\N	\N
4	5	c12915df-72d2-452b-a889-79e000d7825d	a09f0256-2a3c-41d4-adf1-727dc1860159	t	f	f	3.450	submitted	2025-09-30 13:28:12.65731+00	2025-11-21 06:28:25.098111+00	draft	\N	\N	\N	\N	3	2025-10-14 15:07:07.34804+00	waiting	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
34	22	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	4.550	draft	2025-11-18 16:04:41.209474+00	2025-11-21 06:28:25.098111+00	approved	\N	2025-11-19 06:04:58.574041+00	\N	8	Test	\N	\N	Test	\N	2025-11-19 06:04:58.574041+00	Test	COMPLETED	\N	\N	\N	\N
40	14	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-11-24 03:00:54.719673+00	2025-11-24 03:00:54.719673+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
26	12	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	3.900	draft	2025-11-18 06:40:20.002691+00	2025-11-21 06:28:25.098111+00	approved	\N	2025-11-18 07:15:42.613507+00	\N	8	\N	\N	\N	\N	\N	2025-11-18 07:15:42.613507+00	test	COMPLETED	\N	\N	\N	\N
44	17	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-24 03:02:43.191524+00	2025-11-24 03:02:43.191524+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
2	6	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	1.250	draft	2025-09-15 04:18:41.177005+00	2025-11-25 03:08:37.421033+00	approved	2025-10-10 14:35:34.8362+00	2025-11-13 07:38:15.856728+00	Request Changes: Ubah lagi	15	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
50	18	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	\N	draft	2025-11-29 16:25:35.266403+00	2025-11-29 16:25:35.266403+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
10	10	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	2.000	draft	2025-10-15 01:41:43.226088+00	2025-11-25 03:03:19.109061+00	returned	2025-10-15 01:50:02.89262+00	2025-11-25 03:03:19.109061+00	Request Changes: Coba lagi	8	\N	\N	\N	\N	\N	\N	\N	plan_draft	\N	\N	\N	\N
22	15	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	0.000	draft	2025-11-10 12:54:47.433664+00	2025-11-21 06:28:25.098111+00	submitted	\N	2025-11-16 14:59:03.172501+00	Request Changes: return	8	\N	\N	\N	\N	\N	\N	\N	plan_review_plusone	\N	\N	\N	\N
52	18	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	\N	draft	2025-11-29 16:25:35.268165+00	2025-11-29 16:25:35.268165+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	plan_draft	\N	\N	\N	\N
55	42	680cb17b-221d-40c4-a9cd-609732da763a	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-30 16:50:10.314683+00	2025-11-30 16:50:10.314683+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
25	12	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	2.100	draft	2025-11-18 06:40:19.969591+00	2025-11-21 06:28:25.098111+00	approved	2025-11-18 06:52:47.629217+00	2025-11-18 06:52:47.629217+00	Request Changes: Buat lagi	15	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
19	13	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	2.000	draft	2025-11-09 03:48:45.05983+00	2025-11-21 06:28:25.098111+00	approved	\N	2025-11-13 07:46:12.023136+00	Request Changes: perlu ubah	15	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
12	11	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	1.500	draft	2025-10-17 00:49:12.671802+00	2025-12-01 17:09:19.649705+00	approved	2025-11-18 16:03:06.542905+00	2025-11-18 16:03:06.542905+00	Request Changes: Kembali	15	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
29	16	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	1.500	draft	2025-11-18 07:29:29.437323+00	2025-11-21 06:28:25.098111+00	approved	2025-11-18 15:33:46.743611+00	2025-11-18 15:33:46.743611+00	\N	18	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
60	38	c1d4c4b4-dd76-4709-b38b-d862983f8181	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	\N	draft	2025-12-03 14:33:04.147591+00	2025-12-03 14:33:04.147591+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	plan_draft	\N	\N	\N	\N
33	22	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	2.250	draft	2025-11-18 16:04:41.208466+00	2025-12-05 00:34:54.789603+00	approved	2025-11-18 16:05:54.10521+00	2025-11-18 16:05:54.10521+00	\N	15	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
18	13	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-09 03:48:45.02648+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
27	12	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-11-18 06:40:20.179247+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
23	15	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-10 12:54:47.463223+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
35	22	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	3.750	draft	2025-11-18 16:04:41.217436+00	2025-11-25 07:11:32.754311+00	approved	\N	2025-11-25 07:11:32.754311+00	\N	8	Test	\N	\N	\N	\N	2025-11-25 07:11:32.754311+00	Test	COMPLETED	\N	\N	\N	\N
47	20	c12915df-72d2-452b-a889-79e000d7825d	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-11-26 01:48:47.958167+00	2025-11-26 01:48:47.958167+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
48	20	c12915df-72d2-452b-a889-79e000d7825d	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-26 01:48:47.962136+00	2025-11-26 01:48:47.962136+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
53	18	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-29 16:25:35.352145+00	2025-11-29 16:25:35.352145+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
57	38	c1d4c4b4-dd76-4709-b38b-d862983f8181	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	\N	draft	2025-12-03 14:33:04.056351+00	2025-12-03 14:33:04.056351+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
8	7	c12915df-72d2-452b-a889-79e000d7825d	a09f0256-2a3c-41d4-adf1-727dc1860159	t	f	f	3.450	submitted	2025-10-03 00:47:51.311918+00	2025-11-21 06:28:25.098111+00	draft	\N	\N	\N	\N	test	\N	\N	\N	\N	2025-10-09 06:24:26.722163+00	\N	scoring_self	\N	\N	\N	\N
16	13	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	4.000	draft	2025-11-09 03:48:45.017884+00	2025-11-21 06:28:25.098111+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	4	scoring_self	\N	\N	\N	\N
39	14	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-24 03:00:54.682887+00	2025-11-24 03:00:54.682887+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
41	17	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	0.000	draft	2025-11-24 03:02:43.16011+00	2025-11-24 03:04:02.545568+00	submitted	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	plan_review_direct	\N	\N	\N	\N
45	10	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-24 03:13:29.236582+00	2025-11-24 03:13:29.236582+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
36	22	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	3.450	draft	2025-11-18 16:04:41.248359+00	2025-12-05 01:55:50.20108+00	approved	\N	2025-12-04 06:26:28.028768+00	\N	28	Test 2	\N	\N	Test 3	\N	\N		review_cLevel	3	save	29	2025-12-05 01:55:50.20108+00
37	14	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	\N	draft	2025-11-24 03:00:54.670672+00	2025-11-24 03:00:54.670672+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
42	17	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	\N	draft	2025-11-24 03:02:43.169427+00	2025-11-24 03:02:43.169427+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
46	10	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-11-24 03:13:29.281444+00	2025-11-24 03:13:29.281444+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
49	20	c12915df-72d2-452b-a889-79e000d7825d	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	\N	draft	2025-11-26 01:48:47.96425+00	2025-11-26 01:48:47.96425+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
59	38	c1d4c4b4-dd76-4709-b38b-d862983f8181	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-12-03 14:33:04.066441+00	2025-12-03 14:33:04.066441+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
54	42	680cb17b-221d-40c4-a9cd-609732da763a	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	3.600	draft	2025-11-30 16:50:10.314976+00	2025-12-06 18:49:47.756304+00	approved	\N	2025-12-06 18:49:25.700878+00	\N	28	TEST Direct	\N	\N	TEST Plusone	\N	2025-12-06 18:45:11.651564+00	TEST Self	review_cLevel	4	save	28	2025-12-06 18:49:25.501464+00
17	13	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-11-09 03:48:45.024422+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
21	15	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	\N	draft	2025-11-10 12:54:47.443847+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
20	15	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-11-10 12:54:47.451635+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
3	4	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	\N	draft	2025-09-16 05:29:57.624187+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	plan_draft	\N	\N	\N	\N
5	5	c12915df-72d2-452b-a889-79e000d7825d	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-09-30 14:21:50.167422+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
9	7	c12915df-72d2-452b-a889-79e000d7825d	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	\N	draft	2025-10-03 00:48:05.400145+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	plan_draft	\N	\N	\N	\N
24	12	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-18 06:40:19.986864+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
31	16	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-18 07:29:29.467749+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
32	11	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-11-18 16:01:47.565698+00	2025-11-21 06:17:19.463779+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
14	11	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	3.500	draft	2025-10-17 01:26:24.553221+00	2025-12-01 17:27:21.865902+00	approved	\N	2025-12-01 17:27:21.865902+00	balik	8	Test 2	\N	\N	Test 5.6	\N	2025-12-01 17:27:21.865902+00	Test 1	COMPLETED	1	adf	8	2025-12-01 17:27:21.670059+00
15	6	d241460a-97cf-4556-a8cf-fdf6994fa97c	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	3.350	draft	2025-11-07 17:01:45.516812+00	2025-11-25 03:09:57.637882+00	approved	\N	2025-11-25 03:09:57.637882+00	back	8	Test	\N	\N	Test	\N	2025-11-25 03:09:57.637882+00	\N	COMPLETED	\N	\N	\N	\N
58	38	c1d4c4b4-dd76-4709-b38b-d862983f8181	417ca493-a941-4498-bf1b-ca0b66fbba72	f	f	f	\N	draft	2025-12-03 14:33:04.069352+00	2025-12-03 14:33:04.069352+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
28	16	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	3.000	draft	2025-11-18 07:29:29.435097+00	2025-11-21 06:28:25.098111+00	draft	\N	\N	\N	\N	lanjut	\N	\N	\N	\N	\N	Test	scoring_plusone	\N	\N	\N	\N
38	14	d241460a-97cf-4556-a8cf-fdf6994fa97c	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	f	f	f	0.000	draft	2025-11-24 03:00:54.676007+00	2025-11-24 03:01:52.164503+00	submitted	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	plan_review_plusone	\N	\N	\N	\N
11	10	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	t	f	f	4.000	submitted	2025-10-15 02:02:57.378486+00	2025-11-21 06:28:25.098111+00	draft	\N	\N	\N	\N	44	2025-10-16 15:34:06.453443+00	waiting	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
43	17	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-11-24 03:02:43.170039+00	2025-11-24 03:02:43.170039+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_self	\N	\N	\N	\N
7	6	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-10-01 03:41:45.105008+00	2025-11-25 03:02:28.869964+00	approved	\N	2025-11-25 03:02:28.869964+00	return	8	\N	\N	\N	\N	\N	2025-11-25 03:02:28.869964+00	\N	COMPLETED	\N	\N	\N	\N
13	11	d241460a-97cf-4556-a8cf-fdf6994fa97c	a09f0256-2a3c-41d4-adf1-727dc1860159	t	f	f	3.400	submitted	2025-10-17 00:52:27.475607+00	2025-11-25 03:52:52.420921+00	returned	\N	2025-11-25 03:52:52.420921+00	balik	16	cukup	2025-10-17 00:54:52.57444+00	waiting	\N	\N	\N	\N	scoring_plusone	\N	\N	\N	\N
30	16	d241460a-97cf-4556-a8cf-fdf6994fa97c	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	f	f	f	\N	draft	2025-11-18 07:29:29.465064+00	2025-11-26 01:44:33.232129+00	draft	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	scoring_direct	\N	\N	\N	\N
56	42	680cb17b-221d-40c4-a9cd-609732da763a	a09f0256-2a3c-41d4-adf1-727dc1860159	f	f	f	3.200	draft	2025-11-30 16:50:10.318464+00	2025-12-04 05:34:28.611259+00	approved	\N	2025-12-04 05:34:28.611259+00	retry	8	Test 2	\N	\N	Test 3	\N	2025-12-04 05:34:28.611259+00	Test 1	COMPLETED	5	save	29	2025-12-04 05:26:54.766465+00
\.

--
-- TOC entry 4880 (class 0 OID 17571)
-- Dependencies: 398
-- Data for Name: appraisalcomments; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.appraisalcomments (comment_id, appraisal_id, by_user, role, text, created_at) FROM stdin;
\.

--
-- TOC entry 4872 (class 0 OID 17427)
-- Dependencies: 390
-- Data for Name: appraisalperiod; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.appraisalperiod (period_id, year, is_active, created_at, is_open, start_at, end_at, name, plan_edit, staff_template_id, nonstaff_template_id, period) FROM stdin;
a09f0256-2a3c-41d4-adf1-727dc1860159	2025	f	2025-09-18 04:18:00.433353+00	t	2025-09-01 16:00:00+00	2025-09-12 16:00:00+00	mid year	f	\N	\N	\N
9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	2025	t	2025-09-04 15:00:56.752738+00	t	2025-01-01 00:00:00+00	2025-01-01 00:00:00+00	early	t	\N	\N	early-year
417ca493-a941-4498-bf1b-ca0b66fbba72	2025	f	2025-11-07 16:57:53.90324+00	t	2025-11-16 16:00:00+00	2025-11-19 16:00:00+00	Quarter	f	\N	\N	\N
71ed8467-96cf-4f78-bfe3-fdbc46e5e580	2025	f	2025-09-18 04:17:48.561319+00	t	2025-09-11 00:00:00+00	2025-10-11 00:00:00+00	end year	f	\N	\N	\N
\.

--
-- TOC entry 4878 (class 0 OID 17514)
-- Dependencies: 396
-- Data for Name: appraisalresponse; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.appraisalresponse (response_id, appraisal_id, subaspect_id, score_self, score_superior, score_superior_plus_1, comment_self, comment_superior, final_score, weighted_final_score, description_self, created_at, updated_at, comment_superior_plus_1, superior_editor_id, plusone_editor_id) FROM stdin;
23e386d7-e08b-456b-b6d6-170fb322d6dd	15	7b6be0c4-2810-4c79-b5f3-42e8679a7301	\N	\N	1.000	\N	\N	\N	\N	\N	2025-11-25 03:06:05.600097+00	2025-11-25 03:08:37.416203+00	Test 3.3	\N	16
16a4ac80-f702-4b7c-b489-f01a1fe2caba	35	7b6be0c4-2810-4c79-b5f3-42e8679a7301	4.000	4.000	\N	Mantap	Test 4.3	\N	\N	\N	2025-11-25 06:34:34.73298+00	2025-11-25 06:37:10.197325+00	\N	15	\N
6ef17cb3-efc5-4912-86aa-8da5e584b22d	35	6b3bc186-71b0-4192-b690-a8322376d1ef	3.000	4.000	\N	Test 2.4	Test 4.7	\N	\N	\N	2025-11-25 06:34:34.728639+00	2025-11-25 06:37:10.209634+00	\N	15	\N
7d89483a-737c-4f6e-920b-6a4ab129f31a	35	11670dd8-cd03-40bc-b026-0c7d99cca37c	4.000	2.000	\N	Test 2.3	Test 4.6	\N	\N	\N	2025-11-25 06:34:34.726029+00	2025-11-25 06:37:10.219701+00	\N	15	\N
97a5ffbc-d7fe-4d86-92bc-5b6b77d2fc69	56	3a39b4d0-360f-4166-9189-19696831b47c	5.000	4.000	2.000	Test 1.5	Test 4.2	\N	\N	\N	2025-12-04 01:00:20.723368+00	2025-12-04 05:34:26.334059+00	Test 1.4.2	39	8
554e0950-2e45-44ec-8af3-d8b7d3cb9e40	36	6b3bc186-71b0-4192-b690-a8322376d1ef	5.000	1.000	2.000	Sangat Baik	Buruk	\N	\N	\N	2025-11-26 01:54:00.481751+00	2025-12-05 00:34:54.78002+00	Kurang	15	29
c2f634c3-d524-493f-b836-f8d24fdfcb77	8	4cd7b709-03c8-4f0f-bddd-75d40c57b338	2.000	3.000	\N	2	3	\N	\N	2	2025-10-06 01:03:22.968241+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
9c00cb7c-a7da-4ed2-ac9d-c330ec0b8fca	8	76966bd7-db6a-4fc0-85eb-25633212d6f0	2.000	3.000	\N	2	23	\N	\N	2	2025-10-06 01:03:22.916728+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
d9a1ae2c-4842-48c4-b0b6-24e2503242d5	8	fd07f0f1-7f01-48c8-8242-50fdc0c4629a	2.000	3.000	\N	2	3	\N	\N	2	2025-10-06 01:03:22.977952+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
4569405e-e9cd-4567-9758-4076b96aea27	8	620bed60-747f-4a74-8465-f9060e78531a	2.000	3.000	\N	2	3	\N	\N	2	2025-10-06 01:03:22.962373+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
5b597eba-a363-4546-adba-4a092c3d2930	8	14a48f83-b410-443a-88eb-1a9a8a136bb2	2.000	3.000	\N	2	3	\N	\N	2	2025-10-06 01:03:22.964256+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
bf2fd1bf-93c6-4bc8-a061-a591188af270	8	48a03b54-fc21-47ba-a504-660dcd7d2675	2.000	3.000	\N	2	33	\N	\N	\N	2025-10-06 01:03:22.92816+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
04bcffcf-8fc4-429c-aacb-989060064ba4	8	44e4f661-7b2a-4dcf-bd6c-7bf0a6c08aca	2.000	3.000	\N	2	3	\N	\N	2	2025-10-06 01:03:22.933219+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
8ad35c91-7b6e-45a6-b7b6-4306f5153865	8	ec27be28-343c-4bcb-9777-4b7cb0517aa0	2.000	3.000	\N	2	3	\N	\N	2	2025-10-06 01:03:22.854971+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
691cf9d9-a01c-49a7-80dd-16de6de68e56	11	6b3bc186-71b0-4192-b690-a8322376d1ef	3.000	4.000	\N	3	44	\N	\N	3	2025-10-15 02:07:50.741504+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
1e885b5f-6021-4e22-8811-1921dfc7765a	11	11670dd8-cd03-40bc-b026-0c7d99cca37c	3.000	4.000	\N	3	4444	\N	\N	3	2025-10-15 02:07:50.710156+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
cbf3f044-8691-43b7-905b-d99e4c5b933d	11	7b6be0c4-2810-4c79-b5f3-42e8679a7301	3.000	4.000	\N	3	344$	\N	\N	3	2025-10-15 02:07:50.741321+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
05fe16b3-9590-41f1-b581-8f91e622ecf2	13	6b3bc186-71b0-4192-b690-a8322376d1ef	4.000	2.000	\N	test	test	\N	\N	test	2025-10-17 00:53:20.212635+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
755a5cf7-ad5c-4c16-84e7-8dafed979d27	13	7b6be0c4-2810-4c79-b5f3-42e8679a7301	4.000	1.000	\N	test	biongo	\N	\N	test	2025-10-17 00:53:20.13871+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
c47173f6-5887-4f1e-9427-e3dda02b8ef1	13	11670dd8-cd03-40bc-b026-0c7d99cca37c	4.000	2.000	\N	test	test	\N	\N	test	2025-10-17 00:53:20.234376+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
aada5893-f87d-45f7-acf7-eac641c6a163	34	6b3bc186-71b0-4192-b690-a8322376d1ef	3.000	4.000	5.000	Test	Test	\N	\N	Test	2025-11-18 16:06:38.236301+00	2025-11-21 06:28:25.098111+00	Test	15	16
40c2539a-991f-4926-9449-7ed1b16a6822	4	4cd7b709-03c8-4f0f-bddd-75d40c57b338	2.000	3.000	\N	2	3	\N	\N	\N	2025-10-14 15:06:08.874766+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
3fe7122e-351e-4951-b83f-c1f49b19eb74	4	76966bd7-db6a-4fc0-85eb-25633212d6f0	2.000	3.000	\N	2	3	\N	\N	\N	2025-10-14 15:06:08.897959+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
0d12b570-bd6a-4954-9b1e-d11f2d0a4e87	4	ec27be28-343c-4bcb-9777-4b7cb0517aa0	2.000	3.000	\N	2	3	\N	\N	\N	2025-10-14 15:06:08.768225+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
51a7743a-118d-47b9-ac39-71ec9290fa80	4	48a03b54-fc21-47ba-a504-660dcd7d2675	2.000	3.000	\N	2	3	\N	\N	\N	2025-10-14 15:06:08.827429+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
b273c76d-296f-4f99-88e5-2f069222dbb6	4	fd07f0f1-7f01-48c8-8242-50fdc0c4629a	2.000	3.000	\N	2	3	\N	\N	\N	2025-10-14 15:06:08.908558+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
d3ac6456-c8c2-44b6-8952-a46702f249d1	4	620bed60-747f-4a74-8465-f9060e78531a	2.000	3.000	\N	2	3	\N	\N	\N	2025-10-14 15:06:08.875207+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
14f4dc88-9a43-44ef-a77f-e70b4893b6b4	14	6b3bc186-71b0-4192-b690-a8322376d1ef	3.000	4.000	5.000	Test 1.5	Test 2.5	\N	\N	\N	2025-11-21 03:42:01.02688+00	2025-12-01 17:09:19.676276+00	Test 5.5	7	8
245291fe-aaf8-4e5b-9c45-abcbd6e79f60	54	3a39b4d0-360f-4166-9189-19696831b47c	1.000	3.000	2.000	Test 1	Test 3	\N	\N	\N	2025-12-06 17:39:59.839471+00	2025-12-06 18:40:38.736411+00	Test 2	39	27
dc268172-992d-42a3-95e6-f7b5fc342499	54	b2d11199-83ef-4902-8b89-facab9ac9cba	3.000	4.000	2.000	Test 3	Test 4	\N	\N	\N	2025-12-06 17:39:59.88405+00	2025-12-06 18:40:38.736587+00	Test 2	39	27
f83915f7-68d1-49fe-9c84-49c57a14bd42	54	05e068ca-3b16-4e7b-ace8-331f96a556ae	5.000	2.000	4.000	Test 5	Test 2	\N	\N	\N	2025-12-06 17:39:59.927657+00	2025-12-06 18:40:38.768631+00	Test 4	39	27
26f7f1a1-a058-466a-9227-40d21bd56c80	6	11670dd8-cd03-40bc-b026-0c7d99cca37c	2.000	3.000	5.000	222	33	\N	\N	2	2025-10-14 07:02:05.056786+00	2025-11-24 02:28:56.770785+00	44.4	7	16
5c70ac16-62bf-4873-bf5b-dd8196e64492	15	11670dd8-cd03-40bc-b026-0c7d99cca37c	\N	\N	5.000	\N	\N	\N	\N	\N	2025-11-25 03:06:05.657799+00	2025-11-25 03:08:37.445085+00	Test 3.4	\N	16
6e080947-b75f-414d-9f0d-f2077dfbe5f6	14	11670dd8-cd03-40bc-b026-0c7d99cca37c	3.000	4.000	4.000	Test 1.4	Test 2.4	\N	\N	\N	2025-11-21 03:42:01.033473+00	2025-12-01 17:09:19.652682+00	Test 5.4	7	8
d435cb17-6d63-43da-a94f-7719958a1490	14	7b6be0c4-2810-4c79-b5f3-42e8679a7301	3.000	4.000	1.000	Test 1.1	Test 2.1	\N	\N	\N	2025-11-21 03:42:01.006212+00	2025-12-01 17:09:19.695274+00	Test 5.1	7	8
876945a7-0835-4938-b9ad-e46748ace5f3	56	b2d11199-83ef-4902-8b89-facab9ac9cba	3.000	2.000	1.000	Test 1.3	Test 2.2	\N	\N	\N	2025-12-04 01:00:20.831227+00	2025-12-04 05:34:26.140209+00	Test 1.3	39	8
b282afec-8fda-4d0e-94a3-0cc298ae1b9c	56	bead975d-3e21-4add-be1f-00a1fa39d02d	4.000	3.000	2.000	Test 1.4	Test 3.2	\N	\N	\N	2025-12-04 01:00:20.7391+00	2025-12-04 05:34:26.341683+00	Test 2.3	39	8
4faa78dd-709b-4e35-9e34-ed41f483899f	56	05e068ca-3b16-4e7b-ace8-331f96a556ae	1.000	3.000	4.000	Test 1.6	Test 3.2	\N	\N	\N	2025-12-04 01:00:20.670112+00	2025-12-04 05:34:26.361388+00	Test 4.4	39	8
d2397499-9c13-48ba-994c-81641bf9f756	36	11670dd8-cd03-40bc-b026-0c7d99cca37c	4.000	2.000	2.000	baik	Kurang	\N	\N	\N	2025-11-26 01:54:00.458501+00	2025-12-05 00:34:54.762582+00	Buruk	15	29
0ce2bb8d-47ad-4083-9aaf-728f0dc60978	54	da2b00b5-f21a-4d58-a670-f25fbb92bd83	5.000	1.000	4.000	Test 5	Test 1	\N	\N	\N	2025-12-06 17:39:59.938376+00	2025-12-06 18:40:38.786433+00	Test 4	39	27
3ba3c474-e6ad-4497-9c02-950d2e52d97d	54	bead975d-3e21-4add-be1f-00a1fa39d02d	2.000	5.000	3.000	Test 2	Test 5	\N	\N	\N	2025-12-06 17:39:59.880536+00	2025-12-06 18:40:38.781885+00	Test 3	39	27
039e0403-30e5-4a9e-b7e6-dd985dbd1d0c	16	7b6be0c4-2810-4c79-b5f3-42e8679a7301	4.000	\N	\N	44	\N	\N	\N	3	2025-11-13 07:46:57.85849+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
dd9c76d8-c72c-4a19-ba84-5cc1e59d0c1d	16	11670dd8-cd03-40bc-b026-0c7d99cca37c	4.000	\N	\N	44	\N	\N	\N	4	2025-11-13 07:46:57.964098+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
39e6e968-8b63-4d0f-9a41-506b87f97d9f	16	6b3bc186-71b0-4192-b690-a8322376d1ef	4.000	\N	\N	44	\N	\N	\N	4	2025-11-13 07:46:57.901007+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
e765ba66-d1c8-4c76-958a-f6e8694078c8	34	7b6be0c4-2810-4c79-b5f3-42e8679a7301	2.000	4.000	3.000	Test	Test	\N	\N	Test	2025-11-18 16:06:38.23315+00	2025-11-21 06:28:25.098111+00	Test	15	16
5346ea23-39e4-48c9-adc5-dda4bdacab16	26	6b3bc186-71b0-4192-b690-a8322376d1ef	3.000	\N	\N	rwg	\N	\N	\N	34	2025-11-18 06:58:01.522214+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
5777f87c-e4be-4895-b13f-ebf0b8889241	26	7b6be0c4-2810-4c79-b5f3-42e8679a7301	4.000	\N	\N	rdgge	\N	\N	\N	test	2025-11-18 06:58:01.544242+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
92b244f6-9a52-489d-bc1d-0ccf5420fe68	28	11670dd8-cd03-40bc-b026-0c7d99cca37c	3.000	3.000	\N	Test	Test	\N	\N	Test	2025-11-18 15:37:04.171415+00	2025-11-21 06:28:25.098111+00	\N	18	\N
e7203f5b-9eb4-494d-9b4d-973e724d79b9	28	7b6be0c4-2810-4c79-b5f3-42e8679a7301	3.000	3.000	\N	test	Test	\N	\N	Test	2025-11-18 15:37:04.271236+00	2025-11-21 06:28:25.098111+00	\N	18	\N
2f4943a3-b078-4e76-b3d8-101c6e032970	28	6b3bc186-71b0-4192-b690-a8322376d1ef	3.000	3.000	\N	Test	Test	\N	\N	Test	2025-11-18 15:37:04.219226+00	2025-11-21 06:28:25.098111+00	\N	18	\N
78837dd4-423f-4f3f-9666-7ed776c94c81	6	7b6be0c4-2810-4c79-b5f3-42e8679a7301	2.000	3.000	4.000	2	3	\N	\N	2	2025-10-14 07:02:05.056836+00	2025-11-24 02:28:56.721714+00	44.1	7	16
13d9e798-f1db-4e63-821c-ba0062658c50	6	6b3bc186-71b0-4192-b690-a8322376d1ef	2.000	3.000	5.000	222	33	\N	\N	2	2025-10-14 07:02:05.055351+00	2025-11-24 02:28:56.751235+00	44.5	7	16
634c7711-a0bb-40a8-918e-58ed91f07840	15	6b3bc186-71b0-4192-b690-a8322376d1ef	\N	\N	5.000	\N	\N	\N	\N	\N	2025-11-25 03:06:05.666685+00	2025-11-25 03:08:37.417814+00	Test 3.6	\N	16
03e3acda-899d-4050-8172-ff3e6e4c371f	4	44e4f661-7b2a-4dcf-bd6c-7bf0a6c08aca	2.000	3.000	\N	2	3	\N	\N	\N	2025-10-14 15:06:08.889728+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
7bb190d3-c6c4-4e00-8284-94f4fd78322f	4	14a48f83-b410-443a-88eb-1a9a8a136bb2	2.000	3.000	\N	2	3	\N	\N	\N	2025-10-14 15:06:08.76941+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
f3046f32-04a5-4bfc-93b3-47372219f32f	34	11670dd8-cd03-40bc-b026-0c7d99cca37c	3.000	4.000	5.000	Test	Test	\N	\N	Test	2025-11-18 16:06:38.197407+00	2025-11-21 06:28:25.098111+00	Test	15	16
e766340c-727a-4594-919d-4394f292b446	26	11670dd8-cd03-40bc-b026-0c7d99cca37c	5.000	\N	\N	wrgwg	\N	\N	\N	wrgsg	2025-11-18 06:58:01.47024+00	2025-11-21 06:28:25.098111+00	\N	\N	\N
99a63994-f3a4-4423-960c-2a6dfff10392	56	230fb99f-100b-4eb0-ac7c-f20cc8361ae9	2.000	4.000	3.000	Test 1.2	Test 4.2	\N	\N	\N	2025-12-04 01:00:20.774454+00	2025-12-04 05:34:26.12016+00	Test 3.3	39	8
419a1d85-79fe-4c42-9f8e-6a3c1bbbd4b8	56	da2b00b5-f21a-4d58-a670-f25fbb92bd83	1.000	5.000	4.000	Test 1.1	Test 5.2	\N	\N	\N	2025-12-04 01:00:20.715717+00	2025-12-04 05:34:26.323652+00	Test 4.3	39	8
f553d7f9-52f1-42a6-b0c7-49e5c77d6a52	36	7b6be0c4-2810-4c79-b5f3-42e8679a7301	1.000	5.000	4.000	Buruk	Sangat Baik	\N	\N	\N	2025-11-26 01:54:00.456845+00	2025-12-05 00:34:54.657651+00	Cukup	15	29
f3f684dd-b67a-442d-82a3-5b25abb0f138	54	230fb99f-100b-4eb0-ac7c-f20cc8361ae9	4.000	2.000	5.000	Test 4	Test 2	\N	\N	\N	2025-12-06 17:39:59.906348+00	2025-12-06 18:40:38.801576+00	Test 5	39	27
\.

--
-- TOC entry 4873 (class 0 OID 17436)
-- Dependencies: 391
-- Data for Name: appraisaltemplate; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.appraisaltemplate (template_id, name, period_id, is_active, created_at, audience, created_by, edited_by, edited_at) FROM stdin;
d17f8815-96e0-4a6b-a626-7558d43a1e01	Staff 2025	d781bb6c-471b-48df-a780-a45e17e88e86	f	2025-08-12 07:29:26.081501+00	staff	2	\N	2025-08-31 15:05:36.271297+00
c12915df-72d2-452b-a889-79e000d7825d	Nonstaff 2025	\N	t	2025-08-31 15:11:01.311566+00	nonstaff	4	\N	\N
d241460a-97cf-4556-a8cf-fdf6994fa97c	ST25	\N	t	2025-09-03 04:05:24.952422+00	staff	4	\N	\N
783a82b8-66bd-4950-993c-ae8cb8a095d3	Nonstaff	\N	t	2025-09-15 04:07:59.485402+00	staff	4	\N	2025-09-17 02:05:27.174482+00
2b9aa37d-75d3-46bc-96e9-dd7238d3b75c	NS	\N	t	2025-09-01 15:35:26.255288+00	staff	4	\N	2025-09-18 04:22:07.997233+00
dd943561-861b-4884-8ed9-9a5aa55eb0f6	tes	\N	t	2025-09-24 04:29:28.242047+00	nonstaff	4	\N	\N
3f1ae0e1-4f12-4601-9605-b639a318cd7c	NS25	\N	t	2025-10-29 00:25:53.389393+00	nonstaff	8	8	2025-10-29 00:25:53.389393+00
d16155e3-96f1-4ac9-b228-c6ded98478aa	Test Staff	\N	t	2025-11-07 08:32:50.132338+00	staff	8	8	2025-11-07 08:32:50.132338+00
680cb17b-221d-40c4-a9cd-609732da763a	Nonstaff Template 2025	\N	t	2025-11-29 17:48:45.287503+00	nonstaff	8	8	2025-11-29 17:48:45.287503+00
c1d4c4b4-dd76-4709-b38b-d862983f8181	Staff Template 2025	\N	t	2025-11-29 17:48:56.725652+00	staff	8	8	2025-11-29 17:48:56.725652+00
\.

--
-- TOC entry 4881 (class 0 OID 17591)
-- Dependencies: 399
-- Data for Name: approvals; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.approvals (approval_id, appraisal_id, approved_by, approved_role, status, note, approved_at) FROM stdin;
67468876-0835-4170-aacb-309b852b1d0b	2	8	superior_plus_one	rejected	test	2025-10-10 06:06:26.668146+00
1d7e489a-bf49-4263-88a5-07b6c9833bc4	2	8	superior_plus_one	rejected	TEST2	2025-10-10 14:35:13.562454+00
594afd31-e19b-4596-80d5-4e992dd7369f	2	8	superior_plus_one	approved	DITERIMA	2025-10-10 14:35:58.875499+00
eee16c08-6d32-4312-a595-46d662e58d85	2	8	superior_plus_one	approved	DITERIMA	2025-10-10 14:36:00.219089+00
\.

--
-- TOC entry 4907 (class 0 OID 110340)
-- Dependencies: 430
-- Data for Name: dyn_guard_catalog; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.dyn_guard_catalog (guard_code, label, description) FROM stdin;
ALWAYS_TRUE	Selalu lolos	Selalu mengembalikan TRUE
HAS_PLUSONE	Punya atasan tingkat dua	User memiliki atasan tingkat dua
NO_PLUSONE	Tidak punya atasan tingkat dua	User tidak punya atasan tingkat dua
IS_DEPT_HEAD	Role Dept Head	User adalah seorang Departemen Head
IS_MANAGER_OR_ABOVE	Manager Keatas	User adalah seseorang dengan jabatan Group Head atau di atasnya
IS_STAFF_OR_NONSTAFF	Karyawan	User adalah seorang karyawan
DECISION_IS_APPROVE	Disetujui	Pengajuan disetujui atasan
DECISION_IS_REQUEST_CHANGES	Ditolak	Pengajuan ditolak atasan
\.

--
-- TOC entry 4893 (class 0 OID 104390)
-- Dependencies: 416
-- Data for Name: dyn_role; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.dyn_role (role_code, role_name, description) FROM stdin;
staff	Staff	Karyawan staff
nonstaff	Non Staff	Karyawan non-staff
direct_superior	Direct Superior	Atasan langsung
superior_plus_one	Superior +1	Atasan +1
admin_dept	Admin Dept	Admin Departemen
admin	Admin	Global Admin
deptHead	Dept Head	Departement Head
groupHead	Group Head	Group Head
cLevel	C Level	Board Of Directors : CFO, COO, CCO
\.

--
-- TOC entry 4896 (class 0 OID 104550)
-- Dependencies: 419
-- Data for Name: dyn_workflow_actor; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.dyn_workflow_actor (stage_code, role_code, can_edit, can_view, can_submit, can_calibrate) FROM stdin;
plan_draft	dept_head	t	t	t	f
plan_draft	admin	f	f	f	f
plan_draft	staff	t	t	t	f
plan_review_dept_head	deptHead	t	t	t	f
plan_review_direct	direct_superior	t	t	t	f
plan_review_plusone	superior_plus_one	t	t	t	f
COMPLETED	admin_dept	f	f	f	f
review_final	admin	t	t	t	f
plan_draft	admin_dept	f	f	f	f
review_dept_head	deptHead	t	t	t	t
review_group_head	groupHead	t	t	t	t
scoring_direct	direct_superior	t	t	t	f
review_cLevel	cLevel	t	t	t	t
scoring_plusone	superior_plus_one	t	t	t	f
plan_draft	group_head	f	f	f	f
plan_draft	nonstaff	t	t	t	f
scoring_self	nonstaff	t	t	t	f
scoring_self	staff	t	t	t	f
scoring_plusone	staff	f	t	f	f
scoring_plusone	nonstaff	f	t	f	f
scoring_direct	nonstaff	f	t	f	f
scoring_direct	staff	f	t	f	f
review_group_head	nonstaff	f	t	f	f
review_group_head	staff	f	t	f	f
review_final	nonstaff	f	t	f	f
review_final	staff	f	t	f	f
review_dept_head	nonstaff	f	t	f	f
review_dept_head	staff	f	t	f	f
plan_review_plusone	nonstaff	f	t	f	f
plan_review_plusone	staff	f	t	f	f
plan_review_direct	nonstaff	f	t	f	f
plan_review_direct	staff	f	t	f	f
plan_review_dept_head	nonstaff	f	t	f	f
plan_review_dept_head	staff	f	t	f	f
plan_draft	direct_superior	t	t	t	f
plan_draft	deptHead	t	t	t	f
plan_draft	superior_plus_one	t	t	t	f
plan_review_dept_head	admin	t	t	t	f
\.

--
-- TOC entry 4900 (class 0 OID 106351)
-- Dependencies: 423
-- Data for Name: dyn_workflow_audit; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.dyn_workflow_audit (audit_id, appraisal_id, from_stage, to_stage, note, acted_by, acted_at) FROM stdin;
1	6	scoring_self	scoring_direct	tester:advance	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-08 23:56:59.392195+00
7	19	plan_draft	plan_review_dept_head	submit:plan_draft	cd5b0054-22c8-4fa1-8f9b-4f8bb9eb1e3a	2025-11-10 12:46:34.899022+00
8	6	scoring_self	scoring_direct	Employee submitted: 3	cb6ddc57-cfb3-4f15-bbfa-765bce27e4ef	2025-11-10 12:47:26.910694+00
9	2	plan_draft	plan_review_dept_head	submit:plan_draft	cb6ddc57-cfb3-4f15-bbfa-765bce27e4ef	2025-11-10 12:50:47.706217+00
10	2	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 07:52:37.274493+00
11	2	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 07:52:53.399346+00
12	2	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 07:53:04.363218+00
13	2	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 08:06:01.58579+00
14	19	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 08:06:09.22204+00
15	2	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 08:06:16.092391+00
16	2	plan_review_dept_head	plan_draft	Request Changes: ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 08:24:04.8374+00
17	19	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 08:24:12.899543+00
18	2	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 08:24:35.27705+00
19	2	plan_review_dept_head	plan_draft	Request Changes: ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 08:50:03.975782+00
20	19	plan_review_dept_head	plan_draft	Request Changes: ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 08:50:41.250685+00
21	2	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 08:53:02.944266+00
22	2	plan_review_dept_head	plan_draft	Request Changes: ubah	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 09:07:29.697017+00
23	19	plan_review_dept_head	plan_draft	Request Changes: ubah	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 09:07:36.432952+00
24	2	plan_review_dept_head	plan_draft	Request Changes: UBAH	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 14:09:44.745659+00
25	19	plan_review_dept_head	plan_draft	Request Changes: UBAH	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 14:09:57.594396+00
26	2	plan_review_dept_head	plan_draft	Request Changes: Ubah	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 14:10:35.906533+00
27	2	plan_review_dept_head	plan_draft	Request Changes: ubah	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-11 14:44:22.592417+00
28	2	plan_review_dept_head	plan_draft	Request Changes: Ubah	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-12 00:06:54.12165+00
29	19	plan_review_dept_head	plan_draft	Request Changes: ubah	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-12 03:33:28.820706+00
30	2	plan_review_dept_head	plan_draft	Request Changes: ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:06:53.262357+00
31	2	plan_review_dept_head	scoring_self	Plan Approved: OK	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:07:21.113221+00
32	2	plan_review_dept_head	scoring_self	Plan Approved: OK	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:09:17.109524+00
33	2	plan_review_dept_head	plan_draft	Request Changes: ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:15:44.123613+00
34	19	plan_review_dept_head	plan_draft	Request Changes: ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:16:13.952411+00
35	19	plan_review_dept_head	plan_draft	Request Changes: ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:17:32.851162+00
36	2	plan_review_dept_head	plan_draft	Request Changes: Ubah lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:37:06.860335+00
37	2	plan_draft	plan_review_dept_head	Employee submitted plan	cb6ddc57-cfb3-4f15-bbfa-765bce27e4ef	2025-11-13 07:37:50.224419+00
38	2	plan_review_dept_head	scoring_self	Plan Approved: next one	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:38:15.856728+00
39	19	plan_review_dept_head	plan_draft	Request Changes: perlu ubah	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:44:47.423478+00
40	19	plan_draft	plan_review_dept_head	Employee submitted plan	cd5b0054-22c8-4fa1-8f9b-4f8bb9eb1e3a	2025-11-13 07:45:39.443967+00
41	19	plan_review_dept_head	scoring_self	Plan Approved: lanjut	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-13 07:46:12.023136+00
42	16	scoring_self	scoring_direct	Employee submitted: 4	cd5b0054-22c8-4fa1-8f9b-4f8bb9eb1e3a	2025-11-13 07:47:03.86101+00
43	16	scoring_direct	scoring_plusone	Employee submitted: 4	cd5b0054-22c8-4fa1-8f9b-4f8bb9eb1e3a	2025-11-13 08:16:38.994794+00
44	6	scoring_direct	scoring_plusone	Superior Comment: Test	edf403b7-95a1-4874-a21c-be6450ee98cd	2025-11-13 14:04:28.794517+00
45	6	scoring_plusone	review_dept_head	+1 Comment: 4	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-13 15:00:05.437715+00
46	6	scoring_plusone	review_dept_head	+1 Comment: 43	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-14 05:27:06.989365+00
47	6	review_dept_head	review_group_head	Approved	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-14 05:28:10.656518+00
48	6	review_group_head	review_final	Return	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-14 05:30:31.899139+00
49	6	review_final	scoring_plusone	kembalikan	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-14 12:48:57.074696+00
50	6	scoring_plusone	review_dept_head	+1 Comment: lanjut	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-14 12:50:13.745821+00
51	22	plan_draft	plan_review_dept_head	Employee submitted plan	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-14 13:59:13.964139+00
52	22	plan_review_dept_head	plan_draft	Request Changes: return	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-16 14:59:03.172501+00
53	6	review_dept_head	review_group_head	Approved	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-16 15:16:41.575443+00
54	22	plan_draft	plan_review_plusone	Employee submitted plan	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-16 15:17:21.403562+00
55	6	review_group_head	review_final	Approved	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-16 15:19:01.913755+00
56	6	review_final	COMPLETED	lanjut	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-17 05:18:45.403984+00
57	6	review_final	COMPLETED	sudah 	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-17 07:24:38.752216+00
58	7	scoring_self	scoring_direct	Employee submitted: ok	cb6ddc57-cfb3-4f15-bbfa-765bce27e4ef	2025-11-18 06:06:43.782124+00
59	7	scoring_direct	scoring_plusone	Superior Comment: sip	edf403b7-95a1-4874-a21c-be6450ee98cd	2025-11-18 06:10:39.081861+00
60	7	scoring_plusone	review_dept_head	+1 Comment: sipwewew	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-18 06:12:37.650836+00
61	25	plan_draft	plan_review_dept_head	Employee submitted plan	828ab3da-114b-4cac-b382-eac0b6fae94b	2025-11-18 06:45:28.978154+00
62	25	plan_review_dept_head	plan_draft	Request Changes: Buat lagi	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-18 06:46:44.166966+00
63	25	plan_draft	plan_review_dept_head	Employee submitted plan	828ab3da-114b-4cac-b382-eac0b6fae94b	2025-11-18 06:52:35.311498+00
64	25	plan_review_dept_head	scoring_self	Plan Approved: OK	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-18 06:52:47.629217+00
65	26	scoring_self	scoring_direct	Employee submitted: test	828ab3da-114b-4cac-b382-eac0b6fae94b	2025-11-18 06:58:05.000835+00
66	26	scoring_direct	scoring_plusone	Superior Comment: 5	edf403b7-95a1-4874-a21c-be6450ee98cd	2025-11-18 06:59:54.310077+00
67	26	scoring_plusone	review_dept_head	+1 Comment: test	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-18 07:03:02.883083+00
68	26	review_dept_head	review_group_head	43	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-18 07:09:29.369766+00
69	26	review_group_head	review_final	4	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-18 07:13:25.674293+00
70	26	review_final	COMPLETED	Approved	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-18 07:15:42.613507+00
71	29	plan_draft	plan_review_direct	Employee submitted plan	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-18 15:31:59.840374+00
72	29	plan_review_direct	scoring_self	Plan Approved: approve	0d403512-0826-4ef0-9265-e9fff3ef7631	2025-11-18 15:33:46.743611+00
73	28	scoring_self	scoring_direct	Employee submitted: Test	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-18 15:37:12.525291+00
74	28	scoring_direct	scoring_plusone	Superior Comment: Test	0d403512-0826-4ef0-9265-e9fff3ef7631	2025-11-18 15:39:03.741443+00
75	28	scoring_direct	scoring_plusone	Superior Comment: lanjut	0d403512-0826-4ef0-9265-e9fff3ef7631	2025-11-18 16:00:04.836459+00
76	12	plan_draft	plan_review_dept_head	Employee submitted plan	24f72287-466c-414f-9f50-5db89150d0a2	2025-11-18 16:01:58.639554+00
77	12	plan_review_dept_head	plan_draft	Request Changes: Kembali	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-18 16:02:51.119486+00
78	12	plan_draft	plan_review_dept_head	Employee submitted plan	24f72287-466c-414f-9f50-5db89150d0a2	2025-11-18 16:02:58.495383+00
79	12	plan_review_dept_head	scoring_self	Plan Approved: OK	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-18 16:03:06.542905+00
80	13	scoring_self	scoring_direct	Employee submitted: Test	24f72287-466c-414f-9f50-5db89150d0a2	2025-11-18 16:03:34.38567+00
81	33	plan_draft	plan_review_dept_head	Employee submitted plan	ae39a963-be28-4a95-91df-0ee1cdaed5e1	2025-11-18 16:05:03.761845+00
82	33	plan_review_dept_head	scoring_self	Plan Approved: Test	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-18 16:05:54.10521+00
83	34	scoring_self	scoring_direct	Employee submitted: Test	ae39a963-be28-4a95-91df-0ee1cdaed5e1	2025-11-18 16:06:42.503732+00
84	34	scoring_direct	scoring_plusone	Superior Comment: Test	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-18 16:08:11.813157+00
85	34	scoring_plusone	review_dept_head	+1 Comment: Test	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-18 16:18:46.28584+00
86	34	review_dept_head	review_group_head	Approved	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-18 16:21:02.156862+00
87	34	review_group_head	review_final	Approved	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-18 16:22:23.576877+00
88	34	review_final	COMPLETED	sudah selesai	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-19 06:04:58.574041+00
89	15	scoring_self	scoring_direct	Employee submitted: Test	cb6ddc57-cfb3-4f15-bbfa-765bce27e4ef	2025-11-19 06:20:39.437421+00
90	15	scoring_direct	scoring_plusone	Superior Comment: Test	edf403b7-95a1-4874-a21c-be6450ee98cd	2025-11-19 06:27:04.148369+00
91	7	review_dept_head	review_group_head	tes	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-20 17:30:01.719456+00
92	7	review_group_head	review_final	return	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-21 01:23:48.679908+00
93	6	review_final	scoring_plusone	return	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-21 01:23:49.157892+00
94	14	scoring_self	scoring_direct	Employee submitted: Test 1	24f72287-466c-414f-9f50-5db89150d0a2	2025-11-21 03:42:06.058488+00
95	14	scoring_direct	scoring_plusone	Superior Comment: Test 2	edf403b7-95a1-4874-a21c-be6450ee98cd	2025-11-21 03:43:23.201932+00
96	14	scoring_plusone	review_dept_head	+1 Comment: Test 3	ae39a963-be28-4a95-91df-0ee1cdaed5e1	2025-11-21 03:48:29.816347+00
97	14	review_dept_head	review_group_head	balik	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-21 05:23:18.636087+00
98	14	review_group_head	review_final	balik	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-21 05:27:18.316035+00
99	14	review_final	scoring_plusone	balik	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-21 05:46:35.073801+00
100	14	scoring_plusone	review_dept_head	+1 Comment: Test 3	ae39a963-be28-4a95-91df-0ee1cdaed5e1	2025-11-21 05:47:41.956449+00
101	14	review_dept_head	scoring_plusone	balik	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-24 02:20:21.670879+00
102	6	scoring_plusone	review_dept_head	+1 Comment: lanjut	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-24 02:22:18.437518+00
103	6	review_dept_head	review_group_head	sudah lanjut	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-24 02:22:56.040741+00
104	6	review_group_head	review_final	Approved	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-24 02:28:59.831472+00
105	6	review_final	COMPLETED	sudah	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-24 02:58:29.64427+00
106	38	plan_draft	plan_review_plusone	Employee submitted plan	12737970-2066-449a-bf3b-e9dc771ae7c0	2025-11-24 03:01:52.164503+00
107	41	plan_draft	plan_review_direct	Employee submitted plan	6e139210-6c29-4b2a-a3f3-94cd471e51da	2025-11-24 03:04:02.545568+00
108	10	plan_draft	plan_review_dept_head	Employee submitted plan	79bc5caa-edf3-4a21-a054-79dbbd920b21	2025-11-24 03:13:36.7535+00
109	7	review_final	COMPLETED	Approved	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-25 03:02:28.869964+00
110	10	plan_review_dept_head	plan_draft	Request Changes: Coba lagi	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-25 03:03:19.109061+00
111	15	scoring_plusone	review_dept_head	+1 Comment: Test	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-25 03:06:08.556187+00
112	15	review_dept_head	scoring_plusone	back	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-25 03:07:30.546658+00
113	15	scoring_plusone	review_dept_head	+1 Comment: Test	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-25 03:07:44.478699+00
114	15	review_dept_head	review_group_head	lanjut	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-25 03:08:00.214812+00
115	15	review_group_head	review_final	Approved	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-25 03:08:39.058463+00
116	15	review_final	COMPLETED	Approved	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-25 03:09:57.637882+00
117	13	scoring_direct	scoring_plusone	Superior Comment: Test	edf403b7-95a1-4874-a21c-be6450ee98cd	2025-11-25 03:38:48.526204+00
118	13	scoring_plusone	review_dept_head	+1 Comment: Sudah	ae39a963-be28-4a95-91df-0ee1cdaed5e1	2025-11-25 03:42:19.482729+00
119	14	scoring_plusone	review_dept_head	+1 Comment: Test 5.6	ae39a963-be28-4a95-91df-0ee1cdaed5e1	2025-11-25 03:43:13.515956+00
120	14	review_dept_head	review_group_head	lanjutkan	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-25 03:45:29.324719+00
121	13	review_dept_head	review_group_head	Bulk Action	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-25 03:45:36.937163+00
122	13	review_group_head	scoring_plusone	balik	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-25 03:52:52.420921+00
123	14	review_group_head	review_final	Bulk Action	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-25 03:52:57.874043+00
124	35	scoring_self	scoring_direct	Employee submitted: Test	ae39a963-be28-4a95-91df-0ee1cdaed5e1	2025-11-25 06:34:37.677288+00
125	35	scoring_direct	scoring_plusone	Superior Comment: Test	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-25 06:37:12.577909+00
126	35	scoring_plusone	review_dept_head	+1 Comment: Test 	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-25 06:39:22.516976+00
127	35	review_dept_head	review_group_head	Approved	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-25 06:41:29.571276+00
128	35	review_group_head	review_final	Bulk Action	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-25 07:10:46.454007+00
129	35	review_final	COMPLETED	Bulk Action	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-11-25 07:11:32.754311+00
130	30	scoring_self	scoring_direct	Employee submitted: TEST 1	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-26 01:44:33.232129+00
131	36	scoring_self	scoring_direct	Employee submitted: Test 1	ae39a963-be28-4a95-91df-0ee1cdaed5e1	2025-11-26 01:54:08.302808+00
132	36	scoring_direct	scoring_plusone	Superior Comment: Test 2	58a13fe7-5ddf-40c1-b7bd-edba996a1e3b	2025-11-26 01:58:14.370843+00
133	36	scoring_plusone	review_dept_head	+1 Comment: Test 3	22e422a2-e36c-4f5e-8663-413916b737dd	2025-11-26 02:00:49.023681+00
134	14	review_final	COMPLETED	Approved	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-12-01 17:27:21.865902+00
135	56	scoring_self	scoring_direct	Employee submitted: Test 1	e34a96f8-4b2a-42b5-9814-6c4de83ce802	2025-12-04 01:00:41.197393+00
136	56	scoring_direct	scoring_plusone	Superior Comment: Test 2	144a5953-4c70-4a0b-8069-418d4d7c4650	2025-12-04 01:07:06.054112+00
137	56	scoring_plusone	review_dept_head	+1 Comment: Test 3	3f1cf7c4-d7a2-48e1-998c-935402f851c5	2025-12-04 01:14:46.390817+00
138	56	review_dept_head	review_group_head	Approved	3f1cf7c4-d7a2-48e1-998c-935402f851c5	2025-12-04 01:16:37.713316+00
139	56	review_group_head	scoring_plusone	retry	92ab262a-4fe6-42f4-8027-19edf33ed3d7	2025-12-04 01:26:10.373223+00
140	56	scoring_plusone	review_dept_head	+1 Comment: Test 3	3f1cf7c4-d7a2-48e1-998c-935402f851c5	2025-12-04 01:26:48.385582+00
141	56	review_dept_head	review_group_head	Approved	3f1cf7c4-d7a2-48e1-998c-935402f851c5	2025-12-04 01:30:28.108322+00
142	56	review_group_head	review_cLevel	e	92ab262a-4fe6-42f4-8027-19edf33ed3d7	2025-12-04 01:31:05.387662+00
143	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 03:55:48.502164+00
144	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 03:56:47.05236+00
145	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 04:04:45.64793+00
146	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 04:31:20.13899+00
147	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 04:33:39.957708+00
148	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 04:37:29.367478+00
149	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 04:37:51.760722+00
150	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 04:48:25.916536+00
151	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 04:55:58.862769+00
152	56	review_cLevel	review_final	Bulk Action	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 04:56:03.427291+00
153	36	review_dept_head	review_group_head	Approved	3f1cf7c4-d7a2-48e1-998c-935402f851c5	2025-12-04 04:59:08.005879+00
154	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 05:01:18.629683+00
155	56	review_cLevel	review_final	Bulk Action	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 05:02:57.429765+00
156	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 05:03:55.835924+00
157	56	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-04 05:26:55.202783+00
158	56	review_final	COMPLETED	Approved	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-12-04 05:34:28.611259+00
159	36	review_group_head	review_cLevel	Bulk Action	92ab262a-4fe6-42f4-8027-19edf33ed3d7	2025-12-04 06:26:28.028768+00
160	54	scoring_self	scoring_direct	Employee submitted: TEST Employee	e34a96f8-4b2a-42b5-9814-6c4de83ce802	2025-12-05 01:49:07.698656+00
161	54	scoring_self	scoring_direct	Employee submitted: TEST Self	e34a96f8-4b2a-42b5-9814-6c4de83ce802	2025-12-06 17:40:04.470381+00
162	54	scoring_direct	scoring_plusone	Superior Comment: TEST Direct	144a5953-4c70-4a0b-8069-418d4d7c4650	2025-12-06 17:42:01.896467+00
163	54	scoring_plusone	review_dept_head	Superior Comment: Test Direct	144a5953-4c70-4a0b-8069-418d4d7c4650	2025-12-06 17:42:17.967278+00
164	54	scoring_self	scoring_direct	Employee submitted: TEST Self	e34a96f8-4b2a-42b5-9814-6c4de83ce802	2025-12-06 18:11:59.914357+00
165	54	scoring_direct	scoring_plusone	Superior Comment: Test Direct	144a5953-4c70-4a0b-8069-418d4d7c4650	2025-12-06 18:14:38.869745+00
166	54	scoring_plusone	review_dept_head	+1 Comment: TEST Plusone	3f1cf7c4-d7a2-48e1-998c-935402f851c5	2025-12-06 18:16:44.950857+00
167	54	scoring_plusone	review_dept_head	+1 Comment: TEST Plusone	3f1cf7c4-d7a2-48e1-998c-935402f851c5	2025-12-06 18:40:41.35788+00
168	54	review_dept_head	review_group_head	Approved	3f1cf7c4-d7a2-48e1-998c-935402f851c5	2025-12-06 18:43:40.816876+00
169	54	review_group_head	review_cLevel	Bulk Action	92ab262a-4fe6-42f4-8027-19edf33ed3d7	2025-12-06 18:44:02.634536+00
170	54	review_cLevel	review_final	Approved	303bc449-5796-40b9-b369-c0b0236bf05d	2025-12-06 18:44:48.908634+00
171	54	review_final	COMPLETED	Bulk Action	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	2025-12-06 18:45:11.651564+00
172	54	review_dept_head	review_group_head	Approved	3f1cf7c4-d7a2-48e1-998c-935402f851c5	2025-12-06 18:48:12.9879+00
173	54	review_group_head	review_cLevel	Approved	92ab262a-4fe6-42f4-8027-19edf33ed3d7	2025-12-06 18:49:25.700878+00
\.

--
-- TOC entry 4898 (class 0 OID 104565)
-- Dependencies: 421
-- Data for Name: dyn_workflow_binding; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.dyn_workflow_binding (binding_id, period_id, first_stage) FROM stdin;
2	9bd7d60b-6eeb-4590-988f-b2fc0c4d2abc	plan_draft
3	a09f0256-2a3c-41d4-adf1-727dc1860159	scoring_self
4	71ed8467-96cf-4f78-bfe3-fdbc46e5e580	scoring_self
5	417ca493-a941-4498-bf1b-ca0b66fbba72	scoring_self
\.

--
-- TOC entry 4895 (class 0 OID 104532)
-- Dependencies: 418
-- Data for Name: dyn_workflow_edge; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.dyn_workflow_edge (from_stage, to_stage, guard_code, priority, edge_id) FROM stdin;
scoring_self	scoring_direct	ALWAYS_TRUE	10	16
scoring_plusone	review_dept_head	ALWAYS_TRUE	10	18
review_dept_head	review_group_head	ALWAYS_TRUE	10	22
plan_review_dept_head	plan_draft	DECISION_IS_REQUEST_CHANGES	5	31
plan_review_plusone	plan_draft	DECISION_IS_REQUEST_CHANGES	15	32
plan_review_direct	plan_draft	DECISION_IS_REQUEST_CHANGES	25	33
plan_review_dept_head	scoring_self	DECISION_IS_APPROVE	10	19
plan_review_direct	scoring_self	DECISION_IS_APPROVE	30	24
plan_review_plusone	scoring_self	DECISION_IS_APPROVE	20	23
plan_draft	plan_review_plusone	HAS_PLUSONE	20	20
plan_draft	plan_review_direct	NO_PLUSONE	30	21
plan_draft	plan_review_dept_head	IS_STAFF_OR_NONSTAFF	10	15
scoring_direct	review_dept_head	NO_PLUSONE	30	26
review_final	COMPLETED	DECISION_IS_APPROVE	10	37
scoring_direct	review_group_head	NO_PLUSONE	40	27
scoring_direct	review_final	NO_PLUSONE	50	28
scoring_plusone	review_group_head	IS_MANAGER_OR_ABOVE	30	29
scoring_plusone	review_final	IS_MANAGER_OR_ABOVE	40	30
review_dept_head	scoring_plusone	DECISION_IS_REQUEST_CHANGES	5	34
review_final	scoring_plusone	DECISION_IS_REQUEST_CHANGES	5	36
review_group_head	scoring_plusone	DECISION_IS_REQUEST_CHANGES	5	35
scoring_direct	scoring_plusone	HAS_PLUSONE	10	17
review_group_head	review_cLevel	DECISION_IS_APPROVE	10	38
review_cLevel	review_final	DECISION_IS_APPROVE	10	40
\.

--
-- TOC entry 4894 (class 0 OID 104524)
-- Dependencies: 417
-- Data for Name: dyn_workflow_stage; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.dyn_workflow_stage (stage_code, label, is_terminal) FROM stdin;
plan_draft	Plan Draft	f
plan_review_dept_head	Plan Review Dept Head	f
plan_review_plusone	Plan Review Superior (+1)	f
plan_review_direct	Plan Review Direct	f
scoring_self	Self Scoring	f
scoring_direct	Direct Scoring	f
scoring_plusone	Superior (+1) Scoring	f
review_dept_head	Dept Head Review	f
review_group_head	Group Head Review	f
COMPLETED	Completed	t
review_final	Final Review	f
review_cLevel	Directorate Review	f
\.

--
-- TOC entry 4882 (class 0 OID 17611)
-- Dependencies: 400
-- Data for Name: nonstaffrecord; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.nonstaffrecord (record_id, employee_id, appraisal_id, absence_days, sick_days, warning_1, warning_2, warning_3, blockade, created_by, created_at, updated_at) FROM stdin;
4bce598f-7abb-4b3b-9f62-5716167fb6bc	22	36	3	2	f	f	t	t	\N	2025-11-20 06:16:55.645837+00	2025-12-04 00:56:51.778354+00
9e817ff4-85d4-4df0-b84b-573ea15e21cc	11	14	8	10	t	t	f	t	\N	2025-11-21 05:51:12.867206+00	2025-12-04 00:56:51.778354+00
27b91e6a-f750-4e14-9d9c-b5fa57b21376	6	15	3	4	t	f	f	f	\N	2025-11-24 02:26:19.039306+00	2025-12-04 00:56:51.778354+00
7e437da9-02af-4e7d-83b3-aaeb3e10037d	6	7	4	3	t	t	f	f	\N	2025-11-24 02:26:44.821325+00	2025-12-04 00:56:51.778354+00
bedb5fc0-f55f-4111-804b-5719bedec6b6	6	6	1	4	t	f	f	f	\N	2025-11-24 02:27:24.046946+00	2025-12-04 00:56:51.778354+00
d701c7ab-c3fc-4cba-939c-ba7f5e4b4d66	11	13	4	2	t	t	f	f	\N	2025-11-25 03:38:33.957671+00	2025-12-04 00:56:51.778354+00
6e2e5952-93a6-45bb-8d72-e97a119ab929	42	56	5	4	t	f	f	f	\N	2025-12-04 00:33:32.830823+00	2025-12-04 00:56:51.778354+00
7d73d7e7-f303-408d-9395-2b38cc4a1dd1	13	16	2	0	t	f	f	f	\N	2025-12-04 00:58:02.219392+00	2025-12-04 00:58:02.219392+00
3c62bcc0-8a2b-4093-a03f-d1cbfae56648	22	35	0	5	f	f	f	t	\N	2025-12-04 00:58:02.219392+00	2025-12-04 00:58:02.219392+00
a2d98fbb-7318-4c52-8cf3-ebf4daa8fc60	12	24	0	0	f	f	f	f	\N	2025-12-04 00:58:02.219392+00	2025-12-04 00:58:02.219392+00
aa6feb22-f657-4dae-ad60-962ba97f38c1	42	54	3	4	t	t	f	f	\N	2025-12-05 07:25:58.187219+00	2025-12-05 07:25:58.187219+00
\.

--
-- TOC entry 4909 (class 0 OID 114261)
-- Dependencies: 433
-- Data for Name: organizational_unit; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.organizational_unit (unit_id, name, unit_type, parent_unit_id) FROM stdin;
6	IT	DEPARTMENT	9
7	OHS	DEPARTMENT	10
8	Environment	DEPARTMENT	10
11	Supply Chain	DEPARTMENT	\N
13	Tata Wisata (TW)	DEPARTMENT	\N
12	General Affairs (GA)	DEPARTMENT	\N
15	Human Capital (HC)	DEPARTMENT	\N
19	Metallurgy	DEPARTMENT	\N
22	Mining	GROUP	\N
18	Mining	DEPARTMENT	22
21	Project	DEPARTMENT	23
14	Maintenance	DEPARTMENT	23
9	ICT	GROUP	5
24	Finance	GROUP	5
23	Project-Procces-Maintenance	GROUP	25
16	Procces Plant	DEPARTMENT	23
20	Accounting	DEPARTMENT	24
17	Commercial	DEPARTMENT	24
10	HS&E	GROUP	25
5	CFO	DIRECTORATE	\N
25	COO	DIRECTORATE	\N
28	CCO	DIRECTORATE	\N
\.

--
-- TOC entry 4890 (class 0 OID 73269)
-- Dependencies: 410
-- Data for Name: plusone_decision; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.plusone_decision (decision_id, appraisal_id, decided_by, decision, comment, decided_at) FROM stdin;
1	2	edf403b7-95a1-4874-a21c-be6450ee98cd	request_changes	tes	2025-09-30 06:40:06.839013+00
2	6	cf46d8dc-aabb-419d-82d0-f68a5aa06c7f	approve	4	2025-10-14 08:26:02.992189+00
\.

--
-- TOC entry 4871 (class 0 OID 17401)
-- Dependencies: 389
-- Data for Name: reportrel; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.reportrel (id, employee_id, direct_superior_id, superior_plus1_id, valid_from, valid_to) FROM stdin;
6	4	7	\N	2025-09-29	2025-10-08
10	4	\N	\N	2025-10-09	2025-10-14
13	4	\N	\N	2025-10-14	2025-10-14
12	5	4	8	2025-10-09	2025-10-13
14	5	7	8	2025-10-14	\N
11	6	4	8	2025-10-09	2025-10-13
15	6	7	8	2025-10-14	\N
18	12	7	8	2025-10-30	\N
24	18	\N	\N	2025-11-07	\N
25	19	\N	\N	2025-11-07	\N
19	15	\N	\N	2025-11-06	2025-11-07
26	15	16	\N	2025-11-07	2025-11-07
27	15	16	18	2025-11-07	\N
20	14	\N	\N	2025-11-06	2025-11-07
28	14	17	19	2025-11-07	\N
21	16	\N	\N	2025-11-06	2025-11-07
29	16	18	\N	2025-11-07	\N
22	17	\N	\N	2025-11-06	2025-11-07
30	17	19	\N	2025-11-07	\N
16	10	7	8	2025-10-15	2025-11-07
32	22	15	16	2025-11-07	\N
17	11	7	8	2025-10-17	2025-11-07
33	11	7	22	2025-11-07	\N
31	10	\N	\N	2025-11-07	2025-11-07
34	10	5	8	2025-11-07	\N
23	13	\N	\N	2025-11-06	2025-11-09
35	13	7	8	2025-11-09	\N
36	20	7	8	2025-11-14	\N
37	23	7	8	2025-11-21	\N
39	24	\N	\N	2025-11-21	\N
38	21	\N	\N	2025-11-21	2025-11-24
40	21	24	14	2025-11-24	\N
53	28	29	\N	2025-11-29	\N
54	37	\N	\N	2025-11-29	\N
56	35	36	37	2025-11-29	\N
57	27	28	29	2025-11-29	\N
42	33	\N	\N	2025-11-29	2025-11-29
58	33	34	35	2025-11-29	\N
43	39	\N	\N	2025-11-29	2025-11-29
59	39	27	28	2025-11-29	\N
44	38	39	\N	2025-11-29	2025-11-29
60	38	39	27	2025-11-29	\N
45	32	33	\N	2025-11-29	2025-11-29
61	32	33	34	2025-11-29	\N
46	31	32	\N	2025-11-29	2025-11-29
62	31	32	33	2025-11-29	\N
47	25	\N	\N	2025-11-29	2025-11-29
63	25	26	27	2025-11-29	\N
48	30	\N	\N	2025-11-29	2025-11-29
64	30	28	29	2025-11-29	\N
49	36	\N	\N	2025-11-29	2025-11-29
65	36	37	\N	2025-11-29	\N
51	41	\N	\N	2025-11-29	2025-11-29
66	41	35	36	2025-11-29	\N
50	40	\N	\N	2025-11-29	2025-11-29
67	40	41	36	2025-11-29	\N
52	34	\N	36	2025-11-29	2025-11-29
68	34	35	36	2025-11-29	\N
55	26	\N	28	2025-11-29	2025-11-29
69	26	27	28	2025-11-29	\N
70	42	39	27	2025-11-30	\N
41	29	\N	\N	2025-11-29	2025-12-03
71	29	8	24	2025-12-03	2025-12-03
72	29	\N	\N	2025-12-03	\N
\.

--
-- TOC entry 4869 (class 0 OID 17382)
-- Dependencies: 387
-- Data for Name: roleassignment; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.roleassignment (id, employee_id, role, assigned_at) FROM stdin;
154	14	deptHead	2025-11-07 09:02:39.361086+00
155	14	direct_superior	2025-11-07 09:02:39.361086+00
156	14	staff	2025-11-07 09:02:39.361086+00
157	14	superior_plus_one	2025-11-07 09:02:39.361086+00
158	16	direct_superior	2025-11-07 09:02:58.476053+00
159	16	groupHead	2025-11-07 09:02:58.476053+00
160	16	staff	2025-11-07 09:02:58.476053+00
161	16	superior_plus_one	2025-11-07 09:02:58.476053+00
162	17	direct_superior	2025-11-07 09:03:09.028926+00
163	17	groupHead	2025-11-07 09:03:09.028926+00
164	17	staff	2025-11-07 09:03:09.028926+00
165	17	superior_plus_one	2025-11-07 09:03:09.028926+00
171	22	staff	2025-11-07 09:13:47.647109+00
172	22	superior_plus_one	2025-11-07 09:13:47.647109+00
173	22	direct_superior	2025-11-07 09:13:47.647109+00
21	8	superior_plus_one	2025-10-09 06:27:32.955331+00
22	8	direct_superior	2025-10-09 06:27:32.973947+00
174	11	staff	2025-11-07 09:14:26.663504+00
175	18	direct_superior	2025-11-07 10:43:16.732569+00
25	8	admin	2025-10-09 07:50:13.724368+00
176	18	staff	2025-11-07 10:43:16.732569+00
177	18	superior_plus_one	2025-11-07 10:43:16.732569+00
38	7	direct_superior	2025-10-30 02:30:32.03382+00
39	7	superior_plus_one	2025-10-30 02:30:32.03382+00
185	6	staff	2025-11-08 13:38:34.357431+00
186	13	direct_superior	2025-11-09 03:48:13.947936+00
187	13	staff	2025-11-09 03:48:13.947936+00
188	20	nonstaff	2025-11-14 13:41:46.162948+00
189	12	staff	2025-11-18 06:40:02.967993+00
190	23	staff	2025-11-21 03:13:53.632086+00
191	23	direct_superior	2025-11-21 03:13:53.632086+00
194	24	direct_superior	2025-11-21 03:14:49.072798+00
195	24	staff	2025-11-21 03:14:49.072798+00
196	24	superior_plus_one	2025-11-21 03:14:49.072798+00
197	21	staff	2025-11-24 02:29:57.341189+00
198	21	direct_superior	2025-11-24 02:29:57.341189+00
199	10	admin_dept	2025-11-24 02:30:43.241698+00
200	10	staff	2025-11-24 02:30:43.241698+00
62	5	nonstaff	2025-10-30 14:51:28.659774+00
63	5	direct_superior	2025-10-30 14:51:28.659774+00
142	19	staff	2025-11-07 08:59:17.2129+00
143	19	direct_superior	2025-11-07 08:59:17.2129+00
144	19	superior_plus_one	2025-11-07 08:59:17.2129+00
150	15	staff	2025-11-07 09:02:18.655223+00
151	15	deptHead	2025-11-07 09:02:18.655223+00
152	15	superior_plus_one	2025-11-07 09:02:18.655223+00
153	15	direct_superior	2025-11-07 09:02:18.655223+00
229	28	groupHead	2025-11-29 17:22:14.924119+00
230	28	direct_superior	2025-11-29 17:22:14.924119+00
231	28	superior_plus_one	2025-11-29 17:22:14.924119+00
232	28	staff	2025-11-29 17:22:14.924119+00
233	37	direct_superior	2025-11-29 17:22:34.854394+00
234	37	cLevel	2025-11-29 17:22:34.854394+00
235	37	superior_plus_one	2025-11-29 17:22:34.854394+00
239	35	staff	2025-11-29 17:24:00.264789+00
240	35	direct_superior	2025-11-29 17:24:00.264789+00
241	35	superior_plus_one	2025-11-29 17:24:00.264789+00
242	35	deptHead	2025-11-29 17:24:00.264789+00
243	27	staff	2025-11-29 17:24:25.583012+00
244	27	direct_superior	2025-11-29 17:24:25.583012+00
245	27	superior_plus_one	2025-11-29 17:24:25.583012+00
246	27	deptHead	2025-11-29 17:24:25.583012+00
247	33	nonstaff	2025-11-29 17:25:31.299623+00
248	33	direct_superior	2025-11-29 17:25:31.299623+00
249	33	superior_plus_one	2025-11-29 17:25:31.299623+00
250	39	direct_superior	2025-11-29 17:25:54.4774+00
251	39	superior_plus_one	2025-11-29 17:25:54.4774+00
252	39	staff	2025-11-29 17:25:54.4774+00
253	38	staff	2025-11-29 17:26:05.485784+00
254	38	admin_dept	2025-11-29 17:26:05.485784+00
255	32	nonstaff	2025-11-29 17:26:18.114685+00
256	32	direct_superior	2025-11-29 17:26:18.114685+00
257	31	nonstaff	2025-11-29 17:26:34.866229+00
258	25	staff	2025-11-29 17:26:49.164613+00
259	30	staff	2025-11-29 17:27:09.142943+00
260	36	groupHead	2025-11-29 17:27:21.925317+00
261	36	direct_superior	2025-11-29 17:27:21.925317+00
262	36	superior_plus_one	2025-11-29 17:27:21.925317+00
263	41	direct_superior	2025-11-29 17:28:23.317645+00
264	41	staff	2025-11-29 17:28:23.317645+00
265	41	superior_plus_one	2025-11-29 17:28:23.317645+00
266	40	admin_dept	2025-11-29 17:28:48.210093+00
267	40	staff	2025-11-29 17:28:48.210093+00
268	34	staff	2025-11-29 17:29:07.790731+00
269	34	direct_superior	2025-11-29 17:29:07.790731+00
270	34	superior_plus_one	2025-11-29 17:29:07.790731+00
271	26	staff	2025-11-29 17:29:29.633958+00
272	26	direct_superior	2025-11-29 17:29:29.633958+00
273	26	superior_plus_one	2025-11-29 17:29:29.633958+00
274	42	nonstaff	2025-11-30 16:49:29.415437+00
278	29	cLevel	2025-12-03 18:10:29.19874+00
279	29	superior_plus_one	2025-12-03 18:10:29.19874+00
280	29	direct_superior	2025-12-03 18:10:29.19874+00
\.

--
-- TOC entry 4879 (class 0 OID 17538)
-- Dependencies: 397
-- Data for Name: staffcustomsubaspect; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.staffcustomsubaspect (dynamic_id, appraisal_id, aspect_id, name, weight, description, created_at, updated_at, score_self, comment_self, score_superior, comment_superior, scored_at_superior, score_superior_plus_1, comment_superior_plus_1, scored_at_superior_plus_1, superior_editor_id, plusone_editor_id) FROM stdin;
9b075a13-c565-4f69-ba1d-01f20e575098	38	ce983f41-53a3-4416-8564-90e652875409	Test 2.1	20.000	\N	2025-11-24 03:01:29.47683+00	2025-11-24 03:01:29.47683+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
465d7400-6e82-4e79-b43e-c205db32a4af	38	ce983f41-53a3-4416-8564-90e652875409	Test 4.1	5.000	\N	2025-11-24 03:01:48.774208+00	2025-11-24 03:01:48.774208+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
2ac392f4-633f-4e9e-b928-4044925260a7	41	ce983f41-53a3-4416-8564-90e652875409	Test 1.1	15.000	\N	2025-11-24 03:03:02.816056+00	2025-11-24 03:03:02.816056+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
91adb177-d061-4f7d-bd47-cf8467898e70	41	ce983f41-53a3-4416-8564-90e652875409	Test 3.1	7.000	\N	2025-11-24 03:03:47.770042+00	2025-11-24 03:03:47.770042+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
cf6256d8-8ac8-49d9-b724-04daa5805362	12	ce983f41-53a3-4416-8564-90e652875409	potong rumput	30.000	test	2025-10-17 00:50:33.575975+00	2025-12-01 17:09:19.653526+00	3	Test 1.3	4	Test 2.3	\N	3	Test 5.3	\N	7	8
d2074360-a135-414f-bd71-5cff44a6f667	12	ce983f41-53a3-4416-8564-90e652875409	buang sampah	20.000	test	2025-10-17 00:50:52.540005+00	2025-12-01 17:09:19.649705+00	3	Test 1.2	4	Test 2.2	\N	3	Test 5.2	\N	7	8
c2f344d2-ceec-45df-95a9-ce2834e1882f	33	ce983f41-53a3-4416-8564-90e652875409	Test1	25.000	Test	2025-11-18 16:04:50.578968+00	2025-12-05 00:34:54.77772+00	2	Kurang	4	Baik	\N	5	Sangat Baik	\N	15	29
b1275eaa-8261-4e60-8ede-28ab2c6191a7	33	ce983f41-53a3-4416-8564-90e652875409	Test2	25.000	Test	2025-11-18 16:05:00.688539+00	2025-12-05 00:34:54.789603+00	3	Cukup	3	Cukup	\N	4	Baik	\N	15	29
4adf5f1f-c063-453b-8e90-c8111bfb7b2b	2	ce983f41-53a3-4416-8564-90e652875409	dolor	25.000	dolor	2025-09-25 02:28:49.823055+00	2025-11-25 03:08:37.421353+00	2	22	2	Test	\N	2	Test 3.2	\N	7	16
d7bf2600-45cf-4e58-8da5-93fade5af133	2	ce983f41-53a3-4416-8564-90e652875409	ipsum	25.000	ipsum dolor sit amet	2025-09-23 03:18:32.606469+00	2025-11-25 03:08:37.421033+00	2	2	2	Test	\N	3	Test 3.3	\N	7	16
cb6bcf17-899a-478e-9700-5911e4721f74	10	ce983f41-53a3-4416-8564-90e652875409	sit	10.000	amet3	2025-10-15 01:42:39.648874+00	2025-11-21 06:28:25.098111+00	3	3	4	4	\N	\N	\N	\N	\N	\N
ff46b43e-dc68-415e-b9c7-27d3ffd71b27	10	ce983f41-53a3-4416-8564-90e652875409	dolor	20.000	sit3	2025-10-15 01:42:28.369897+00	2025-11-21 06:28:25.098111+00	3	3	4	4	\N	\N	\N	\N	\N	\N
c7591785-f4b6-4df4-9ce9-9d2faa1917ab	10	ce983f41-53a3-4416-8564-90e652875409	lorem	20.000	ipsum3	2025-10-15 01:42:10.69431+00	2025-11-21 06:28:25.098111+00	3	3	4	4	\N	\N	\N	\N	\N	\N
d808d5b2-dc08-4463-ae6f-e19dfad4136d	25	ce983f41-53a3-4416-8564-90e652875409	Integration	10.000	wegwg	2025-11-18 06:45:03.814728+00	2025-11-21 06:28:25.098111+00	5	wrgwgr	\N	\N	\N	\N	\N	\N	\N	\N
a2f0a60b-116b-4475-9e72-74383a5eaaf8	22	ce983f41-53a3-4416-8564-90e652875409	Test 1	20.000	Test 1 Lorem Ipsum	2025-11-14 13:58:15.936355+00	2025-11-21 06:28:25.098111+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
2ccfeebb-0d2c-4072-af79-9278954987ad	22	ce983f41-53a3-4416-8564-90e652875409	Test 3	10.000	Test 3 Lorem Ipsum	2025-11-14 13:59:01.297434+00	2025-11-21 06:28:25.098111+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
0b18694d-282a-40e3-bf99-dfc5b7f418e0	22	ce983f41-53a3-4416-8564-90e652875409	Test 2	10.000	Test 2 Lorem Ipsum	2025-11-14 13:58:38.256045+00	2025-11-21 06:28:25.098111+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
aff9b8f2-7d54-4672-8eaf-78dd1b89ecdc	22	ce983f41-53a3-4416-8564-90e652875409	Test 4	10.000	Test 4 Lorem Ipsum	2025-11-16 15:17:17.614566+00	2025-11-21 06:28:25.098111+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
c7cb275f-4fe8-4fd0-802a-a18fc1863569	29	ce983f41-53a3-4416-8564-90e652875409	Test2	20.000	Test	2025-11-18 15:31:48.993897+00	2025-11-21 06:28:25.098111+00	3	Test	3	Test	\N	\N	\N	\N	18	\N
1d669813-7b79-49ce-9b42-5a98be1f85c1	29	ce983f41-53a3-4416-8564-90e652875409	Test1	10.000	Test	2025-11-18 15:31:39.676588+00	2025-11-21 06:28:25.098111+00	3	Test	3	Test	\N	\N	\N	\N	18	\N
4689f3da-5882-486a-9f00-0d527a832d9e	29	ce983f41-53a3-4416-8564-90e652875409	Test3	20.000	Test	2025-11-18 15:31:56.686443+00	2025-11-21 06:28:25.098111+00	3	Test	3	Test	\N	\N	\N	\N	18	\N
fc258856-f514-4c40-afa9-a122c188b17e	38	ce983f41-53a3-4416-8564-90e652875409	Test 1.1	20.000	\N	2025-11-24 03:01:15.394329+00	2025-11-24 03:01:15.394329+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
84d89b30-e097-4225-8408-b640c9eed5b8	38	ce983f41-53a3-4416-8564-90e652875409	Test 3.1	5.000	\N	2025-11-24 03:01:37.751495+00	2025-11-24 03:01:37.751495+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
af9cfb87-a4cd-4ae2-9d3a-58bfea6fbc38	41	ce983f41-53a3-4416-8564-90e652875409	Test 2.1	25.000	\N	2025-11-24 03:03:34.970715+00	2025-11-24 03:03:34.970715+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
a2a2333f-7229-44fd-b5fa-55e8125f4a8b	41	ce983f41-53a3-4416-8564-90e652875409	Test 4.1	3.000	\N	2025-11-24 03:03:57.962011+00	2025-11-24 03:03:57.962011+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
4c13dcb3-30f5-4edc-a1b7-5ac7a0a1b36c	25	ce983f41-53a3-4416-8564-90e652875409	Configuration	10.000	5	2025-11-18 06:44:09.436411+00	2025-11-21 06:28:25.098111+00	4	wrvrv	\N	\N	\N	\N	\N	\N	\N	\N
0614fd9e-83b7-4d4c-86d1-59cd4a11ad4d	25	ce983f41-53a3-4416-8564-90e652875409	Assessment Ricef	10.000	efaeq	2025-11-18 06:44:50.631743+00	2025-11-21 06:28:25.098111+00	4	aef	\N	\N	\N	\N	\N	\N	\N	\N
544c7d4a-9668-4091-9513-974e946fdd14	25	ce983f41-53a3-4416-8564-90e652875409	Training	10.000	3	2025-11-18 06:44:23.697249+00	2025-11-21 06:28:25.098111+00	4	wrgwrg	\N	\N	\N	\N	\N	\N	\N	\N
e1e36326-96c0-4a41-a070-4e96228c08f7	25	ce983f41-53a3-4416-8564-90e652875409	Authorization	10.000	we	2025-11-18 06:45:21.421492+00	2025-11-21 06:28:25.098111+00	4	wew	\N	\N	\N	\N	\N	\N	\N	\N
2ea82efe-8449-4f05-85a6-d1081a7a8b3a	19	ce983f41-53a3-4416-8564-90e652875409	Inisiatif	20.000	Mengerjakan 44	2025-11-09 15:40:00.502161+00	2025-11-21 06:28:25.098111+00	4	44	\N	\N	\N	\N	\N	\N	\N	\N
9d79e04c-636f-4cf8-a08e-9ec1b54e973b	19	ce983f41-53a3-4416-8564-90e652875409	Kebersihan	20.000	Membuang Sampah44	2025-11-09 15:37:52.433141+00	2025-11-21 06:28:25.098111+00	4	44	\N	\N	\N	\N	\N	\N	\N	\N
757f9fb6-9ca2-43d3-b939-6852ad89bdb0	19	ce983f41-53a3-4416-8564-90e652875409	Kepatuhan	10.000	Tepat 4	2025-11-10 12:46:30.864357+00	2025-11-21 06:28:25.098111+00	4	44	\N	\N	\N	\N	\N	\N	\N	\N
\.

--
-- TOC entry 4874 (class 0 OID 17451)
-- Dependencies: 392
-- Data for Name: templateaspect; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.templateaspect (aspect_id, template_id, name, weight, order_index, custom_item_weight, custom_max_items, editable_staff, editable_nonstaff) FROM stdin;
fa1a170a-daee-4b4b-9f69-633b3410d141	3f1ae0e1-4f12-4601-9605-b639a318cd7c	tyo	50.000	1	\N	\N	f	f
ed4f5d7b-bb1b-48d1-9007-8cc6de7b3b2f	3f1ae0e1-4f12-4601-9605-b639a318cd7c	aspek	30.000	2	\N	\N	f	f
90b8d0de-f496-4ddf-91b2-20d968c08414	d16155e3-96f1-4ac9-b228-c6ded98478aa	Target 1	50.000	1	\N	\N	t	f
6b0822be-bfb6-4b48-a3c7-c1ddeefb3ce4	d16155e3-96f1-4ac9-b228-c6ded98478aa	Target 2	20.000	2	\N	\N	f	f
d5fc20c2-ee46-4c8b-9a53-3a0d0cf612dc	d16155e3-96f1-4ac9-b228-c6ded98478aa	Target 3	30.000	3	\N	\N	f	f
dabc3c1f-bd13-4542-b611-b061f0800ec4	c12915df-72d2-452b-a889-79e000d7825d	Job Application Indicator	50.000	1	\N	\N	f	f
d2842d80-9434-4603-b151-5902e2b170e6	c12915df-72d2-452b-a889-79e000d7825d	Individual Behavior Indicator	30.000	2	\N	\N	f	f
46d7102e-b749-4406-8a28-250195b2a2d5	c12915df-72d2-452b-a889-79e000d7825d	Individual Activities Indicator	20.000	3	\N	\N	f	f
6eef55a1-757a-4f79-9b2c-fd1a33f2f18e	680cb17b-221d-40c4-a9cd-609732da763a	Job Application Indicator	50.000	1	\N	\N	f	f
dc973362-50ce-4ab8-acc2-96f30c657f6e	680cb17b-221d-40c4-a9cd-609732da763a	Individual Behavior Indicator	30.000	2	\N	\N	f	f
8075027a-a6f2-4efb-97ea-9291624cbd13	680cb17b-221d-40c4-a9cd-609732da763a	Individual Activities Indicator	20.000	3	\N	\N	f	f
59c322e9-fdf6-4dbf-b025-7e0dbc86ce1b	c1d4c4b4-dd76-4709-b38b-d862983f8181	Individual Key Performance Indicator	50.000	1	\N	\N	t	f
120487b5-99ac-4a33-b338-d92683531852	c1d4c4b4-dd76-4709-b38b-d862983f8181	Mandatory Key Performance Indicator	30.000	2	\N	\N	f	f
a47dfd2a-037d-4f6b-9dc2-7489d8120c96	c1d4c4b4-dd76-4709-b38b-d862983f8181	Self Development Objectives	10.000	3	\N	\N	t	f
ce83ae8e-53a8-41c3-ad32-7df687a6f511	c1d4c4b4-dd76-4709-b38b-d862983f8181	Core Values	10.000	4	\N	\N	f	f
b8fa57ee-6721-47e8-8670-79374db54c07	d17f8815-96e0-4a6b-a626-7558d43a1e01	Test1	30.000	1	\N	\N	t	f
a1f795bf-6711-4f7c-9be5-7d0a8f0ee60f	d17f8815-96e0-4a6b-a626-7558d43a1e01	Test2	20.000	2	\N	\N	f	f
a9bcd284-70fe-46b0-856a-7a994d0f18d5	d17f8815-96e0-4a6b-a626-7558d43a1e01	Test3	40.000	3	\N	\N	t	f
86ed7e2a-2c5c-4256-af78-0cf19872779e	d17f8815-96e0-4a6b-a626-7558d43a1e01	Test4	10.000	4	\N	\N	f	f
49cb4bda-42c3-4f19-b69f-e0fc887dee33	2b9aa37d-75d3-46bc-96e9-dd7238d3b75c	KPI	50.000	1	\N	\N	t	f
c5280d99-45dd-48f5-af5d-a48efa1be33a	d241460a-97cf-4556-a8cf-fdf6994fa97c	Aspect	10.000	1	\N	\N	f	f
bbc39127-0e9f-4d27-8056-6dd064cf0a58	d241460a-97cf-4556-a8cf-fdf6994fa97c	Aspect3	30.000	4	\N	\N	f	f
ce983f41-53a3-4416-8564-90e652875409	d241460a-97cf-4556-a8cf-fdf6994fa97c	aspect1	50.000	2	\N	\N	t	f
5f5fc8f6-dbc6-457c-ae3e-2884cff599f5	783a82b8-66bd-4950-993c-ae8cb8a095d3	Apecf	50.000	1	\N	\N	f	f
d4341381-1e66-4465-a59e-7660f0bf7f20	dd943561-861b-4884-8ed9-9a5aa55eb0f6	zd	10.000	2	\N	\N	f	f
44eb5daa-245e-47dc-8e0a-84f618cfbf17	dd943561-861b-4884-8ed9-9a5aa55eb0f6	apect	80.000	1	\N	\N	f	f
e03b5760-b6d1-439a-a9ee-6677ed53e51a	d241460a-97cf-4556-a8cf-fdf6994fa97c	Aspect2	10.000	3	\N	\N	f	f
ff74ea70-214b-4bab-b10d-ef68fed81be4	dd943561-861b-4884-8ed9-9a5aa55eb0f6	ape	10.000	3	\N	\N	f	f
\.

--
-- TOC entry 4875 (class 0 OID 17467)
-- Dependencies: 393
-- Data for Name: templatesubaspect; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.templatesubaspect (subaspect_id, aspect_id, name, weight, order_index) FROM stdin;
86ae662d-8e89-4e8b-b948-5ea3139f9410	6b0822be-bfb6-4b48-a3c7-c1ddeefb3ce4	sub target 3	5.000	2
51133f64-1f89-4d99-97fc-be14b649c02c	d5fc20c2-ee46-4c8b-9a53-3a0d0cf612dc	sub target 4	5.000	2
14f23aa0-dd55-4a61-8136-5f9865c678c3	86ed7e2a-2c5c-4256-af78-0cf19872779e	Test42	5.000	2
792f73cb-aa4c-4b80-aa4c-31025d5541a3	d5fc20c2-ee46-4c8b-9a53-3a0d0cf612dc	tesdf	5.000	3
13e0c846-4839-4d60-a4e2-06bdbf03c78e	6b0822be-bfb6-4b48-a3c7-c1ddeefb3ce4	sdf	5.000	3
897d1940-8358-48ff-902c-1e2af8fb1afe	6b0822be-bfb6-4b48-a3c7-c1ddeefb3ce4	daf	0.000	5
799e8aee-2715-4125-a088-1628a51cdba5	a1f795bf-6711-4f7c-9be5-7d0a8f0ee60f	Test21	5.000	1
472b0e4e-1179-4a5b-aeca-721802a9397b	a1f795bf-6711-4f7c-9be5-7d0a8f0ee60f	Test34	5.000	4
da2b00b5-f21a-4d58-a670-f25fbb92bd83	6eef55a1-757a-4f79-9b2c-fd1a33f2f18e	Job Responsibility	50.000	1
230fb99f-100b-4eb0-ac7c-f20cc8361ae9	dc973362-50ce-4ab8-acc2-96f30c657f6e	Co-Worker Interaction	10.000	1
b2d11199-83ef-4902-8b89-facab9ac9cba	dc973362-50ce-4ab8-acc2-96f30c657f6e	Job Attitude	10.000	2
bead975d-3e21-4add-be1f-00a1fa39d02d	dc973362-50ce-4ab8-acc2-96f30c657f6e	Self Development	10.000	3
3a39b4d0-360f-4166-9189-19696831b47c	8075027a-a6f2-4efb-97ea-9291624cbd13	Attendance & Achievement	10.000	1
05e068ca-3b16-4e7b-ace8-331f96a556ae	8075027a-a6f2-4efb-97ea-9291624cbd13	Warning & Appreciation	10.000	2
ed699623-afb1-4d84-a97e-a065e4592cc0	120487b5-99ac-4a33-b338-d92683531852	Cost Effectiveness / Improvement	15.000	1
229b6027-f61a-4a27-9dd9-dd6bbd885474	120487b5-99ac-4a33-b338-d92683531852	Compliance / Governance	15.000	2
1b43c1ac-f859-4ea3-8fcc-beb9ce472a31	ce83ae8e-53a8-41c3-ad32-7df687a6f511	Excellence	2.000	3
b7b61ca9-1a75-4d1b-a73e-17791551d82e	ce83ae8e-53a8-41c3-ad32-7df687a6f511	Trust	2.000	1
a412aa95-b50f-4b90-b248-c52b1f5bc17f	49cb4bda-42c3-4f19-b69f-e0fc887dee33	tes	30.000	1
ab79256c-dd98-4290-83bc-9e2f9f1dcdfe	ce83ae8e-53a8-41c3-ad32-7df687a6f511	Unity	2.000	2
86460d89-565c-4322-82e5-936326b2b001	ce83ae8e-53a8-41c3-ad32-7df687a6f511	Innovation	2.000	4
8e2d127d-6ae1-4cf9-89d4-275268bfa3b5	ce83ae8e-53a8-41c3-ad32-7df687a6f511	Delivering Enduring Results & Growth	2.000	5
7b6be0c4-2810-4c79-b5f3-42e8679a7301	c5280d99-45dd-48f5-af5d-a48efa1be33a	sub aspect	10.000	1
5dc65da0-ccc1-4147-8b29-a198bbeb1e54	d4341381-1e66-4465-a59e-7660f0bf7f20	asf	12.000	1
65a22208-591d-4229-aeac-e91ce4a1b3ae	44eb5daa-245e-47dc-8e0a-84f618cfbf17	tes	10.000	1
11670dd8-cd03-40bc-b026-0c7d99cca37c	e03b5760-b6d1-439a-a9ee-6677ed53e51a	qeadf	10.000	1
6b3bc186-71b0-4192-b690-a8322376d1ef	bbc39127-0e9f-4d27-8056-6dd064cf0a58	sub aspect	30.000	1
76966bd7-db6a-4fc0-85eb-25633212d6f0	dabc3c1f-bd13-4542-b611-b061f0800ec4	tes1	30.000	1
4cd7b709-03c8-4f0f-bddd-75d40c57b338	dabc3c1f-bd13-4542-b611-b061f0800ec4	sdo	15.000	2
48a03b54-fc21-47ba-a504-660dcd7d2675	dabc3c1f-bd13-4542-b611-b061f0800ec4	tes3	20.000	3
14a48f83-b410-443a-88eb-1a9a8a136bb2	d2842d80-9434-4603-b151-5902e2b170e6	adfadf	21.000	1
ec27be28-343c-4bcb-9777-4b7cb0517aa0	d2842d80-9434-4603-b151-5902e2b170e6	ad	9.000	2
fd07f0f1-7f01-48c8-8242-50fdc0c4629a	d2842d80-9434-4603-b151-5902e2b170e6	kef	5.000	3
44e4f661-7b2a-4dcf-bd6c-7bf0a6c08aca	46d7102e-b749-4406-8a28-250195b2a2d5	tes	10.000	1
620bed60-747f-4a74-8465-f9060e78531a	46d7102e-b749-4406-8a28-250195b2a2d5	tes2	5.000	2
f947a998-9147-4bab-8084-8d685b2b77aa	44eb5daa-245e-47dc-8e0a-84f618cfbf17	30	30.000	2
a58fad17-5558-4cf5-bec6-d7ea64c407e5	44eb5daa-245e-47dc-8e0a-84f618cfbf17	tes2	40.000	3
e40d3304-0ff0-46a9-b631-31e1a0948cf4	fa1a170a-daee-4b4b-9f69-633b3410d141	sub	20.000	1
56e4119a-2005-4ca2-b6e5-08e7160503ae	a1f795bf-6711-4f7c-9be5-7d0a8f0ee60f	test	5.000	3
6229ac9b-0e8d-48f5-aebd-9e0be86f84ef	86ed7e2a-2c5c-4256-af78-0cf19872779e	Test41	3.000	1
4148cc44-b4ba-4b69-9e7e-77a73b2c473d	d5fc20c2-ee46-4c8b-9a53-3a0d0cf612dc	sub target 1	10.000	1
92f62ada-9acc-4e70-a14e-b3dbaa46f8c9	6b0822be-bfb6-4b48-a3c7-c1ddeefb3ce4	sub target 2	10.000	1
ee91db71-c0cc-457d-b691-5dd2e8b4f97c	86ed7e2a-2c5c-4256-af78-0cf19872779e	test	2.000	3
569d8a67-e95b-4062-ab1d-81ff5f476ab7	a1f795bf-6711-4f7c-9be5-7d0a8f0ee60f	Test22	5.000	2
\.

--
-- TOC entry 4910 (class 0 OID 114325)
-- Dependencies: 434
-- Data for Name: unit_manager; Type: TABLE DATA; Schema: pap; Owner: -
--


COPY pap.unit_manager (unit_id, employee_id, management_role) FROM stdin;
20	14	Accounting Department Head
24	17	Finance Group Head
6	27	IT Department Head
9	28	ICT Group Head
14	35	Maintenance Department Head
23	36	Group Head
5	29	Chief Financial Officer
25	37	Chief Operating Officer
\.

--
-- TOC entry 4888 (class 0 OID 46627)
-- Dependencies: 407
-- Data for Name: year_template; Type: TABLE DATA; Schema: pap; Owner: -
--

INSERT INTO
    "PAP".year_template (
        year,
        staff_template_id,
        nonstaff_template_id,
        created_at,
        created_by
    )
VALUES (
        2025,
        'c1d4c4b4-dd76-4709-b38b-d862983f8181',
        '680cb17b-221d-40c4-a9cd-609732da763a',
        '2025-09-04 14:39:51.124325+00',
        4
    );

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