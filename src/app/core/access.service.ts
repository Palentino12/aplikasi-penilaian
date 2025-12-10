// src/app/core/access.service.ts
import { Injectable, inject } from '@angular/core';
import { supabase } from './supabase.client';

@Injectable({ providedIn: 'root' })
export class AccessService {

  constructor() {
  }

  // ==== util workflow ====

  // Definisi StageAccess BISA dipindah ke sini jika hanya dipakai service ini
  async stageAccess(appraisalId: number, stage: string): Promise<{ can_view: boolean; can_edit: boolean; can_submit: boolean }> {
    // Pastikan p_stage dikirim, jangan null jika ingin cek stage spesifik
    const stageToCheck = stage || await this.getCurrentStage(appraisalId); // Ambil stage saat ini jika stage tidak diberikan
    if (!stageToCheck) {
      // Handle kasus di mana stage saat ini juga null (misalnya appraisal baru)
      // Mungkin return false semua atau logic default sesuai kebutuhan
      console.warn(`[AccessService] stageAccess called for appraisal ${appraisalId} but current stage is null and no specific stage provided.`);
      return { can_view: false, can_edit: false, can_submit: false }; // Contoh fallback aman
    }

    const { data, error } = await supabase.rpc('dyn_stage_access', {
      p_appraisal_id: appraisalId,
      p_stage: stageToCheck // Gunakan stage yang sudah divalidasi
    });
    if (error) throw error;

    // Normalisasi hasil RPC
    if (Array.isArray(data)) {
      const [can_view, can_edit, can_submit] = data as any[];
      return { can_view: !!can_view, can_edit: !!can_edit, can_submit: !!can_submit };
    }
    // Handle jika RPC mengembalikan object
    return {
      can_view: !!(data?.can_view),
      can_edit: !!(data?.can_edit),
      can_submit: !!(data?.can_submit),
    };
  }

  // Helper untuk mendapatkan stage saat ini (jika diperlukan oleh stageAccess)
  private async getCurrentStage(appraisalId: number): Promise<string | null> {
      const { data, error } = await supabase.from('appraisal')
          .select('dyn_stage')
          .eq('appraisal_id', appraisalId)
          .maybeSingle();
      if (error) {
          console.error(`[AccessService] Error fetching current stage for appraisal ${appraisalId}:`, error);
          return null;
      }
      return data?.dyn_stage || null;
  }


  async nextStage(appraisalId: number, note?: string, extra?: any): Promise<string> {
    const args: any = { p_appraisal_id: appraisalId, p_note: note ?? null };
    if (extra !== undefined) args.p_extra = extra;
    const { data, error } = await supabase.rpc('dyn_advance_workflow', args);
    if (error) throw error;
    // Handle jika hasil RPC adalah object, coba ambil 'to_stage' atau kembalikan string asli
    if (typeof data === 'object' && data !== null && 'to_stage' in data) {
        return String((data as any).to_stage ?? '');
    }
    return String(data ?? '');
  }
}
