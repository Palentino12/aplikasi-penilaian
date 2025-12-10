import { Injectable } from '@angular/core';
import { supabase } from './supabase.client';

export type PeriodKind = 'early-year' | 'mid-year' | 'year-end';
export type AppStatus = 'draft' | 'in_review' | 'submitted' | 'finalized' | 'archived';

// Update Interface Permission
export interface StageAccess {
  can_view: boolean;
  can_edit: boolean;
  can_submit: boolean;
  can_calibrate: boolean;
}

export interface AppraisalRow {
  appraisal_id: number;
  employee_id: number;
  template_id: string;
  period_id: string;
  status: AppStatus;
  submitted_by_employee: boolean;
  submitted_by_superior: boolean;
  submitted_by_plus1: boolean;
  total_score: number | null;
}

export interface AspectBundle {
  aspect_id: string;
  name: string;
  weight: number;
  subs: {
    subaspect_id: string;
    name: string;
    weight: number;
    score_self: number | null;
    comment_self: string | null;
  }[];
}

export interface StaffCustomRow {
  dynamic_id?: string;
  appraisal_id: number;
  aspect_id: string;
  name: string;
  weight: number;
  description?: string | null;
  score_self?: number | null;
  comment_self?: string | null;
}

@Injectable({ providedIn: 'root' })
export class AppraisalService {
  private sb = supabase;

  async getActivePeriod(): Promise<{ period_id: string; year: number; period: PeriodKind } | null> {
    const { data, error } = await this.sb
      .from('appraisalperiod')
      .select('period_id, year, period')
      .eq('is_active', true)
      .maybeSingle();
    if (error) throw error;
    return data as any;
  }

  async getMyEmployeeId(): Promise<number> {
    const { data: { session } } = await this.sb.auth.getSession();
    const uid = session?.user?.id;
    if (!uid) throw new Error('No session found.');

    const { data, error } = await this.sb
      .from('User')
      .select('employee_id')
      .eq('auth_user_id', uid)
      .single();
    if (error) throw error;
    if (!data?.employee_id) throw new Error('Employee profile not found for the current user.');
    return data.employee_id;
  }

  private async getActiveTemplate(period_id: string): Promise<{ template_id: string }> {
    const { data, error } = await this.sb
      .from('appraisaltemplate')
      .select('template_id')
      .eq('period_id', period_id)
      .eq('is_active', true)
      .limit(1)
      .single();
    if (error || !data) throw error || new Error('Active template not found for the period.');
    return data;
  }

  async ensureMyAppraisal(period_id?: string, template_id?: string): Promise<AppraisalRow> {
    const employee_id = await this.getMyEmployeeId();
    const p = period_id ? { period_id } : (await this.getActivePeriod());
    if (!p?.period_id) throw new Error('Active period not found.');

    const t_id = template_id ?? (await this.getActiveTemplate(p.period_id)).template_id;
    if (!t_id) throw new Error('Could not determine a template for the appraisal.');

    const { data: existing, error: existingError } = await this.sb
      .from('appraisal')
      .select('*')
      .eq('employee_id', employee_id)
      .eq('period_id', p.period_id)
      .maybeSingle();
    if (existingError) throw existingError;
    if (existing) return existing as AppraisalRow;

    const { data: newData, error: newError } = await this.sb
      .from('appraisal')
      .insert({ employee_id, period_id: p.period_id, template_id: t_id, status: 'draft' as AppStatus })
      .select('*')
      .single();
    if (newError) throw newError;
    return newData as AppraisalRow;
  }

  async getTemplateTree(template_id: string) {
    const { data, error } = await supabase
      .from('templateaspect')
      .select(`
        aspect_id, name, weight, order_index, is_editable,
        templatesubaspect(subaspect_id, name, weight, order_index)
      `)
      .eq('template_id', template_id)
      .order('order_index', { ascending: true });
    if (error) throw error;
    return data ?? [];
  }

  async getAspectBundle(template_id: string, appraisal_id: number): Promise<AspectBundle[]> {
    const { data: aspects, error: aErr } = await this.sb
      .from('templateaspect')
      .select('aspect_id, name, weight')
      .eq('template_id', template_id)
      .order('order_index', { ascending: true });
    if (aErr) throw aErr;

    const aspectIds = (aspects || []).map(a => a.aspect_id);
    if (!aspectIds.length) return [];

    const { data: subs, error: sErr } = await this.sb
      .from('templatesubaspect')
      .select('subaspect_id, aspect_id, name, weight')
      .in('aspect_id', aspectIds)
      .order('order_index', { ascending: true });
    if (sErr) throw sErr;

    const { data: resps, error: rErr } = await this.sb
      .from('appraisalresponse')
      .select('subaspect_id, score_self, comment_self')
      .eq('appraisal_id', appraisal_id);
    if (rErr) throw rErr;

    const respMap = new Map((resps || []).map(r => [r.subaspect_id, r]));

    const subsByAspect = new Map<string, AspectBundle['subs']>();
    (subs || []).forEach(s => {
      const parentList = subsByAspect.get(s.aspect_id) ?? [];
      const existingResponse = respMap.get(s.subaspect_id);
      parentList.push({
        ...s,
        score_self: existingResponse?.score_self ?? null,
        comment_self: existingResponse?.comment_self ?? null,
      });
      subsByAspect.set(s.aspect_id, parentList);
    });

    return (aspects || []).map(a => ({
      ...a,
      subs: subsByAspect.get(a.aspect_id) ?? [],
    }));
  }

