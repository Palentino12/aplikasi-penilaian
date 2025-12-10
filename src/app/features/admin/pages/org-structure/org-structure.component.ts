import { ChangeDetectionStrategy, Component, computed, inject, signal, ViewChild, AfterViewInit, effect } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { CommonModule } from '@angular/common';
import { MatTabsModule } from '@angular/material/tabs';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatSelectModule } from '@angular/material/select';
import { MatInputModule } from '@angular/material/input';
import { MatIconModule } from '@angular/material/icon';
import { MatButtonModule } from '@angular/material/button';
import { MatTableDataSource, MatTableModule } from '@angular/material/table';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatDialog } from '@angular/material/dialog';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { MatSort, MatSortModule } from '@angular/material/sort';

import { ConfirmComponent } from '../../../../shared/dialogs/confirm/confirm.component';
import { OrgStructureService, OrgUnit, ManagerAssignmentRow } from './org-structure.service';
import { RbacAdminService, UserWithRoles } from '../../rbac/rbac-admin.service';
import { RoleName } from '../../../../core/roles.service';

@Component({
  selector: 'app-org-structure',
  standalone: true,
  imports: [
    CommonModule, FormsModule,
    MatTabsModule, MatCardModule, MatFormFieldModule, MatSelectModule, MatInputModule,
    MatIconModule, MatButtonModule, MatTableModule, MatProgressBarModule,
    MatPaginatorModule, MatSortModule
  ],
  templateUrl: './org-structure.component.html',
  styleUrls: ['./org-structure.component.scss'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class OrgStructureComponent implements AfterViewInit {
  private org = inject(OrgStructureService);
  private rbac = inject(RbacAdminService);
  private dialog = inject(MatDialog);

  loading = signal(false);

  // DATA SOURCES & PAGINATORS
  dataSourceUnits = new MatTableDataSource<OrgUnit>([]);
  dataSourceManagers = new MatTableDataSource<ManagerAssignmentRow>([]);

  @ViewChild('paginatorUnits') paginatorUnits!: MatPaginator;
  @ViewChild('sortUnits') sortUnits!: MatSort;

  @ViewChild('paginatorManagers') paginatorManagers!: MatPaginator;
  @ViewChild('sortManagers') sortManagers!: MatSort;

  // Manage Units State
  unitTypeFilter = signal<string>('');

  // Raw Data
  unitTypes = ['DIRECTORATE', 'GROUP', 'DEPARTMENT'] as const;
  units = signal<OrgUnit[]>([]);
  unitMap = computed(() => new Map(this.units().map(u => [u.unit_id, u.name])));
  unitCols = ['name', 'unit_type', 'parent', 'actions'];

  editUnit = signal<Partial<OrgUnit>>({ unit_id: undefined, name: '', unit_type: 'DEPARTMENT', parent_unit_id: null });

  // Assign Managers State
  managerAssignments = signal<ManagerAssignmentRow[]>([]);
  managerCols = ['unit_name', 'employee_name', 'management_role', 'actions'];
  filterUnitId = signal<number | null>(null);

  editManager = signal<{ unit_id: number | null; employee_id: number | null; management_role: string | null }>({
    unit_id: null, employee_id: null, management_role: null
  });

  managerSearch = signal<string>('');
  private allUsersWithRoles = signal<UserWithRoles[]>([]);

  // Filter Units
  filteredUnits = computed(() => {
    const filter = this.unitTypeFilter();
    if (!filter) return this.units();
    return this.units().filter(u => u.unit_type === filter);
  });

  // Helper Child Units
  private getChildUnitIds(unitId: number, allUnits: OrgUnit[]): Set<number> {
    const children = new Set<number>([unitId]);
    const queue = [unitId];
    while (queue.length > 0) {
      const currentId = queue.shift()!;
      allUnits.forEach(u => {
        if (u.parent_unit_id === currentId && !children.has(u.unit_id)) {
          children.add(u.unit_id);
          queue.push(u.unit_id);
        }
      });
    }
    return children;
  }

  // Filter Managers
  filteredManagerAssignments = computed(() => {
    const targetUnitId = this.filterUnitId();
    const all = this.managerAssignments();
    if (!targetUnitId) return all;
    const allowed = this.getChildUnitIds(targetUnitId, this.units());
    return all.filter(m => allowed.has(m.unit_id));
  });

  // Form Helpers
  selectedUnitType = computed(() => {
    const id = this.editManager().unit_id;
    const u = this.units().find(x => x.unit_id === id);
    return u?.unit_type ?? null;
  });

  managerCandidates = computed(() => {
    const unitType = this.selectedUnitType();
    const q = this.managerSearch().toLowerCase();
    let requiredRole: RoleName | string | null = null;

    if (unitType === 'DIRECTORATE') requiredRole = 'cLevel';
    else if (unitType === 'GROUP') requiredRole = 'groupHead';
    else if (unitType === 'DEPARTMENT') requiredRole = 'deptHead';
    else if (unitType === 'CLEVEL_OFFICE') requiredRole = 'admin';
    if (!requiredRole) return [];

    return this.allUsersWithRoles().filter(u => {
      const hasRole = u.roles.includes(requiredRole as RoleName);
      if (!hasRole) return false;
      return !q || (u.name || '').toLowerCase().includes(q) || (u.email || '').toLowerCase().includes(q);
    });
  });

  constructor() {
    // Sync Signals ke DataSource
    effect(() => {
      this.dataSourceUnits.data = this.filteredUnits();
      if (this.paginatorUnits) this.paginatorUnits.firstPage();
    });

    effect(() => {
      this.dataSourceManagers.data = this.filteredManagerAssignments();
      if (this.paginatorManagers) this.paginatorManagers.firstPage();
    });
  }

  async ngOnInit() {
    this.loading.set(true);
    try {
      const [units, managers, users] = await Promise.all([
        this.org.listUnits(),
        this.org.listManagers(),
        this.rbac.listUsersWithRoles()
      ]);
      this.units.set(units);
      this.managerAssignments.set(managers);
      this.allUsersWithRoles.set(users);
    } catch (e) {
      console.error("Error loading data:", e);
    } finally {
      this.loading.set(false);
    }
  }

  ngAfterViewInit() {
    // Unit Table
    this.dataSourceUnits.paginator = this.paginatorUnits;
    this.dataSourceUnits.sort = this.sortUnits;
    // Manager Table
    this.dataSourceManagers.paginator = this.paginatorManagers;
    this.dataSourceManagers.sort = this.sortManagers;
  }

  onPickAssignUnit(unitId: number | null) {
    this.editManager.update(m => ({ ...m, unit_id: unitId, employee_id: null }));
  }
  onPickManager(employeeId: number | null) {
    this.editManager.update(m => ({ ...m, employee_id: employeeId }));
  }
  onChangeMgmtRole(role: string | null) {
    this.editManager.update(m => ({ ...m, management_role: role ?? null }));
  }

  clearUnitForm(){ this.editUnit.set({ unit_id: undefined, name: '', unit_type: 'DEPARTMENT', parent_unit_id: null }); }

  editUnitForm(u: OrgUnit) {
    this.editUnit.set({
      unit_id: u.unit_id,
      name: u.name,
      unit_type: u.unit_type,
      parent_unit_id: u.parent_unit_id ?? null
    });
  }

  async saveUnit() {
    const u = this.editUnit(); if (!u.name || !u.unit_type) return;
    this.loading.set(true);
    try {
      await this.org.upsertUnit(u);
      this.clearUnitForm();
      this.units.set(await this.org.listUnits());
    } finally { this.loading.set(false); }
  }

  async deleteUnit(u: OrgUnit) {
    const confirmed = await this.confirm(`Delete unit "${u.name}"?`);
    if (!confirmed) return;
    this.loading.set(true);
    try {
      await this.org.deleteUnit(u.unit_id);
      this.units.set(await this.org.listUnits());
    } finally { this.loading.set(false); }
  }

  clearManagerForm(){
    this.editManager.set({ unit_id: null, employee_id: null, management_role: null });
    this.managerSearch.set('');
  }

  async saveManager() {
    const m = this.editManager();
    if (!m.unit_id || !m.employee_id) return;
    this.loading.set(true);
    try {
      await this.org.assignManager(m.unit_id, m.employee_id, m.management_role ?? null);
      this.clearManagerForm();
      this.managerAssignments.set(await this.org.listManagers());
    } finally { this.loading.set(false); }
  }

  async deleteManager(m: ManagerAssignmentRow) {
    const confirmed = await this.confirm(`Remove manager from "${m.unit_name}"?`);
    if (!confirmed) return;
    this.loading.set(true);
    try {
      await this.org.deleteManager(m.unit_id);
      this.managerAssignments.set(await this.org.listManagers());
    } finally { this.loading.set(false); }
  }

  private async confirm(message: string): Promise<boolean> {
    const ref = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: { title: 'Confirm Action', message, confirmText: 'Yes', color: 'warn' }
    });
    return await ref.afterClosed().toPromise();
  }
}
