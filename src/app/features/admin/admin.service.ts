import { supabase } from '../../core/supabase.client';
import { Injectable, inject } from '@angular/core';
import { RolesService } from '../../core/roles.service';
import { AppraisalService } from '../../core/appraisal.service';

export interface DisciplinaryRecord {
  record_id?: string;
  employee_id: number;
  appraisal_id: number;
  absence_days: number;
  sick_days: number;
  warning_1: boolean;
  warning_2: boolean;
  warning_3: boolean;
  blockade: boolean;
}

export interface DisciplinaryReportRow {
  record_id: string; // dari nonstaffrecord
  employee_id: number;
  appraisal_id: number;
  absence_days: number;
  sick_days: number;
  warning_1: boolean;
  warning_2: boolean;
  warning_3: boolean;
  blockade: boolean;
  created_at: string;
  User: { // dari join User
    employee_id: number;
    name: string | null;
    email?: string | null;
    company: string | null;
    department?: string | null;
    position: string | null;
  } | null;
  appraisal: { // dari join appraisal
    period_id: string;
    appraisalperiod: { // dari join appraisalperiod
      name: string | null;
    } | null;
  } | null;
}

export interface HistoryRow {
  appraisal_id: number;
  employee_name: string;
  employee_email: string;
  employee_position: string;
  period_label: string;
  year: number;
  dyn_stage: string;
  total_score: number | null;
  calibrated_score?: number | null;
  calibrated_note?: string | null;
  calibrated_by_name?: string | null;
  submitted_at: string | null;
  disciplinary_record: DisciplinaryRecord | null;
}
export interface SuperiorScoringAspectItem {
  source: 'fixed' | 'custom';
  subaspect_id?: string | null;
  dynamic_id?: string | null;
  name: string;
  weight: number;
  score_self: number | null;
  comment_self: string | null;
  score_superior: number | null;
  comment_superior: string | null;
}
export interface SuperiorScoringAspect {
  aspect_id: string;
  name: string;
  aspect_weight: number;
  order_index: number;
  items: SuperiorScoringAspectItem[];
}
export interface SuperiorScoringPlan {
  appraisal_id: number;
  employee: { employee_id: number; name: string; position?: string;
  department?: string;};
  period: { period_id: string; label: string; is_open: boolean };
  aspects: SuperiorScoringAspect[];
  overall_comment: string | null;
  overall_comment_self?: string;
  disciplinary_record?: DisciplinaryRecord | null;
}
export interface PendingReviewRow {
  appraisal_id: number;
  employee_name: string;
  employee_position: string;
  period_label: string;
  submitted_at: string | null;
    status: 'pending' | 'returned' | 'submitted' | string;
  kind: 'plan' | 'scoring';
}
export interface PendingPlusOneRow {
  appraisal_id: number;
  employee_name: string;
  employee_position: string;
  employee_department: string | null;
  period_label: string;
  submitted_at: string;
  kind: 'plan' | 'scoring';
  status: 'pending' | 'returned' | 'submitted' | string;
  total_score: number | null;
  calibrated_score?: number | null;
  calibrated_note?: string | null;
  can_calibrate?: boolean;
}
export interface ReviewAspect {
  aspect_id: string;
  name: string;
  aspect_weight: number;
  editable_staff: boolean;
  editable_nonstaff: boolean;
  items: Array<{
    dynamic_id?: string | null;
    subaspect_id?: string | null;
    name: string;
    description: string | null;
    weight: number;
    source: 'fixed' | 'custom';
    score_self?: number | null;
    comment_self?: string | null;
    score_superior?: number | null;
    comment_superior?: string | null;
    score_superior_plus_1?: number | null;
    comment_superior_plus_1?: string | null;
    superior_editor_name?: string | null;
    plusone_editor_name?: string | null;
  }>
}
export interface ReviewPlan {
  appraisal_id: number;
  employee: {
    employee_id: number;
    name: string;
    position: string;
    department: string;
  };
  period: {
    period_id: string;
    label: string;
  };
  status: 'submitted' | 'revision_requested' | 'approved' | 'returned';
  is_period_open?: boolean;
  overall_comment_self?: string | null;
  overall_comment_superior?: string | null;
  overall_comment_plusone?: string | null;
  submitted_at?: string | null;
  calibrated_score?: number | null;
  calibrated_note?: string | null;
  calibrated_by_name?: string | null;
  disciplinary_record?: any | null;
  aspects: ReviewAspect[];

}
export interface EarlyPlanData {
  plan_status: 'draft' | 'submitted' | 'returned' | 'approved';
  plan_review_note: string | null;
  aspects: EarlyPlanAspect[];
}
export interface EarlyPlanAspect {
  aspect_id: string;
  name: string;
  order_index: number;
  custom_item_weight: number | null;
  custom_max_items: number | null;
  items: EarlyPlanItem[];
  aspect_weight: number;
}
export interface EarlyPlanItem {
  dynamic_id: string;
  appraisal_id: number;
  aspect_id: string;
  name: string;
  description: string | null;
  weight: number;
  created_at?: string;
}
export type RoleName =
  | 'admin'
  | 'staff'
  | 'nonstaff'
  | 'direct_superior'
  | 'superior_plus_one'
  | 'visitor'
  | 'deptHead'
  | 'groupHead'
  | 'cLevel'
  | 'admin_dept';
export type Audience = 'staff' | 'nonstaff';
export type PeriodName = string;
export interface PeriodRow {
  period_id: string;
  year: number;
  name: PeriodName;
  period?: string;
  is_active: boolean;
  is_open: boolean;
  start_at?: string | null;
  end_at?: string | null;
  plan_edit?: boolean;
  staff_template_id?: string | null;
  staff_template_name?: string | null;
  nonstaff_template_id?: string | null;
  nonstaff_template_name?: string | null;
  show_for_staff_plan?: boolean;
  show_for_nonstaff_plan?: boolean;
  dyn_stage?: string | null;
}
export interface TemplateRow {
  template_id: string;
  name: string;
  audience: Audience;
  is_active?: boolean | null;
  created_at?: string | null;
  created_by?: number | null;
  created_by_name?: string | null;
  edited_by_name?: string | null;
}
export type AdminCandidateRow = {
  employee_id: number;
  name: string;
  email: string;
}
export interface AdminUserRow {
  employee_id: number;
  unit_id: number | null;
  username?: string | null;
  email?: string | null;
  name?: string | null;
  department?: string | null;
  position?: string | null;
  company?: string | null;
  roles: RoleName[];
  direct_id?: number | null;
  plus_one_id?: number | null;
  direct_name?: string | null;
  plus_one_name?: string | null;
}
export interface AdminDashboardData {
  period: { year: number; name: string; period?: string; is_active: boolean } | null;
  usersByRole: { role: RoleName; count: number }[];
  totals: {
    total_appraisals: number;
    draft: number;
    in_review: number;
    submitted: number;
    finalized: number;
    self_submitted: number;
    superior_submitted: number;
    plusone_submitted: number;
  };
}
export interface AspectUpsert {
  aspect_id?: string;
  template_id: string;
  name: string;
  weight: number;
  order_index: number;
  editable_staff?: boolean;
  editable_nonstaff?: boolean;
}
export interface SubAspectUpsert {
  subaspect_id?: string;
  aspect_id: string;
  name: string;
  weight: number;
  order_index: number;
}
/*  Helpers  */
const toAudienceText = (v: any): Audience => {
  const s = String(v ?? '').toLowerCase();
  return s === 'nonstaff' ? 'nonstaff' : 'staff';
};
const isNoColumnErr = (e: any) => e && String(e.code) === 'PGRST116';
const isUniqueViolation = (e: any) => e && String(e.code) === '23505';
const detectPeriodKind = (name: string): 'early' | 'other' =>
  (name || '').toLowerCase().includes('early') ? 'early' : 'other';
