import { Injectable, inject } from '@angular/core';
import { supabase } from './supabase.client';

export type StageAccess = {
  can_view: boolean;
  can_edit: boolean;
  can_submit: boolean;
  can_calibrate?: boolean;
};

type NextResult =
  | string
  | null
  | {
      from_stage?: string | null;
      to_stage?: string | null;
      note?: string | null;
      reason?: string | null;
    };

@Injectable({ providedIn: 'root' })
export class StageTesterService {

  private normalizeAccess(data: any): StageAccess {
    if (Array.isArray(data)) {
      const [v, e, s] = data;
      return { can_view: !!v, can_edit: !!e, can_submit: !!s };
    }
    return {
      can_view: !!data?.can_view,
      can_edit: !!data?.can_edit,
      can_submit: !!data?.can_submit,
      can_calibrate: !!data?.can_calibrate,
    };
  }

  private async getCurrentOrFirstStage(appraisalId: number): Promise<string | null> {
    const { data, error } = await supabase
      .from('appraisal')
      .select('dyn_stage, period_id')
      .eq('appraisal_id', appraisalId)
      .maybeSingle();
    if (error) throw error;

    let stage = data?.dyn_stage ?? null;
    if (!stage && data?.period_id) {
      const { data: binding, error: bErr } = await supabase
        .from('dyn_workflow_binding')
        .select('first_stage')
        .eq('period_id', data.period_id)
        .maybeSingle();
      if (bErr) throw bErr;
      stage = binding?.first_stage ?? null;
    }
    return stage;
  }

  private async ensureCurrentStage(appraisalId: number): Promise<string> {
    const { data, error } = await supabase.rpc('dyn_ensure_current_stage', {
      p_appraisal_id: appraisalId,
    });
    if (error) throw error;
    return String(data ?? '');
  }

  async stageAccess(appraisalId: number, stageCode?: string): Promise<StageAccess> {
    if (!appraisalId) throw new Error('stageAccess: invalid appraisalId');

    const stageToCheck =
      (stageCode ?? '').trim() || (await this.getCurrentOrFirstStage(appraisalId));
    if (!stageToCheck) throw new Error('Could not determine stage to check');

    const { data, error } = await supabase.rpc('dyn_stage_access', {
      p_appraisal_id: appraisalId,
      p_stage: stageToCheck,
    });
    if (error) throw error;
    return this.normalizeAccess(data);
  }

  async previewNextStage(appraisalId: number, extra?: Record<string, any>): Promise<string | null> {
    if (!appraisalId) throw new Error('previewNextStage: invalid appraisalId');

    // pastikan current terisi (auto-init dari binding jika null)
    await this.ensureCurrentStage(appraisalId);
    const currentStage = await this.getCurrentOrFirstStage(appraisalId);
    if (!currentStage) throw new Error('Appraisal has no current stage.');

    const { data, error } = await supabase.rpc('dyn_next_stage', {
      p_appraisal_id: appraisalId,
      p_current: currentStage,
      p_extra: extra ?? {}, // KIRIM {} agar evaluator yang baca extra tidak crash
    });
    if (error) throw error;

    return (data ?? null) as string | null;
  }

  async advance(appraisalId: number, note?: string, extra?: Record<string, any>): Promise<NextResult> {
    if (!appraisalId) throw new Error('advance: invalid appraisalId');

    // Pastikan current diinisialisasi
    await this.ensureCurrentStage(appraisalId);

    const { data, error } = await supabase.rpc('dyn_advance_workflow', {
      p_appraisal_id: appraisalId,
      p_note: note ?? null,
      p_extra: extra ?? {}, // jangan null
    });
    if (error) throw error;
    return (data ?? null) as NextResult;
  }

  // helper untuk console debug
  async next(appraisalId: number, note?: string, extra?: Record<string, any>): Promise<NextResult> {
    /* eslint-disable no-console */
    console.time('[StageTester] next');
    const result = await this.advance(appraisalId, note, extra);
    console.timeEnd('[StageTester] next');
    console.log('[StageTester] nextStage result:', result);
    /* eslint-enable no-console */
    return result;
  }
}
