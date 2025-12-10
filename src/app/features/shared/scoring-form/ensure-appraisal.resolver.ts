// src/app/features/shared/scoring-form/ensure-appraisal.resolver.ts
import { ResolveFn, ActivatedRouteSnapshot, Router } from '@angular/router';
import { inject } from '@angular/core';
import { supabase } from '../../../core/supabase.client';

export const ensureAppraisalResolver: ResolveFn<number> = async (route: ActivatedRouteSnapshot) => {
  const router = inject(Router);
  const periodId = route.paramMap.get('periodId')!;
  try {
    const { data, error } = await supabase.rpc('ensure_appraisal_for_period_rr', { p_period_id: periodId });
    if (error) throw error;
    return Number(data);
  } catch {
    router.navigate(['/my-appraisal'], { replaceUrl: true });
    return NaN as unknown as number;
  }
};