const boolOr = (a?: boolean | null, b?: boolean | null) => !!(a ?? b ?? false);
function mapAnyToReviewPlan(raw: any): ReviewPlan {
  return {
    appraisal_id: Number(raw.appraisal_id),
    employee: {
      employee_id: Number(raw.employee_id ?? 0),
      name: String(raw.employee_name ?? raw.employee?.name ?? ''),
      position: String(raw.employee_position ?? raw.employee?.position ?? ''),
      department: String(raw.employee_department ?? raw.employee?.department ?? ''),
    },
    period: {
      period_id: String(raw.period_id ?? raw.period?.period_id ?? ''),
      label: String(raw.period_label ?? raw.period?.label ?? ''),
    },
    status: (raw.status ?? 'submitted') as ReviewPlan['status'],
    submitted_at: raw.submitted_at ?? null,
    overall_comment_self: raw.overall_comment_self ?? null,
    overall_comment_superior: raw.overall_comment_superior ?? null,
    overall_comment_plusone: raw.overall_comment_plusone ?? null,
    aspects: (raw.aspects ?? []).map((a: any) => ({
      aspect_id: String(a.aspect_id),
      name: String(a.name ?? a.aspect_name ?? ''),
      aspect_weight: Number(a.aspect_weight ?? 0),
      editable_staff: !!a.editable_staff,
      editable_nonstaff: !!a.editable_nonstaff,
      items: (a.items ?? []).map((it: any) => ({
        dynamic_id: it.dynamic_id ?? null,
        subaspect_id: it.subaspect_id ?? null,
        name: String(it.name ?? ''),
        description: it.description ?? null,
        weight: Number(it.weight ?? 0),
        source: it.source === 'custom' ? 'custom' : 'fixed',
        score_self: it.score_self,
        comment_self: it.comment_self,
        score_superior: it.score_superior,
        comment_superior: it.comment_superior,
        score_superior_plus_1: it.score_superior_plus_1,
        comment_superior_plus_1: it.comment_superior_plus_1,
        superior_editor_name: it.superior_editor_name,
        plusone_editor_name: it.plusone_editor_name
      })),
    })),
  };
}

@Injectable({ providedIn: 'root' })
export class AdminService {
  private readonly NON_VISITOR: RoleName[] = [
    'admin', 'staff', 'nonstaff', 'direct_superior', 'superior_plus_one'
  ];

  private rolesService = inject(RolesService);
  private appraisalService = inject(AppraisalService);

  /* =========================== HISTORY  =========================== */
  async getMyHistory(year: number): Promise<HistoryRow[]> {
    const { data, error } = await supabase.rpc('get_my_history', { p_year: year });
    if (error) throw error;
    return data || [];
  }
  async getSuperiorHistory(year: number): Promise<HistoryRow[]> {
    const { data, error } = await supabase.rpc('get_superior_history', { p_year: year });
    if (error) throw error;
    return data || [];
  }
  async getPlusOneHistory(year: number): Promise<HistoryRow[]> {
    const { data, error } = await supabase.rpc('get_plusone_history', { p_year: year });
    if (error) throw error;
    return data || [];
  }
  async getDeptHeadArchive(year: number): Promise<HistoryRow[]> {
    const { data, error } = await supabase.rpc('get_depthead_archive', { p_year: year });
    if (error) throw error;
    return data || [];
  }
  async getHierarchicalArchive(year: number): Promise<HistoryRow[]> {
    const { data, error } = await supabase.rpc('get_hierarchical_archive', { p_year: year });
    if (error) throw error;
    return data || [];
  }

  /* =========================== HIERARCHY REVIEW =========================== */
  async getDeptHeadPending(stage: string): Promise<HistoryRow[]> {
    const { data, error } = await supabase.rpc('get_depthead_pending_reviews', { p_stage_code: stage });
    if (error) throw error;
    return data || [];
  }
  async getGroupHeadPending(stage: string): Promise<HistoryRow[]> {
    const { data, error } = await supabase.rpc('get_grouphead_pending_reviews', { p_stage_code: stage });
    if (error) throw error;
    return data || [];
  }
  async getFinalReviewPending(stage: string): Promise<HistoryRow[]> {
    const { data, error } = await supabase.rpc('get_final_pending_reviews', { p_stage_code: stage });
    if (error) throw error;
    return data || [];
  }
  async hierarchyListAllPending(): Promise<PendingPlusOneRow[]> {
    const { data, error } = await supabase.rpc('hierarchy_list_all_pending_rr', {});
    if (error) throw error;
    return (data ?? []) as PendingPlusOneRow[];
  }

  async updateCalibration(appraisalId: number, score: number | null, note: string | null) {
  const { error } = await supabase.rpc('admin_update_calibration', {
    p_appraisal_id: appraisalId,
    p_score: score,
    p_note: note
  });
  if (error) throw error;
}

  /* =========================== UTIL =========================== */
  async myEmployeeId(): Promise<number> {
    const { data: { session } } = await supabase.auth.getSession();
    if (!session?.user?.id) throw new Error('Not authenticated');
    const { data, error } = await supabase
      .from('User')
      .select('employee_id')
      .eq('auth_user_id', session.user.id)
      .single();
    if (error) throw error;
    if (!data?.employee_id) throw new Error('Employee not found for current user');
    return Number(data.employee_id);
  }
  async ensureAppraisalForPeriod(period_id: string): Promise<number> {
    const { data, error } = await supabase.rpc('ensure_appraisal_for_period_rr', { p_period_id: period_id });
    if (error) throw error;
    return Number(data);
  }
  async getEditableFlags(year: number): Promise<{ staff: boolean; nonstaff: boolean }> {
    const meta = await this.getYearTemplates(year);
    let staff = false;
    let nonstaff = false;
    if (meta.staff_template_id) {
      const q = await supabase
        .from('templateaspect')
        .select('editable_staff')
        .eq('template_id', meta.staff_template_id);
      if (q.error) throw q.error;
      staff = (q.data ?? []).some((a: any) => !!a.editable_staff);
    }
    if (meta.nonstaff_template_id) {
      const q2 = await supabase
        .from('templateaspect')
        .select('editable_nonstaff')
        .eq('template_id', meta.nonstaff_template_id);
      if (q2.error) throw q2.error;
      nonstaff = (q2.data ?? []).some((a: any) => !!a.editable_nonstaff);
    }
    return { staff, nonstaff };
  }

