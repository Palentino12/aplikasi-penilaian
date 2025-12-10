// src/app/core/auth.guard.ts
import { CanActivateFn, Router, UrlTree, ActivatedRouteSnapshot, RouterStateSnapshot } from '@angular/router';
import { inject } from '@angular/core';
import { supabase, sessionSignal } from './supabase.client';

export const authGuard: CanActivateFn = async (
  route?: ActivatedRouteSnapshot,
  state?: RouterStateSnapshot
): Promise<boolean | UrlTree> => {
  const router = inject(Router);

  // Kalau sudah ada session di memori, lolos
  if (sessionSignal()) return true;

  // Cek session ke Supabase
  const { data, error } = await supabase.auth.getSession();
  if (error || !data?.session) {
    // Kirim tujuan balik via query param
    const target = state?.url && state.url !== '/' ? state.url : '/';
    return router.parseUrl(`/auth/login?redirect=${encodeURIComponent(target)}`);
  }

  sessionSignal.set(data.session);
  return true;
};
