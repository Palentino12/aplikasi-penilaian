import { Injectable, inject } from '@angular/core';
import { SupabaseClient } from '@supabase/supabase-js';

// Tipe data lengkap untuk tampilan read-only
export interface DisciplinaryRecord {
  absence_days: number;
  sick_days: number;
  warning_1: boolean;
  warning_2: boolean;
  warning_3: boolean;
  blockade: boolean;
}

export interface ReadOnlyItem {
  subaspect_id?: string | null;
  dynamic_id?: string | null;
  source: 'fixed' | 'custom';
  name: string;
  weight: number;
  description_self: string | null;
  score_self: number | null;
  comment_self: string | null;
  score_superior: number | null;
  comment_superior: string | null;
  score_superior_plus_1: number | null;
  comment_superior_plus_1: string | null;
  superior_editor_name: string | null;
  plusone_editor_name: string | null;
}
export interface ReadOnlyAspect {
  aspect_id: string;
  name: string;
  order_index: number;
  items: ReadOnlyItem[];
}
export interface ReadOnlyView {
  appraisal_id: number;
  dyn_stage: string;
  total_score: number | null;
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
  overall_comment_self: string | null;
  overall_comment_superior: string | null;
  overall_comment_plusone: string | null;
  disciplinary_record: DisciplinaryRecord | null;
  calibrated_score: number | null;
  calibrated_note: string | null;
  calibrated_by_name: string | null;
  aspects: ReadOnlyAspect[];
}

@Injectable({
  providedIn: 'root'
})
export class AppraisalViewService {
  private sb = inject(SupabaseClient);

  async getAppraisalView(appraisalId: number): Promise<ReadOnlyView> {
    const { data, error } = await this.sb.rpc('get_appraisal_readonly_view', {
      p_appraisal_id: appraisalId
    });
    if (error) throw error;
    return data as ReadOnlyView;
  }
}