  /* ========================= DASHBOARD ========================= */
  async getDashboardData(): Promise<AdminDashboardData> {
    let pSel: any = await supabase
      .from('appraisalperiod')
      .select('year, name, is_active')
      .eq('is_active', true)
      .maybeSingle();
    if (pSel.error && isNoColumnErr(pSel.error)) {
      pSel = await supabase
        .from('appraisalperiod')
        .select('year, period_name, is_active')
        .eq('is_active', true)
        .maybeSingle();
    }
    if (pSel.error) throw pSel.error;
    const rolesRes: any = await supabase.from('roleassignment').select('employee_id, role');
    if (rolesRes.error) throw rolesRes.error;
    const byRole = new Map<RoleName, Set<number>>();
    (rolesRes.data ?? []).forEach((r: any) => {
      const set = byRole.get(r.role as RoleName) ?? new Set<number>();
      set.add(r.employee_id as number);
      byRole.set(r.role as RoleName, set);
    });
    const usersByRole = ([
      'admin','staff','nonstaff','direct_superior','superior_plus_one','visitor'
    ] as RoleName[]).map(role => ({ role, count: byRole.get(role)?.size ?? 0 }));
    let progRows: any[] = [];
    try {
      const progRes: any = await supabase.from('v_appraisal_progress').select('*');
      if (progRes.error) throw progRes.error;
      progRows = progRes.data ?? [];
    } catch { progRows = []; }
    const totals = progRows.reduce((acc: any, row: any) => {
      acc.total_appraisals   += row.total_appraisals ?? row.total ?? 0;
      acc.draft              += row.draft_count ?? row.draft ?? 0;
      acc.in_review          += row.in_review_count ?? row.in_review ?? 0;
      acc.submitted          += row.submitted_count ?? row.submitted ?? 0;
      acc.finalized          += row.finalized_count ?? row.finalized ?? 0;
      acc.self_submitted     += row.self_submitted ?? 0;
      acc.superior_submitted += row.superior_submitted ?? 0;
      acc.plusone_submitted  += row.plusone_submitted ?? 0;
      return acc;
    }, {
      total_appraisals: 0, draft: 0, in_review: 0, submitted: 0, finalized: 0,
      self_submitted: 0, superior_submitted: 0, plusone_submitted: 0
    });
    const activePeriod = pSel.data
      ? { year: pSel.data.year, name: (pSel.data.name ?? pSel.data.period_name ?? ''), period: (pSel.data.name ?? pSel.data.period_name ?? ''), is_active: true }
      : null;
    return { period: activePeriod, usersByRole, totals };
  }

  /* ====================== USERS & ROLES ======================= */
  async getUsersWithRoles(
    q: string | null = null,
    dept: string | null = null,
    role: string | null = null
  ): Promise<AdminUserRow[]> {
    const { data, error } = await supabase
      .rpc('admin_list_users_rr', { p_q: q, p_dept: dept, p_role: role });
    if (error) throw error;
    return data ?? [];
  }

  // FUNGSI LAMA DIHAPUS
  // listUsers, getRoles, addRole, removeRole, saveRoleDiff, setRoles, setExactRoles

  /* =================== YEARS / META TEMPLATES =================== */
  async listYears(): Promise<number[]> {
    const [ap, yt]: any = await Promise.all([
     supabase.from('appraisalperiod').select('year'),
     supabase.from('year_template').select('year'),
    ]);
    const set = new Set<number>();
    if (!ap.error) (ap.data ?? []).forEach((x: any) => set.add(x.year));
    if (!yt.error) (yt.data ?? []).forEach((x: any) => set.add(x.year));
    const currentYear = new Date().getFullYear();
    set.add(currentYear);
    set.add(currentYear + 1);
    const list = Array.from(set.values()).sort((a, b) => b - a);
    return list;
  }
  async getYearTemplates(year: number): Promise<{
    staff_template_id: string | null;
    nonstaff_template_id: string | null;
    staff_template_name: string | null;
    nonstaff_template_name: string | null;
    any_editable_staff?: boolean;
    any_editable_nonstaff?: boolean;
  }> {
    let yt: any = await supabase
      .from('year_template')
      .select('year, staff_template_id, nonstaff_template_id')
      .eq('year', year);
    if (yt.error && yt.error.code !== 'PGRST116') throw yt.error;
    const row: { year: number; staff_template_id?: string | null; nonstaff_template_id?: string | null } =
      (Array.isArray(yt.data) && yt.data[0]) ? yt.data[0] : { year, staff_template_id: null, nonstaff_template_id: null };
    const ids = [row.staff_template_id, row.nonstaff_template_id].filter(Boolean) as string[];
    let names = new Map<string, string>();
    if (ids.length) {
      const t: any = await supabase
        .from('appraisaltemplate')
        .select('template_id,name')
        .in('template_id', ids);
      if (!t.error && Array.isArray(t.data)) names = new Map(t.data.map((x: any) => [x.template_id, x.name]));
    }
    const [staffEditable, nonEditable] = await Promise.all([
      row.staff_template_id ? this.hasEditableAspects(row.staff_template_id, 'staff') : Promise.resolve(false),
      row.nonstaff_template_id ? this.hasEditableAspects(row.nonstaff_template_id, 'nonstaff') : Promise.resolve(false),
    ]);
    return {
      staff_template_id: row.staff_template_id ?? null,
      nonstaff_template_id: row.nonstaff_template_id ?? null,
      staff_template_name: row.staff_template_id ? (names.get(row.staff_template_id) ?? null) : null,
      nonstaff_template_name: row.nonstaff_template_id ? (names.get(row.nonstaff_template_id) ?? null) : null,
      any_editable_staff: staffEditable,
      any_editable_nonstaff: nonEditable,
    };
  }
  async assignYearTemplates(row: { year: number; staff_template_id: string | null; nonstaff_template_id: string | null; }) {
    const r: any = await supabase
      .from('year_template')
      .upsert([{ year: row.year, staff_template_id: row.staff_template_id, nonstaff_template_id: row.nonstaff_template_id }], { onConflict: 'year' });
    if (r.error && r.error.code !== 'PGRST116') throw r.error;
  }
  async hasEditableAspects(template_id: string, audience: Audience): Promise<boolean> {
    const q: any = await supabase
      .from('templateaspect')
      .select('editable_staff, editable_nonstaff')
      .eq('template_id', template_id)
      .order('order_index', { ascending: true });
    if (q.error) throw q.error;
    const rows = (q.data ?? []) as any[];
    return rows.some(a => audience === 'staff' ? !!a.editable_staff : !!a.editable_nonstaff);
  }

