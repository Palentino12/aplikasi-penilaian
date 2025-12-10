import { Injectable, signal, inject } from '@angular/core';
import { supabase, sessionSignal } from './supabase.client';

export type RoleName =
  | 'visitor'
  | 'admin'
  | 'staff'
  | 'nonstaff'
  | 'direct_superior'
  | 'superior_plus_one'
  | 'deptHead'
  | 'groupHead'
  | 'cLevel'
  | 'admin_dept';

export const ALL_ROLES: readonly RoleName[] = [
  'visitor',
  'admin',
  'staff',
  'nonstaff',
  'direct_superior',
  'superior_plus_one',
  'deptHead',
  'groupHead',
  'cLevel',
  'admin_dept',
] as const;

/*  tentukan landing page berdasarkan role yang dimiliki. */
export function resolveLandingByRoles(roles: RoleName[]): string {
  const set = new Set(roles);
  if (set.has('admin')) return '/admin';
  if (set.has('deptHead') || set.has('groupHead')) return '/review/list';
  if (set.has('direct_superior')) return '/superior/review';
  if (set.has('superior_plus_one')) return '/plusone/reviews';
  if (set.has('staff') || set.has('nonstaff')) return '/my-appraisal';
  return '/dashboard';
}

@Injectable({ providedIn: 'root' })
export class RolesService {
  /* cache sederhana per user id */
  private cache: { uid: string; roles: RoleName[] } | null = null;

  constructor() {
    // Kosongkan cache ketika user berubah
    supabase.auth.onAuthStateChange((_evt, session) => {
      const uid = session?.user?.id;
      if (!uid || this.cache?.uid !== uid) this.cache = null;
    });
  }

  /* Ambil session yang aman, gunakan sessionSignal bila ada */
  private async safeGetSession() {
    const cached = sessionSignal();
    if (cached) return cached;

    const { data, error } = await supabase.auth.getSession();
    if (error) return null;
    return data.session;
  }

  /* Ambil role saya dari RPC my_roles */
  async myRoles(): Promise<RoleName[]> {
    const { data, error } = await supabase.rpc('dyn_my_roles');
    if (error) {
      console.error('[roles.service] dyn_my_roles error', error);
      return ['visitor']; // fallback aman
    }
    // normalisasi hasil (array of {role_code} -> string[])
    const arr = Array.isArray(data) ? data : [];
    const roleCodes = arr.map((r: any) => String(r.role_code ?? r.code ?? r)).filter(Boolean);
    return (roleCodes.length ? roleCodes : ['visitor']) as RoleName[];
  }

  clearCache() { this.cache = null; }

  async hasRole(...required: RoleName[]): Promise<boolean> {
    const mine = await this.myRoles();
    return required.every(r => mine.includes(r));
  }
  async hasAny(required: RoleName[] = []): Promise<boolean> {
    if (!required.length) return true;
    const mine = await this.myRoles();
    return required.some(r => mine.includes(r));
  }


  async isDirectSuperior(): Promise<boolean> {
    return this.hasRole('direct_superior');
  }

  async isSuperiorPlusOne(): Promise<boolean> {
    return this.hasRole('superior_plus_one');
  }

  async hasPermission(permCode: string): Promise<boolean> {
    const { data, error } = await supabase.rpc('dyn_has_permission', { p_perm_code: permCode });
    if (error) {
      console.error('[roles.service] dyn_has_permission error', error);
      return false;
    }
    // Supabase rpc boolean bisa balik sebagai boolean atau { dyn_has_permission: true }
    if (typeof data === 'boolean') return data;
    const v = (data && (data as any)[0]) ?? data;
    return !!(v?.dyn_has_permission ?? v?.has_permission ?? v);
  }

}
