import { TestBed } from '@angular/core/testing';
import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { supabase, sessionSignal } from './supabase.client';

async function safeGetSession() {
  const cached = sessionSignal();
  if (cached) return cached;

  try {
    const { data } = await supabase.auth.getSession();
    return data.session;
  } catch (e: any) {
    const msg = (e?.name || e?.message || '').toString();
    if (msg.includes('NavigatorLock') || msg.includes('Navigator Lock')) {
      const { data } = await supabase.auth.getUser();
      return data.user ? ({ user: data.user } as any) : null;
    }
    throw e;
  }
}

export const authGuard: CanActivateFn = async () => {
  const router = inject(Router);
  const session = await safeGetSession();

  if (!session) {
    await router.navigate(['/auth/login']);
    return false;
  }
  return true;
};