  /* ======================== PERIODS ======================== */
  async listPeriods(year?: number): Promise<PeriodRow[]> {
    let sel: any = supabase
      .from('appraisalperiod')
      .select('period_id, year, name, period, is_active, is_open, start_at, end_at, plan_edit')
      .order('year', { ascending: false })
      .order('name', { ascending: true });
    if (year != null) sel = sel.eq('year', year);
    let q: any = await sel;
    if (q.error && isNoColumnErr(q.error)) {
      let sel2: any = supabase
        .from('appraisalperiod')
        .select('period_id, year, period_name, is_active, is_open, start_at, end_at')
        .order('year', { ascending: false })
        .order('period_name', { ascending: true });
      if (year != null) sel2 = sel2.eq('year', year);
      q = await sel2;
    }
    if (q.error) throw q.error;
    const rows = (q.data ?? []) as any[];
    const meta = await this.getYearTemplates(year ?? (rows[0]?.year ?? new Date().getFullYear()));
    const showStaff = !!meta.any_editable_staff;
    const showNon  = !!meta.any_editable_nonstaff;
    return rows.map(r => ({
      period_id: r.period_id,
      year: r.year,
      name: (r.name ?? r.period_name ?? ''),
      period: (r.period ?? r.name ?? r.period_name ?? ''),
      is_active: !!r.is_active,
      is_open: !!r.is_open,
      start_at: r.start_at ?? null,
      end_at: r.end_at ?? null,
      plan_edit: r.plan_edit ?? false,
      staff_template_id: meta.staff_template_id,
      staff_template_name: meta.staff_template_name,
      nonstaff_template_id: meta.nonstaff_template_id,
      nonstaff_template_name: meta.nonstaff_template_name,
      show_for_staff_plan: showStaff,
      show_for_nonstaff_plan: showNon,
    }));
  }
  async upsertPeriod(row: { year: number; name: PeriodName; start_at?: string | null; end_at?: string | null; }) {
    const payload: any = {
      year: row.year,
      name: row.name,
      start_at: row.start_at ?? null,
      end_at: row.end_at ?? null,
      period: row.name,
    };
    let r: any = await supabase
      .from('appraisalperiod')
      .insert(payload)
      .select('period_id')
      .single();
    if (r.error && isNoColumnErr(r.error)) {
      const minimal = { year: row.year, name: row.name, start_at: row.start_at ?? null, end_at: row.end_at ?? null };
      r = await supabase
        .from('appraisalperiod')
        .upsert(minimal, { onConflict: 'year,name' })
        .select('period_id')
        .single();
    }
    if (r.error && isUniqueViolation(r.error)) {
      r = await supabase
        .from('appraisalperiod')
        .upsert(payload, { onConflict: 'year,name' })
        .select('period_id')
        .single();
      if (r.error && isNoColumnErr(r.error)) {
        const minimal = { year: row.year, name: row.name, start_at: row.start_at ?? null, end_at: row.end_at ?? null };
        r = await supabase
          .from('appraisalperiod')
          .upsert(minimal, { onConflict: 'year,name' })
          .select('period_id')
          .single();
      }
    }
    if (r.error) throw r.error;
  }
  async setPlanEdit(period_id: string, enable: boolean): Promise<void> {
    const rpc = await supabase.rpc('admin_set_plan_edit', { p_period_id: period_id, p_enable: enable });
    if (!rpc.error) return;
    const get = await supabase.from('appraisalperiod').select('year,start_at').eq('period_id', period_id).single();
    if (get.error) throw get.error;
    const year = get.data.year as number;
    if (enable) {
      const off = await supabase.from('appraisalperiod').update({ plan_edit: false as any }).eq('year', year);
      if (off.error && !isNoColumnErr(off.error)) throw off.error;
    }
    const on = await supabase.from('appraisalperiod').update({ plan_edit: enable as any }).eq('period_id', period_id);
    if (on.error && !isNoColumnErr(on.error)) throw on.error;
  }
  async setPeriodOpen(period_id: string, open: boolean) {
    const rpc: any = await supabase.rpc('admin_toggle_period', { p_period_id: period_id, p_open: open });
    if (!rpc.error) return;
    const { error }: any = await supabase.from('appraisalperiod').update({ is_open: open } as any).eq('period_id', period_id);
    if (error) throw error;
  }
  async setActivePeriod(period_id: string, active: boolean) {
    const { error }: any = await supabase.from('appraisalperiod').update({ is_active: active } as any).eq('period_id', period_id);
    if (error) throw error;
  }
  async setPeriodDates(period_id: string, start_at: string | null, end_at: string | null) {
    const r1: any = await supabase.rpc('admin_set_period_dates', { p_period_id: period_id, p_start_at: start_at, p_end_at: end_at });
    if (!r1.error) return;
    const { error }: any = await supabase.from('appraisalperiod').update({ start_at, end_at } as any).eq('period_id', period_id);
    if (error && !isNoColumnErr(error)) throw error;
  }
  async deletePeriod(period_id: string) {
    const rpc = await supabase.rpc('admin_delete_period', { p_period_id: period_id });
    if (!rpc.error) return;
    const { error }: any = await supabase.from('appraisalperiod').delete().eq('period_id', period_id);
    if (error) throw error;
  }

  /* =========================== Templates =========================== */
  async listTemplates(params?: { audience?: Audience }): Promise<TemplateRow[]> {
    const q: any = await supabase
      .from('appraisaltemplate')
      .select(`
        template_id, name, audience, is_active, created_at, edited_at,
        created_by, edited_by,
        created_by_user:User!appraisaltemplate_created_by_fkey(name),
        edited_by_user:User!appraisaltemplate_edited_by_fkey(name)
      `)
      .order('created_at', { ascending: false });

    if (q.error) throw q.error;

    let rows: TemplateRow[] = (q.data ?? []).map((it: any) => ({
      template_id: it.template_id,
      name: it.name,
      audience: toAudienceText(it.audience),
      is_active: it.is_active ?? true,
      created_at: it.created_at ?? null,
      created_by: it.created_by ?? null,
      created_by_name: it.created_by_user?.name ?? '—',
      edited_by_name: it.edited_by_user?.name ?? '—',
    }));

    if (params?.audience) rows = rows.filter(r => r.audience === params.audience);
    return rows;
  }

