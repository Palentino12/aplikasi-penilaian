// src/app/features/admin/dialogs/edit-user/edit-user.component.ts
import { ChangeDetectionStrategy, Component, Inject, computed, inject, signal } from '@angular/core';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatDividerModule } from '@angular/material/divider';
import { MatProgressBarModule } from '@angular/material/progress-bar';

import { AdminService } from '../../admin.service';
import { OrgStructureService, OrgUnit } from '../../pages/org-structure/org-structure.service';
import { RbacAdminService, UserWithRoles } from '../../rbac/rbac-admin.service';
import { RoleName } from '../../../../core/roles.service';

export interface EditUserDialogData {
  employee_id: number;
  email: string;
  name?: string | null;
  unit_id?: number | null;
  position?: string | null;
  company?: string | null;
}

export interface EditUserResult {
  unit_id: number | null;
  direct_id: number | null;
  plusone_id: number | null;
  roles: Set<string>;
}

@Component({
  selector: 'app-edit-user',
  standalone: true,
  imports: [
    FormsModule,CommonModule, MatDialogModule,
    MatButtonModule, MatCheckboxModule, MatFormFieldModule, MatIconModule,
    MatInputModule, MatSelectModule, MatDividerModule, MatProgressBarModule
  ],
  templateUrl: './edit-user.component.html',
  styleUrls: ['./edit-user.component.scss'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class EditUserComponent {
  private dlg = inject<MatDialogRef<EditUserComponent, EditUserResult>>(MatDialogRef);
  private data = inject<EditUserDialogData>(MAT_DIALOG_DATA);
  private admin = inject(AdminService);
  private org = inject(OrgStructureService);
  private rbac = inject(RbacAdminService);

  loading = signal(true);
  user = signal({
    employee_id: this.data.employee_id, email: this.data.email, name: this.data.name ?? null
  });

  name = signal<string>(this.data.name ?? '');
  position = signal<string>(this.data.position ?? '');
  company = signal<string>(this.data.company ?? '');

  allUnits = signal<OrgUnit[]>([]);
  dirId   = signal<number | null>(null);
  groupId = signal<number | null>(null);
  deptId  = signal<number | null>(null);
  unitId  = signal<number | null>(this.data.unit_id ?? null);

  directorates = computed(() => this.allUnits().filter(u => u.unit_type?.toUpperCase() === 'DIRECTORATE'));
  allGroups = computed(() => this.allUnits().filter(u => u.unit_type?.toUpperCase() === 'GROUP'));
  allDepartments = computed(() => this.allUnits().filter(u => u.unit_type?.toUpperCase() === 'DEPARTMENT'));

  private allUsersWithRoles = signal<UserWithRoles[]>([]);
  directSearch = signal('');
  plusoneSearch = signal('');

  directId   = signal<number | null>(null);
  plusOneId  = signal<number | null>(null);

  directOpts = computed(() => {
    const q = this.directSearch().toLowerCase();
    const selfId = this.data.employee_id;
    return this.allUsersWithRoles()
      .filter(u => u.employee_id !== selfId && u.roles.includes('direct_superior'))
      .filter(u => !q || (u.name || '').toLowerCase().includes(q) || (u.email || '').toLowerCase().includes(q));
  });
  plusOpts = computed(() => {
    const q = this.plusoneSearch().toLowerCase();
    const selfId = this.data.employee_id;
    return this.allUsersWithRoles()
      .filter(u => u.employee_id !== selfId && u.roles.includes('superior_plus_one'))
      .filter(u => !q || (u.name || '').toLowerCase().includes(q) || (u.email || '').toLowerCase().includes(q));
  });

  allRoles = signal<Array<{ role_code: string; name: string }>>([]);
  chosenRoles = signal<Set<string>>(new Set());

  async ngOnInit() {
    try {
      this.loading.set(true);

      const [units, allRoles, currentRoles, userOpts, currentSup] = await Promise.all([
        this.org.listUnits(),
        this.rbac.listRoles(),
        this.rbac.getUserRolesByEmployee(this.data.employee_id),
        this.rbac.listUsersWithRoles(),
        this.admin.getCurrentSupervisors(this.data.employee_id)
      ]);

      // units
      this.allUnits.set(units);
      this.hydrateUnitPath(this.data.unit_id ?? null);
      // roles
      this.allRoles.set(allRoles);
      this.chosenRoles.set(new Set(currentRoles));
      // superiors
      this.allUsersWithRoles.set(userOpts);
      this.directId.set(currentSup?.direct_superior_id ?? null);
      this.plusOneId.set(currentSup?.superior_plus1_id ?? null);

    } finally {
      this.loading.set(false);
    }
  }

  private syncUnitSelection() {
    // Prioritas: Dept -> Group -> Directorate -> null
    const id = this.deptId() ?? this.groupId() ?? this.dirId();
    this.unitId.set(id ?? null);
  }

  onPickDirectorate() {
    // Jika user mengubah Dir, kita kosongkan bawahnya karena tidak match lagi
    const currentG = this.allGroups().find(g => g.unit_id === this.groupId());
    if (currentG && currentG.parent_unit_id !== this.dirId()) {
       this.groupId.set(null);
       this.deptId.set(null);
    }
    this.syncUnitSelection();
  }
 onPickGroup() {
    const gId = this.groupId();
    if (gId) {
      const group = this.allUnits().find(u => u.unit_id === gId);
      if (group && group.parent_unit_id) {
        this.dirId.set(group.parent_unit_id);
      }
    }
    // Cek apakah Dept saat ini masih valid di bawah group ini?
    const currentD = this.allDepartments().find(d => d.unit_id === this.deptId());
    if (currentD && currentD.parent_unit_id !== gId) {
      this.deptId.set(null);
    }
    this.syncUnitSelection();
  }

  onPickDepartment() {
    const dId = this.deptId();
    if (dId) {
      const dept = this.allUnits().find(u => u.unit_id === dId);
      if (dept && dept.parent_unit_id) {
        //  Set Group
        this.groupId.set(dept.parent_unit_id);
        //  Cari Group tersebut untuk dapatkan Directorate
        const group = this.allUnits().find(u => u.unit_id === dept.parent_unit_id);
        if (group && group.parent_unit_id) {
          this.dirId.set(group.parent_unit_id);
        }
      }
    }
    this.syncUnitSelection();
  }

  private hydrateUnitPath(currentUnitId: number | null) {
    if (!currentUnitId) { this.dirId.set(null); this.groupId.set(null); this.deptId.set(null); return; }
    const u = this.allUnits().find(x => x.unit_id === currentUnitId);
    if (!u) return;

    if (u.unit_type?.toUpperCase() === 'DEPARTMENT') {
      this.deptId.set(u.unit_id);
      const g = this.allUnits().find(x => x.unit_id === u.parent_unit_id);
      if (g) {
        this.groupId.set(g.unit_id);
        const d = this.allUnits().find(x => x.unit_id === g.parent_unit_id!);
        if (d) this.dirId.set(d.unit_id);
      }
    } else if (u.unit_type?.toUpperCase() === 'GROUP') {
      this.groupId.set(u.unit_id);
      const d = this.allUnits().find(x => x.unit_id === u.parent_unit_id!);
      if (d) this.dirId.set(d.unit_id);
    } else if (u.unit_type?.toUpperCase() === 'DIRECTORATE') {
      this.dirId.set(u.unit_id);
    }
    this.syncUnitSelection();
  }

  toggleRole(code: string, checked: boolean) {
    this.chosenRoles.update(set => {
      checked ? set.add(code) : set.delete(code);
      return new Set(set);
    });
  }

  cancel() { this.dlg.close(); }

  save(ev?: Event) {
    ev?.preventDefault();
    ev?.stopPropagation();

    if (this.directId() && this.directId() === this.plusOneId()) return;

    this.dlg.close({
      unit_id: this.unitId(),
      direct_id: this.directId(),
      plusone_id: this.plusOneId(),
      roles: this.chosenRoles()
    });
  }
}
