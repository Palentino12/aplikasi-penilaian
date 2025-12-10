// src/app/features/admin/rbac/rbac-admin.service.ts
import { Injectable, inject } from '@angular/core';
import { AccessService } from '../../../core/access.service';
import { RoleName } from '../../../core/roles.service';
import { supabase } from '../../../core/supabase.client';
/** ===== Types ===== */
export interface DynRole {
  role_code: string;
  name?: string | null;
  description?: string | null;
}
export type RbacRole = { role_code: string; name: string; sort?: number | null };

export interface DynPerm {
  perm_code: string;
  name: string;
  description?: string | null;
}

export interface UserWithRoles {
  employee_id: number;
  name: string;
  email: string;
  roles: RoleName[];
}

/* ===== Service ===== */
@Injectable({ providedIn: 'root' })
export class RbacAdminService {
  async listRoles(): Promise<RbacRole[]> {
    const { data, error } = await supabase.rpc('rbac_list_roles');
    if (error) throw error;
    return (data ?? []) as RbacRole[];
  }

  /* Alias untuk kompatibilitas kode lama. */
  async ArrayRoles(): Promise<Array<{ role_code: string; name: string }>> {
    const roles = await this.listRoles();
    return roles.map(r => ({ role_code: r.role_code, name: r.name }));
  }

  async listRolesWithDetails(): Promise<DynRole[]> {
    const { data, error } = await supabase
      .from('dyn_role')
      .select('role_code, role_name, description')
      .order('role_code');

    if (error) throw error;

    // Map ke tipe DynRole
    return (data ?? []).map((r: any) => ({
      role_code: r.role_code,
      name: r.role_name ?? r.role_code,
      description: r.description ?? null,
      is_enabled: r.is_enabled ?? true, // Asumsi default
    }));
  }

  /*
    Ambil roles milik user berdasarkan employee_id (BIGINT) → STRING[]
    (via RPC)
   */
  async getUserRolesByEmployee(employee_id: number): Promise<string[]> {
    const { data, error } = await supabase.rpc('rbac_get_user_roles_by_employee', {
      p_employee_id: employee_id,
    });
    if (error) throw error;
    return (data ?? []) as string[];
  }

  /*
    Replace roles milik user berdasarkan employee_id (BIGINT) dengan daftar baru
    (via RPC)
   */
  async setUserRolesByEmployee(employee_id: number, roles: string[]): Promise<void> {
    const { error } = await supabase.rpc('rbac_set_user_roles_by_employee', {
      p_employee_id: employee_id,
      p_roles: roles ?? [],
    });
    if (error) throw error;
  }

  //  Method untuk membaca dari VIEW rbac_users_roles_v
  async listUsersWithRoles(): Promise<UserWithRoles[]> {
    const { data, error } = await supabase.from('rbac_users_roles_v').select('*');
    if (error) throw error;
    return (data as UserWithRoles[]) ?? [];
  }

  // Roles
  async upsertRole(r: DynRole): Promise<void> {
    const payload = {
      role_code: r.role_code,
      role_name: r.name ?? null,
      description: r.description ?? null,
    };
    const { error } = await supabase
      .from('dyn_role')
      .upsert(payload, { onConflict: 'role_code' });
    if (error) throw error;
  }

  async deleteRole(role_code: string): Promise<void> {
    const { error } = await supabase
      .from('dyn_role')
      .delete()
      .eq('role_code', role_code);
    if (error) throw error;
  }
}