  async createTemplate(name: string, audience: Audience, created_by?: number | null) {
    const payload: any = { name, audience };
    if (created_by != null) payload.created_by = created_by;
    const ins: any = await supabase.from('appraisaltemplate').insert(payload).select('template_id').single();
    if (ins.error) throw ins.error;
    return ins.data;
  }
  async renameTemplate(templateId: string, newName: string) {
    const { error }: any = await supabase.from('appraisaltemplate').update({ name: newName }).eq('template_id', templateId);
    if (error) throw error;
  }
  async duplicateTemplate(templateId: string) {
    const rpc: any = await supabase.rpc('admin_duplicate_template', { p_template_id: templateId });
    if (!rpc.error) return;
    const meta: any = await supabase
      .from('appraisaltemplate')
      .select('template_id, name, audience')
      .eq('template_id', templateId)
      .single();
    if (meta.error) throw meta.error;
    const copyName = `${meta.data.name} (Copy)`;
    const ins: any = await supabase
      .from('appraisaltemplate')
      .insert({ name: copyName, audience: toAudienceText(meta.data.audience) } as any)
      .select('template_id')
      .single();
    if (ins.error) throw ins.error;
    const newTplId = ins.data.template_id as string;
    const aspects: any = await supabase
      .from('templateaspect')
      .select('aspect_id, name, weight, order_index, editable_staff, editable_nonstaff')
      .eq('template_id', templateId)
      .order('order_index', { ascending: true });
    if (aspects.error) throw aspects.error;
    for (const a of (aspects.data ?? [])) {
      const insA: any = await supabase
        .from('templateaspect')
        .insert({
          template_id: newTplId,
          name: a.name,
          weight: a.weight,
          order_index: a.order_index,
          editable_staff: a.editable_staff ?? null,
          editable_nonstaff: a.editable_nonstaff ?? null,
        })
        .select('aspect_id')
        .single();
      if (insA.error) throw insA.error;
      const subs: any = await supabase
        .from('templatesubaspect')
        .select('name, weight, order_index')
        .eq('aspect_id', a.aspect_id)
        .order('order_index', { ascending: true });
      if (subs.error) throw subs.error;
      if (subs.data?.length) {
        const rows = subs.data.map((s: any) => ({
          aspect_id: insA.data!.aspect_id, name: s.name, weight: s.weight, order_index: s.order_index
        }));
        const insS: any = await supabase.from('templatesubaspect').insert(rows as any);
        if (insS.error) throw insS.error;
      }
    }
  }
  async deleteTemplate(templateId: string) {
    const aspects: any = await supabase.from('templateaspect').select('aspect_id').eq('template_id', templateId);
    if (!aspects.error && Array.isArray(aspects.data) && aspects.data.length) {
      const aspectIds = aspects.data.map((a: any) => a.aspect_id);
      await supabase.from('templatesubaspect').delete().in('aspect_id', aspectIds);
      await supabase.from('templateaspect').delete().in('aspect_id', aspectIds);
    }
    const { error }: any = await supabase.from('appraisaltemplate').delete().eq('template_id', templateId);
    if (error) throw error;
  }
  async setTemplateActive(templateId: string, active: boolean) {
    const { error }: any = await supabase.from('appraisaltemplate').update({ is_active: active } as any).eq('template_id', templateId);
    if (error && !isNoColumnErr(error)) throw error;
  }

