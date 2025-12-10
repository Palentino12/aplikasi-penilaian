// src/app/core/dyn-config.service.ts
import { Injectable, inject } from '@angular/core';
import { SupabaseClient } from '@supabase/supabase-js';
import { AccessService } from '../../../core/access.service';

export type EdgeRow  = { from_stage: string; to_stage: string; guard_code: string | null; priority: number };
export type ActorRow = { stage_code: string; role_code: string; can_view: boolean; can_edit: boolean; can_submit: boolean, can_calibrate: boolean };
export type BindingRow = { period_id: string; first_stage: string };

export interface GuardRow {
  guard_code: string;
  label: string;
  description?: string | null;
}

export interface StageRow {
  stage_code: string;
  label: string;
  is_terminal: boolean;
  sort?: number | null;
}

export interface AuditRow {
  audit_id: number;
  appraisal_id: number;
  from_stage: string | null;
  to_stage: string | null;
  note: string | null;
  acted_by: string | null;
  acted_at: string | null;
}

export interface NonStaffRecord {
  id?: number;
  employee_id: number;
  period_id: string;
  rec_type: 'warning' | 'absence' | 'blockade';
  title?: string | null;
  detail?: string | null;
  created_at?: string;
}

@Injectable({ providedIn: 'root' })
export class DynConfigService {
  public sb = inject(SupabaseClient);
  public access = inject(AccessService);

  // ===== GUARDS CATALOG =====
  async listGuards(): Promise<GuardRow[]> {
    const { data, error } = await this.sb
      .from('dyn_guard_catalog')
      .select('guard_code,label,description')
      .order('guard_code', { ascending: true });
    if (error) throw error;
    return data ?? [];
  }

  async upsertGuard(row: GuardRow): Promise<void> {
    const { error } = await this.sb.from('dyn_guard_catalog').upsert({
      guard_code: row.guard_code.trim().toUpperCase(),
      label: row.label?.trim(),
      description: row.description ?? null,
    }, { onConflict: 'guard_code' });
    if (error) throw error;
    // Tidak perlu cache invalidate di pages
  }

  async deleteGuard(code: string): Promise<void> {
    const { error } = await this.sb.from('dyn_guard_catalog')
      .delete().eq('guard_code', code);
    if (error) throw error;
  }

   // === stages ===
   async listStages(): Promise<StageRow[]> {
    const { data, error } = await this.sb.from('dyn_workflow_stage').select('*').order('stage_code');
    if (error) throw error; return data as StageRow[];
  }
  async upsertStage(row: StageRow) {
    const { error } = await this.sb.from('dyn_workflow_stage').upsert(row);
    if (error) throw error;
  }
  async delStage(stage_code: string) {
    const { error } = await this.sb.from('dyn_workflow_stage').delete().eq('stage_code', stage_code);
    if (error) throw error;
  }

  // === edges ===
  async listEdges(): Promise<EdgeRow[]> {
    const { data, error } = await this.sb.from('dyn_workflow_edge').select('*').order('from_stage').order('priority');
    if (error) throw error; return data as EdgeRow[];
  }
  async upsertEdge(row: EdgeRow) {
    const { error } = await this.sb.from('dyn_workflow_edge').upsert(row);
    if (error) throw error;
  }
  async delEdge(row: Pick<EdgeRow,'from_stage'|'to_stage'>) {
    const { error } = await this.sb.from('dyn_workflow_edge')
      .delete().eq('from_stage', row.from_stage).eq('to_stage', row.to_stage);
    if (error) throw error;
  }

  // === actors ===
  async listActors(): Promise<ActorRow[]> {
    const { data, error } = await this.sb.from('dyn_workflow_actor').select('*');
    if (error) throw error; return data as ActorRow[];
  }
  async toggleActor(a: ActorRow) {
    const { error } = await this.sb.from('dyn_workflow_actor').upsert(a);
    if (error) throw error;
  }

  // === binding ===
  async listBinding(): Promise<BindingRow[]> {
    const { data, error } = await this.sb.from('dyn_workflow_binding').select('*').order('period_id');
    if (error) throw error; return data as BindingRow[];
  }
  async upsertBinding(row: BindingRow) {
    const { error } = await this.sb.from('dyn_workflow_binding').upsert(row);
    if (error) throw error;
  }
  async delBinding(period_id: string) {
    const { error } = await this.sb.from('dyn_workflow_binding').delete().eq('period_id', period_id);
    if (error) throw error;
  }

   // ===== AUDIT LOG =====
  async listAudit(
    params: { from?: string; to?: string; appraisalId?: number | null } = {}
  ): Promise<AuditRow[]> {
    let q = this.sb.from('dyn_workflow_audit')
      .select('audit_id,appraisal_id,from_stage,to_stage,note,acted_by,acted_at')
      .order('audit_id', { ascending: false });
    if (params.appraisalId) q = q.eq('appraisal_id', params.appraisalId);
    if (params.from) q = q.gte('acted_at', params.from);
    if (params.to) q = q.lte('acted_at', params.to);

    const { data, error } = await q;
    if (error) throw error;
    return data ?? [];
  }

  // ===== NONSTAFF RECORDS =====
  async listRecords(periodId?: string | null, employeeId?: number | null): Promise<NonStaffRecord[]> {
    let q = this.sb.from('nonstaff_record')
      .select('id,employee_id,period_id,rec_type,title,detail,created_at')
      .order('created_at', { ascending: false })
      .limit(200);
    if (periodId) q = q.eq('period_id', periodId);
    if (employeeId) q = q.eq('employee_id', employeeId);
    const { data, error } = await q;
    if (error) throw error;
    return data ?? [];
  }

  async upsertRecord(row: NonStaffRecord): Promise<void> {
    const { error } = await this.sb.from('nonstaff_record').upsert(row, {
      onConflict: 'id'
    });
    if (error) throw error;
  }

  async deleteRecord(id: number): Promise<void> {
    const { error } = await this.sb.from('nonstaff_record').delete().eq('id', id);
    if (error) throw error;
  }

  // helpers dropdown
  async roleCodes(): Promise<string[]> {
    const { data, error } = await this.sb.from('dyn_role').select('role_code').order('role_code');
    if (error) throw error; return (data ?? []).map((r: any) => r.role_code as string);
  }
  async stageCodes(): Promise<string[]> {
    const { data, error } = await this.sb.from('dyn_workflow_stage').select('stage_code').order('stage_code');
    if (error) throw error; return (data ?? []).map((r: any) => r.stage_code as string);
  }
  guards(): string[] {
    return ['ALWAYS_TRUE', 'HAS_PLUSONE', 'NO_PLUSONE', 'IS_CLEVEL']; // tambahkan kalau kamu support lebih
  }




  async togglePeriodOpen(period_id:string, is_open:boolean){ const {error}=await this.sb.from('appraisalperiod').update({is_open}).eq('period_id',period_id); if(error) throw error; }
  async togglePeriodActive(period_id:string, is_active:boolean){ const {error}=await this.sb.from('appraisalperiod').update({is_active}).eq('period_id',period_id); if(error) throw error; }
  async togglePlanEdit(period_id:string, plan_edit:boolean){ const {error}=await this.sb.from('appraisalperiod').update({plan_edit}).eq('period_id',period_id); if(error) throw error; }
}
