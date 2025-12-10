import { Injectable, inject } from '@angular/core';
import { AdminService, Audience, PeriodRow } from '../../admin/admin.service';
import { supabase } from '../../../core/supabase.client';

export interface MyAppraisalView {
  early: PeriodRow | null;
  scoring: PeriodRow[];
  periodsForTimeline: PeriodRow[];
}

export interface MyPeriodRow extends PeriodRow {
  appraisal_id: number | null;
  dyn_stage_label: string | null;
}

@Injectable({ providedIn: 'root' })
export class MyAppraisalService {
  private admin = inject(AdminService);
  private supa = supabase;

  async getView(audience: Audience, year?: number, employeeId?: number): Promise<MyAppraisalView> { // <-- Tambahkan employeeId
    const y = year ?? new Date().getFullYear();

    //  Ambil data master
    const meta = await this.admin.getYearTemplates(y);
    const staffTplId    = meta.staff_template_id ?? null;
    const nonstaffTplId = meta.nonstaff_template_id ?? null;
    const periods = await this.admin.listPeriods(y); // Ini adalah daftar periode generik
    const hasEditableStaff    = await this.hasEditableFlag(staffTplId, 'staff');
    const hasEditableNonstaff = await this.hasEditableFlag(nonstaffTplId, 'nonstaff');

    // AMBIL DATA APPRAISAL PRIBADI
    const myEmployeeId = employeeId ?? await this.admin.myEmployeeId();
    const { data: appraisalData, error: appraisalError } = await this.supa
      .from('appraisal')
      .select(`
        appraisal_id,
        period_id,
        dyn_workflow_stage ( label )
      `)
      .eq('employee_id', myEmployeeId);

    if (appraisalError) throw appraisalError;

    // Buat Peta (Map) untuk menggabungkan data
    const statusMap = new Map<string, { id: number; label: string | null }>();
    for (const ap of appraisalData) {
      statusMap.set(ap.period_id, {
        id: ap.appraisal_id,
        label: (ap.dyn_workflow_stage as any)?.label || 'Unknown Stage'
      });
    }

    // Gabungkan data master periode dengan data appraisal pribadi
    const myPeriods: MyPeriodRow[] = periods.map(p => {
      const status = statusMap.get(p.period_id);
      return {
        ...p,
        appraisal_id: status?.id || null, // ID appraisal, null jika belum dibuat
        dyn_stage_label: status?.label || 'Not Started' // Nama stage
      };
    });

    //  Gunakan data 'myPeriods' yang sudah digabung
    const early = myPeriods.find(p => !!p.plan_edit) ?? null;
    const allowEarly =
      (audience === 'staff'    && hasEditableStaff) ||
      (audience === 'nonstaff' && hasEditableNonstaff);

    const earlyForAudience = allowEarly ? early : null;

    const scoring = myPeriods
      .filter(p => !p.plan_edit)
      .slice()
      .sort((a, b) => (a.start_at ?? '').localeCompare(b.start_at ?? ''));

    const periodsForTimeline = periods
      .slice()
      .sort((a, b) => (a.start_at ?? '').localeCompare(b.start_at ?? ''));

    return {
      early: earlyForAudience,
      scoring,
      periodsForTimeline,
    };
  }
  private async hasEditableFlag(templateId: string | null, audience: Audience): Promise<boolean> {
    if (!templateId) return false;
    try {
      const aspects = await this.admin.listTemplateAspects(templateId);
      if (!Array.isArray(aspects)) return false;

      if (audience === 'staff') {
        return aspects.some((a: any) => !!a.editable_staff );
      } else {
        return aspects.some((a: any) => !!a.editable_nonstaff);
      }
    } catch {
      return false;
    }
  }
}