  /* ======================== Template Builder (tetap) ======================== */
  async getTemplateCapacity(template_id: string): Promise<{
    totalAspectWeight: number;
    aspects: Array<{ aspect_id: string; name: string; weight: number; editable_staff: boolean; editable_nonstaff: boolean; totalSubWeight: number; }>;
    canAddAspect: boolean;
  }> {
    let q: any = await supabase
      .from('templateaspect')
      .select('aspect_id, name, weight, editable_staff, editable_nonstaff')
      .eq('template_id', template_id)
      .order('order_index', { ascending: true });
    if (q.error) throw q.error;
    const aspects = q.data ?? [];
    let totalAspectWeight = 0;
    const enriched: any[] = [];
    for (const a of aspects) {
      totalAspectWeight += Number(a.weight ?? 0);
      const subs = await supabase
        .from('templatesubaspect')
        .select('weight')
        .eq('aspect_id', a.aspect_id);
      const subTotal = (subs.data ?? []).reduce((acc: number, s: any) => acc + Number(s.weight ?? 0), 0);
      enriched.push({
        aspect_id: a.aspect_id,
        name: a.name,
        weight: Number(a.weight ?? 0),
        editable_staff: !!a.editable_staff,
        editable_nonstaff: !!a.editable_nonstaff,
        totalSubWeight: subTotal,
      });
    }
    return {
      totalAspectWeight,
      aspects: enriched,
      canAddAspect: totalAspectWeight < 100,
    };
  }
  async upsertTemplateAspect(row: AspectUpsert) {
    const caps = await this.getTemplateCapacity(row.template_id);
    const existing = caps.aspects.find(a => a.aspect_id === row.aspect_id);
    const currentTotal = caps.totalAspectWeight - (existing?.weight ?? 0);
    if (currentTotal + Number(row.weight ?? 0) > 100) {
      throw new Error('Total aspect weight cannot exceed 100%');
    }
    let q: any = await supabase.from('templateaspect').upsert(row).select().single();
    if (q.error && isNoColumnErr(q.error)) {
      const fallback = { ...row };
      delete (fallback as any).editable_staff;
      delete (fallback as any).editable_nonstaff;
      q = await supabase.from('templateaspect').upsert(fallback).select().single();
    }
    if (q.error) throw q.error;
    const a = q.data;
    return {
      ...a,
      editable_staff: a.editable_staff ??  false,
      editable_nonstaff: a.editable_nonstaff ?? false,
    };
  }
  async upsertTemplateSubAspect(row: SubAspectUpsert) {
    const parent: any = await supabase
      .from('templateaspect')
      .select('weight, editable_staff, editable_nonstaff')
      .eq('aspect_id', row.aspect_id)
      .single();
    if (parent.error) throw parent.error;
    if (!parent.data) throw new Error('Parent aspect not found.');
    const isEditable = !!(parent.data.editable_staff || parent.data.editable_nonstaff);
    if (isEditable) {
      throw new Error('Cannot add fixed sub-aspects to an editable aspect.');
    }
    const aspectWeightCap = Number(parent.data.weight);
    const subs = await supabase
      .from('templatesubaspect')
      .select('subaspect_id, weight')
      .eq('aspect_id', row.aspect_id);
    if (subs.error) throw subs.error;
    const list = (subs.data ?? []) as any[];
    const currentTotal = list.reduce((acc, s) => acc + Number(s.weight ?? 0), 0);
    const previousWeight = row.subaspect_id
      ? Number(list.find(s => s.subaspect_id === row.subaspect_id)?.weight ?? 0)
      : 0;
    const newTotal = currentTotal - previousWeight + Number(row.weight ?? 0);
    if (newTotal > aspectWeightCap) {
      throw new Error(`Total sub-aspect weight (${newTotal}%) cannot exceed the aspect's weight (${aspectWeightCap}%)`);
    }
    const { data, error } = await supabase
      .from('templatesubaspect')
      .upsert(row)
      .select()
      .single();
    if (error) throw error;
    return data;
  }
  async deleteTemplateAspect(aspect_id: string) {
    await supabase.from('templatesubaspect').delete().eq('aspect_id', aspect_id);
    const { error }: any = await supabase.from('templateaspect').delete().eq('aspect_id', aspect_id);
    if (error) throw error;
  }
  async listTemplateAspects(template_id: string) {
    let q: any = await supabase
      .from('templateaspect')
      .select('aspect_id, template_id, name, weight, order_index, editable_staff, editable_nonstaff')
      .eq('template_id', template_id)
      .order('order_index', { ascending: true });
    if (q.error && isNoColumnErr(q.error)) {
      q = await supabase
        .from('templateaspect')
        .select('aspect_id, template_id, name, weight, order_index')
        .eq('template_id', template_id)
        .order('order_index', { ascending: true });
    }
    if (q.error) throw q.error;
    return (q.data || []).map((a: any) => ({
      ...a,
      editable_staff: a.editable_staff ?? false,
      editable_nonstaff: a.editable_nonstaff ?? false,
    }));
  }
  async listTemplateSubAspects(aspect_id: string) {
    const { data, error }: any = await supabase
      .from('templatesubaspect')
      .select('subaspect_id, aspect_id, name, weight, order_index')
      .eq('aspect_id', aspect_id)
      .order('order_index', { ascending: true });
    if (error) throw error;
    return data || [];
  }
  async deleteTemplateSubAspect(subaspect_id: string) {
    const { error }: any = await supabase.from('templatesubaspect').delete().eq('subaspect_id', subaspect_id);
    if (error) throw error;
  }
  async getTemplateMeta(template_id: string) {
    const { data, error }: any = await supabase
      .from('appraisaltemplate')
      .select('template_id,name,audience')
      .eq('template_id', template_id)
      .maybeSingle();
    if (error) throw error;
    return data;
  }
  async getTemplateStructure(template_id: string): Promise<{
    meta: { template_id: string; name: string } | null;
    aspects: Array<{
      aspect_id: string;
      template_id: string;
      name: string;
      weight: number;
      order_index: number;
      editable_staff: boolean;
      editable_nonstaff: boolean;
      subs: Array<{ subaspect_id: string; aspect_id: string; name: string; weight: number; order_index: number }>;
    }>;
  }> {
    const meta: any = await supabase.from('appraisaltemplate').select('template_id, name').eq('template_id', template_id).single();
    if (meta.error) throw meta.error;
    let aspects: any = await supabase
      .from('templateaspect')
      .select('aspect_id, template_id, name, weight, order_index, editable_staff, editable_nonstaff')
      .eq('template_id', template_id)
      .order('order_index', { ascending: true });
    if (aspects.error && isNoColumnErr(aspects.error)) {
      aspects = await supabase
        .from('templateaspect')
        .select('aspect_id, template_id, name, weight, order_index')
        .eq('template_id', template_id)
        .order('order_index', { ascending: true });
    }
    if (aspects.error) throw aspects.error;
    const out: any[] = [];
    for (const a of (aspects.data ?? [])) {
      const subs: any = await supabase
        .from('templatesubaspect')
        .select('subaspect_id, aspect_id, name, weight, order_index')
        .eq('aspect_id', a.aspect_id)
        .order('order_index', { ascending: true });
      if (subs.error) throw subs.error;
      out.push({
        aspect_id: a.aspect_id,
        template_id: a.template_id,
        name: a.name,
        weight: a.weight,
        order_index: a.order_index,
        editable_staff: a.editable_staff ?? false,
        editable_nonstaff: a.editable_nonstaff ?? false,
        subs: subs.data ?? [],
      });
    }
    return { meta: meta.data, aspects: out };
  }
  async reorderTemplateAspects(_template_id: string, orderedAspectIds: string[]) {
    const updates = orderedAspectIds.map((id, idx) =>
      supabase.from('templateaspect').update({ order_index: idx + 1 }).eq('aspect_id', id)
    );
    const res: any[] = await Promise.all(updates as any);
    const err = (res as any[]).find((r: any) => r?.error)?.error;
    if (err) throw err;
  }
  async reorderTemplateSubAspects(_aspect_id: string, orderedSubIds: string[]) {
    const updates = orderedSubIds.map((id, idx) =>
      supabase.from('templatesubaspect').update({ order_index: idx + 1 }).eq('subaspect_id', id)
    );
    const res: any[] = await Promise.all(updates as any);
    const err = (res as any[]).find((r: any) => r?.error)?.error;
    if (err) throw err;
  }

  /* =========================== PROGRESS  =========================== */
  async listProgress() {
    const { data, error }: any = await supabase.from('v_appraisal_progress').select('*').order('year', { ascending: false });
    if (error) throw error;
    return data || [];
  }

  /* =========================== NON-STAFF =========================== */
  async listNonStaff(): Promise<DisciplinaryReportRow[]> {
    // Panggil RPC backend yang aman
    const { data, error } = await supabase.rpc('admin_get_disciplinary_report');

    if (error) throw error;

    // Mapping hasil RPC ke struktur interface DisciplinaryReportRow
    // Pastikan nama properti dari RPC (snake_case) dipetakan ke object yang benar
    return (data ?? []).map((r: any) => ({
      record_id: r.record_id,
      employee_id: r.employee_id,
      appraisal_id: r.appraisal_id,
      absence_days: r.absence_days,
      sick_days: r.sick_days,
      warning_1: r.warning_1,
      warning_2: r.warning_2,
      warning_3: r.warning_3,
      blockade: r.blockade,
      created_at: r.created_at,
      // Mapping User Object
      User: {
        employee_id: r.employee_id,
        name: r.employee_name,
        email: r.employee_email,
        company: r.company,
        position: r.employee_position,
        department: r.department_name
      },
      // Mapping Appraisal Object
      appraisal: {
        period_id: '', //  tidak dipakai di tabel view
        appraisalperiod: {
          name: r.period_name
        }
      }
    })) as DisciplinaryReportRow[];
  }

  async upsertNonStaff(row: {
    record_id?: string;
    employee_id: number;
    appraisal_id: number;
    absence_days: number;
    sick_days: number;
    warning_1: boolean;
    warning_2: boolean;
    warning_3: boolean;
    blockade: boolean;
  }) {
    const { error } = await supabase.rpc('admin_upsert_nonstaff_record', {
      // Jika string kosong, kirim null. Jika ada isi, kirim string UUID.
      p_record_id: row.record_id ? row.record_id : null,
      p_employee_id: row.employee_id,
      p_appraisal_id: row.appraisal_id,
      p_absence_days: row.absence_days,
      p_sick_days: row.sick_days,
      p_warning_1: row.warning_1,
      p_warning_2: row.warning_2,
      p_warning_3: row.warning_3,
      p_blockade: row.blockade
    });

    if (error) throw error;
  }

   async deleteNonStaff(recordId: string): Promise<void> {
    const { error } = await supabase
      .from('nonstaffrecord')
      .delete()
      .eq('record_id', recordId);

    if (error) throw error;
  }

