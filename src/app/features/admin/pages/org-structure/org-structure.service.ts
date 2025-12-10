import { Injectable, inject} from '@angular/core';
import { SupabaseClient } from '@supabase/supabase-js';

export interface OrgUnit {
  unit_id: number; name: string; unit_type: string;
  parent_unit_id: number | null; parent_name?: string | null;
}
export interface ManagerAssignmentRow {
  unit_id: number; unit_name: string;
  employee_id: number; employee_name: string; management_role: string | null;
}

@Injectable({ providedIn: 'root' })
export class OrgStructureService {
  private supa = inject(SupabaseClient);

  async listUnits(): Promise<OrgUnit[]> {
    const { data, error } = await this.supa
      .from('org_units_v')
      .select('*');
    if (error) throw error;
    return data ?? [];
  }

  buildParentMap(rows: OrgUnit[]) {
    const m = new Map<number, string>();
    rows.forEach(r => { if (r.parent_unit_id) m.set(r.parent_unit_id, r.parent_name ?? ''); });
    return m;
  }

  async upsertUnit(u: Partial<OrgUnit>): Promise<void> {
  const { error } = await this.supa.rpc('org_unit_set_rr', {
    p_action: 'UPSERT',
    p_unit_id: u.unit_id ?? null,
    p_name: u.name,
    p_unit_type: u.unit_type,
    p_parent_unit_id: u.parent_unit_id ?? null
  });
  if (error) throw error;
}

  async deleteUnit(unitId: number): Promise<void> {
    const { error } = await this.supa.rpc('org_unit_set_rr', {
      p_action: 'DELETE',
      p_unit_id: unitId,
      p_name: null,
      p_unit_type: null,
      p_parent_unit_id: null
    });
    if (error) throw error;
  }

  // Assign Managers
  async listManagers(): Promise<ManagerAssignmentRow[]> {
  const { data, error } = await this.supa
    .from('unit_manager')
    .select(`
      unit_id,
      employee_id,
      management_role,
      organizational_unit:organizational_unit!unit_manager_unit_id_fkey(name),
      user:User!unit_manager_employee_id_fkey(name)
    `);
  if (error) throw error;
  return (data ?? []).map((r: any) => ({
    unit_id: r.unit_id,
    unit_name: r.organizational_unit?.name ?? '',
    employee_id: r.employee_id,
    employee_name: r.user?.name ?? '',
    management_role: r.management_role ?? null
  }));
}

  async assignManager(unitId: number, employeeId: number, role: string | null) {
    const { error } = await this.supa.rpc('org_manager_set_rr', {
      p_unit_id: unitId,
      p_employee_id: employeeId,
      p_management_role: role ?? null
    });
    if (error) throw error;
  }

  // delete: kirim p_employee_id = null (fungsi akan DELETE by unit)
  async deleteManager(unitId: number) {
    const { error } = await this.supa.rpc('org_manager_set_rr', {
      p_unit_id: unitId,
      p_employee_id: null,
      p_management_role: null
    });
    if (error) throw error;
  }

}