  async saveResponses(appraisal_id: number, scores: Map<string, number | null>, comments: Map<string, string>) {
    const subaspectIds = new Set([...scores.keys(), ...comments.keys()]);
    if (subaspectIds.size === 0) return;

    const payload = Array.from(subaspectIds).map(id => ({
      appraisal_id,
      subaspect_id: id,
      score_self: scores.get(id) ?? null,
      comment_self: comments.get(id) ?? null,
    }));

    const { error } = await this.sb
      .from('appraisalresponse')
      .upsert(payload, { onConflict: 'appraisal_id,subaspect_id' });
    if (error) throw error;
  }

  async upsertCustom(row: StaffCustomRow) {
    const payload = {
        appraisal_id: row.appraisal_id,
        aspect_id: row.aspect_id,
        name: row.name,
        weight: row.weight,
        description: row.description,
        score_self: row.score_self,
        comment_self: row.comment_self,
    };

    const { error } = await this.sb
        .from('staffcustomsubaspect')
        .upsert(payload, { onConflict: 'dynamic_id' });
    if (error) throw error;
  }

  async updateStatus(appraisal_id: number, status: AppStatus, submittedByEmployee = false) {
    const patchData: Partial<AppraisalRow> = { status };
    if (submittedByEmployee) {
      (patchData as any).submitted_by_employee = true;
    }
    const { error } = await this.sb.from('appraisal').update(patchData).eq('appraisal_id', appraisal_id);
    if (error) throw error;
  }

  async submitSelf(appraisal_id: number) { return this.updateStatus(appraisal_id, 'submitted', true); }
  async markInReview(appraisal_id: number) { return this.updateStatus(appraisal_id, 'in_review'); }
  async finalize(appraisal_id: number) { return this.updateStatus(appraisal_id, 'finalized'); }

  async getAppraisalSheet(appraisal_id: number) {
    const [appraisalRes, responsesRes, customsRes] = await Promise.all([
      this.sb.from('appraisal')
        .select('appraisal_id, employee_id, period_id, template_id, status, total_score, created_at')
        .eq('appraisal_id', appraisal_id)
        .single(),
      this.sb.from('appraisalresponse')
        .select('*')
        .eq('appraisal_id', appraisal_id),
      this.sb.from('staffcustomsubaspect')
        .select('*')
        .eq('appraisal_id', appraisal_id),
    ]);

    if (appraisalRes.error) throw appraisalRes.error;
    if (responsesRes.error) throw responsesRes.error;
    if (customsRes.error) throw customsRes.error;

    return {
      appraisal: appraisalRes.data,
      responses: responsesRes.data ?? [],
      customs: customsRes.data ?? [],
    };
  }

  async ensureCurrentStage(appraisalId: number): Promise<string> {
  const { data, error } = await this.sb.rpc('dyn_ensure_current_stage', { p_appraisal_id: appraisalId });
  if (error) throw error;
  return String(data ?? '');
}

  async getCurrentStage(appraisalId: number): Promise<string | null> {
    const { data, error } = await this.sb
      .from('appraisal')
      .select('dyn_stage')
      .eq('appraisal_id', appraisalId)
      .maybeSingle();
    if (error) throw error;
    return data?.dyn_stage ?? null;
  }

  private stageLabelCache: Map<string, string> | null = null;
  async getAllStageLabels(): Promise<Map<string, string>> {
    if (this.stageLabelCache) {
      return this.stageLabelCache;
    }
    const { data, error } = await this.sb
      .from('dyn_workflow_stage')
      .select('stage_code, label');
    if (error) {
      console.error('Failed to fetch stage labels', error);
      return new Map(); // Kembalikan map kosong jika gagal
    }
    const map = new Map<string, string>();
    if (data) {
      for (const row of data) {
        map.set(row.stage_code, row.label);
      }
    }
    this.stageLabelCache = map;
    return map;
  }


  async getStage(appraisalId: number) {
    const { data, error } = await this.sb.from('appraisal').select('dyn_stage').eq('appraisal_id', appraisalId).single();
    if (error) throw error;
    return data?.dyn_stage as string | null;
  }


  async currentOrFirstStage(appraisalId: number): Promise<string> {
    const cur = await this.getCurrentStage(appraisalId);
    if (cur) return cur;

    const ensured = await this.ensureCurrentStage(appraisalId);
    return ensured;
  }

  async getStageAccess(appraisalId: number, stageCode?: string): Promise<StageAccess> {
    const stageToCheck =
      (stageCode ?? '').trim() || (await this.currentOrFirstStage(appraisalId));
    if (!stageToCheck) throw new Error('Could not determine stage to check');

    const { data, error } = await this.sb.rpc('dyn_stage_access', {
      p_appraisal_id: appraisalId,
      p_stage: stageToCheck,
    });
    if (error) throw error;

    let accessData: any = data;

    //  Cek jika data adalah array
    if (Array.isArray(data) && data.length > 0) {
      // Ambil elemen PERTAMA dari array
      accessData = data[0];
    }

    return {
      can_view: !!accessData?.can_view,
      can_edit: !!accessData?.can_edit,
      can_submit: !!accessData?.can_submit,
      can_calibrate: !!accessData?.can_calibrate,
    };
  }

  async advanceWorkflow(appraisalId: number, note?: string, extra?: any) {
    const { error } = await this.sb.rpc('dyn_advance_workflow', {
      p_appraisal_id: appraisalId,
      p_note: note ?? null,
      p_extra: extra ?? null
    });
    if (error) throw error;
  }

}