  async importDisciplinaryRecords(data: any[]): Promise<any> {
    const { data: res, error } = await supabase.rpc('admin_import_disciplinary', {
      p_data: data
    });
    if (error) throw error;
    return res;
  }

  /* =========================== SUPERVISORS =========================== */
  async listUsersWithSuperiors() {
    const { data, error } = await supabase
      .from('v_users_with_superiors_rr')
      .select('*')
      .order('full_name', { ascending: true });
    if (error) throw error;
    return data;
  }

  //  (listSupervisorCandidates)

  async deleteUser(employee_id: number): Promise<void> {
    const { error } = await supabase.rpc('admin_delete_user', { p_employee_id: employee_id });
    if (error) throw error;
  }

  // (saveUserSupervisors )

  /* ================= EARLY PLAN  ================= */
  async getEarlyPlan(appraisal_id: number): Promise<EarlyPlanData> {
    const ap: any = await supabase
      .from('appraisal')
      .select('template_id, plan_status, plan_review_note')
      .eq('appraisal_id', appraisal_id)
      .single();
    if (ap.error) throw ap.error;
    const tplId = ap.data?.template_id as string | undefined;
    if (!tplId) {
      return { plan_status: ap.data.plan_status, plan_review_note: ap.data.plan_review_note, aspects: [] };
    }
    const aspectsQ: any = await supabase
      .from('templateaspect')
      .select('aspect_id,name,order_index,weight,custom_item_weight,custom_max_items,editable_staff,editable_nonstaff')
      .eq('template_id', tplId)
      .order('order_index', { ascending: true });
    if (aspectsQ.error) throw aspectsQ.error;
    const asRows = (aspectsQ.data ?? []).filter(
      (a: any) => !!(a.editable_staff || a.editable_nonstaff)
    );
    const items: any = await supabase
      .from('staffcustomsubaspect')
      .select('dynamic_id,appraisal_id,aspect_id,name,description,weight,created_at')
      .eq('appraisal_id', appraisal_id)
      .order('created_at', { ascending: true });
    if (items.error) throw items.error;
    const mapByAspect = new Map<string, EarlyPlanItem[]>();
    (items.data ?? []).forEach((r: EarlyPlanItem) => {
      const arr = mapByAspect.get(r.aspect_id) ?? [];
      arr.push(r);
      mapByAspect.set(r.aspect_id, arr);
    });
    const aspects = asRows.map((a: any) => ({
      aspect_id: a.aspect_id,
      name: a.name,
      order_index: a.order_index,
      aspect_weight: Number(a.weight ?? 0),
      custom_item_weight: a.custom_item_weight ?? null,
      custom_max_items: a.custom_max_items ?? null,
      items: mapByAspect.get(a.aspect_id) ?? [],
    })) as EarlyPlanAspect[];
    return {
      plan_status: ap.data.plan_status,
      plan_review_note: ap.data.plan_review_note,
      aspects: aspects,
    };
  }
  async validateCustomWeights(appraisal_id: number): Promise<{ ok: boolean; issues: any[] }> {
    const { data, error } = await supabase.rpc('rpc_validate_custom_weights', { p_appraisal_id: appraisal_id });
    if (error) throw error;
    return data ?? { ok: false, issues: [] };
  }

  // (submitEarlyPlan dihapus)

  async addStaffCustom(appraisal_id: number, aspect_id: string, name: string, description: string | null, weight: number | null) {
    const { data, error } = await supabase.rpc('rpc_add_staff_custom', {
      p_appraisal_id: appraisal_id, p_aspect_id: aspect_id, p_name: name,
      p_description: description ?? null, p_weight: weight,
    });
    if (error) throw error;
    return data;
  }
  async updateStaffCustom(appraisal_id: number, aspect_id: string, currentName: string, nextName: string, description: string | null, weight: number | null) {
    if (currentName !== nextName) {
      const del = await supabase.rpc('rpc_delete_staff_custom', { p_appraisal_id: appraisal_id, p_aspect_id: aspect_id, p_name: currentName });
      if (del.error) throw del.error;
      const ins = await supabase.rpc('rpc_add_staff_custom', {
        p_appraisal_id: appraisal_id, p_aspect_id: aspect_id, p_name: nextName,
        p_description: description ?? null, p_weight: weight,
      });
      if (ins.error) throw ins.error;
      return ins.data;
    }
    const { data, error } = await supabase.rpc('rpc_upsert_staff_custom', {
      p_appraisal_id: appraisal_id, p_aspect_id: aspect_id, p_name: currentName,
      p_weight: weight ?? 0, p_description: description ?? null,
    });
    if (error) throw error;
    return data;
  }
  async verifyEarlyPlanWeights(appraisalId: number) {
    const { data, error } = await supabase.rpc('rpc_verify_early_plan', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data;
  }
  async lockEarlyPlan(appraisalId: number) {
    const { data, error } = await supabase.rpc('rpc_lock_early_plan', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data;
  }
  async unlockEarlyPlan(appraisalId: number) {
    const { data, error } = await supabase.rpc('rpc_unlock_early_plan', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data;
  }
  async deleteStaffCustom(appraisal_id: number, aspect_id: string, name: string) {
    const { error } = await supabase.rpc('rpc_delete_staff_custom', {
      p_appraisal_id: appraisal_id,
      p_aspect_id: aspect_id,
      p_name: name,
    });
    if (error) throw error;
  }
  async directGetPlan(appraisalId: number): Promise<ReviewPlan> {
    const { data, error } = await supabase.rpc('direct_get_plan_rr', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data as ReviewPlan;
  }
  async hierarchyGetPlan(appraisalId: number): Promise<ReviewPlan> {
    const { data, error } = await supabase.rpc('hierarchy_get_plan_rr', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data as ReviewPlan;
  }
  async plusOneGetPlan(appraisalId: number): Promise<ReviewPlan> {
    const { data, error } = await supabase.rpc('plusone_get_plan_rr', { p_appraisal_id: appraisalId });
    if (error) throw error;
    if (data && data.employee && data.period && data.aspects) {
      return data as ReviewPlan;
    }
    return mapAnyToReviewPlan(data);
  }

  //  (approveEarlyPlan, returnEarlyPlan, plusOneDecide)

  /* ===========================  Scoring Periods =========================== */
  async getScoringForm(appraisalId: number): Promise<{
    appraisal_id: number; period: string;
    aspects: Array<{
      aspect_id: string; name: string;
      aspect_weight: number;
      items: Array<{
        source: 'fixed' | 'custom'; subaspect_id?: string; dynamic_id?: string;
        name: string; description?: string | null; weight: number;
        score_self?: number | null; comment_self?: string | null;
      }>;
    }>;
  }> {
    const { data, error } = await supabase.rpc('scoring_get_form_rr', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data;
  }

  async saveSelfFixed(appraisalId: number, subaspectId: string, score: number|null, comment: string|null, description?: string|null) {
    const { error } = await supabase.rpc('rpc_set_self_response', {
      p_appraisal_id: appraisalId, p_subaspect_id: subaspectId, p_score: score,
      p_comment: comment ?? null, p_description: description ?? null,
    });
    if (error) throw error;
  }
  async saveSelfCustom(appraisalId: number, aspectId: string, name: string, score: number|null, comment: string|null, description?: string|null) {
    const { error } = await supabase.rpc('rpc_set_self_custom', {
      p_appraisal_id: appraisalId, p_aspect_id: aspectId, p_name: name,
      p_score: score, p_comment: comment ?? null, p_description: description ?? null,
    });
    if (error) throw error;
  }
  async saveSelfOverallComment(appraisalId: number, comment: string | null) {
    const { error } = await supabase
      .from('appraisal')
      .update({ self_overall_comment: comment ?? null, updated_at: new Date().toISOString() })
      .eq('appraisal_id', appraisalId);
    if (error) throw error;
  }

  //  (submitSelfScoring dihapus)

  async getSuperiorScoring(appraisalId: number): Promise<SuperiorScoringPlan> {
    const { data, error } = await supabase.rpc('superior_get_scoring_rr', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data as SuperiorScoringPlan;
  }
  async setSuperiorResponse(appraisalId: number, item: {source:'fixed'|'custom', id:string}, score: number, comment: string) {
    const { error } = await supabase.rpc('superior_set_response_rr', {
      p_appraisal_id: appraisalId,
      p_item_id: item.id,
      p_is_custom: item.source === 'custom',
      p_score: score,
      p_comment: comment ?? ''
    });
    if (error) throw error;
  }
  async saveSuperiorOverallComment(appraisalId: number, comment: string | null) {
    const { error } = await supabase
      .from('appraisal')
      .update({ superior_overall_comment: comment ?? null, updated_at: new Date().toISOString() })
      .eq('appraisal_id', appraisalId);
    if (error) throw error;
  }

  async savePlusOneOverallComment(appraisalId: number, comment: string | null) {
    const { error } = await supabase
      .from('appraisal')
      .update({
        plusone_note: comment ?? null,
        updated_at: new Date().toISOString()
      })
      .eq('appraisal_id', appraisalId);
    if (error) throw error;
  }

  //  (submitSuperiorScoring )

  async superiorListAllPending(): Promise<PendingPlusOneRow[]> {
    const { data, error } = await supabase.rpc('superior_list_all_pending_rr');
    if (error) throw error;
    return (data ?? []) as PendingPlusOneRow[];
  }
  async superiorGetScoring(appraisalId: number) {
    const { data, error } = await supabase.rpc('superior_get_scoring_rr', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data as {
      appraisal_id: number;
      period: string;
      aspects: Array<{
        aspect_id: string;
        name: string;
        aspect_weight: number;
        items: Array<{
          source: 'fixed' | 'custom';
          subaspect_id?: string | null;
          dynamic_id?: string | null;
          name: string;
          description: string | null;
          weight: number;
          score_self: number | null;
          comment_self: string | null;
          score_superior: number | null;
          comment_superior: string | null;
        }>
      }>;
    };
  }
  async plusOneGetScoring(appraisalId: number) {
    const { data, error } = await supabase.rpc('plusone_get_scoring_rr', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data;
  }

  async plusOneListAllPending(): Promise<PendingPlusOneRow[]> {
    const { data, error } = await supabase.rpc('plusone_list_all_pending_rr');
    if (error) throw error;
    return (data ?? []) as PendingPlusOneRow[];
  }
  async scoringItems(appraisalId: number) {
    const { data, error } = await supabase.rpc('scoring_items_rr', { p_appraisal_id: appraisalId });
    if (error) throw error;
    return data as Array<{
      appraisal_id: number;
      aspect_id: string;
      aspect_name: string;
      aspect_weight: number;
      aspect_order: number;
      source: 'fixed' | 'custom';
      subaspect_id: string | null;
      dynamic_id: string | null;
      item_name: string;
      description_self: string | null;
      item_weight: number;
      score_self: number | null;
      comment_self: string | null;
      score_superior: number | null;
      comment_superior: string | null;
    }>;
  }

 async setPlusOneResponse(
    appraisalId: number,
    target: { source: 'fixed' | 'custom'; id: string | null },
    score: number | null,
    comment: string | null
  ): Promise<void> {

    const safeComment = comment || '';
    const safeId = target.id ?? null;

    if (target.source === 'fixed') {
      const { error } = await supabase.rpc('rpc_set_plusone_response', {
        p_appraisal_id: appraisalId,
        p_subaspect_id: safeId,
        p_score: score,
        p_comment: safeComment
      });
      if (error) throw error;
    } else {
      const { error } = await supabase.rpc('rpc_set_plusone_custom', {
        p_appraisal_id: appraisalId,
        p_dynamic_id: safeId,
        p_score: score,
        p_comment: safeComment
      });
      if (error) throw error;
    }
  }

  async listUserOptions(): Promise<Array<{ employee_id: number; name: string | null; email: string }>> {
    const roles = await this.rolesService.myRoles();

    if (roles.includes('admin')) {
      // Admin melihat SEMUA user
      const { data, error } = await supabase.rpc('admin_user_options_rr');
      if (error) throw error;
      return data ?? [];
    }
    else if (roles.includes('admin_dept')) {
      // Admin Dept melihat user di UNITNYA saja
      const { data, error } = await supabase.rpc('admin_user_options_for_disciplinary_rr');
      if (error) throw error;
      return data ?? [];
    }

    return []; // Role lain tidak dapat data
  }

  async listScoringAppraisalOptions(): Promise<Array<{ appraisal_id: number; employee_name: string; period_label: string }>> {
    const { data, error } = await supabase.rpc('admin_scoring_appraisal_options_rr');
    if (error) throw error;
    return data ?? [];
  }

  /**
   * Mengambil atasan saat ini
   */
  async getCurrentSupervisors(employeeId: number): Promise<{ direct_superior_id: number | null; superior_plus1_id: number | null } | null> {
    const { data, error } = await supabase.rpc('reportrel_get_current_rr', { p_employee_id: employeeId });
    if (error) throw error;
    return (data?.[0] as any) ?? null;
  }

  /**
   * Update profil user
   */
  async updateUserProfile(employeeId: number, unitId: number | null) {
    const { error } = await supabase.rpc('admin_update_user_profile_rr', {
      p_employee_id: employeeId,
      p_unit_id: unitId
    });
    if (error) throw error;
  }

  async setSupervisors(employeeId: number, directId: number | null, plusOneId: number | null) {
    const { error } = await supabase.rpc('reportrel_set_supervisors_rr', {
      p_employee_id: employeeId, p_direct_id: directId, p_plusone_id: plusOneId
    });
    if (error) throw error;
  }

}
