// src/app/features/admin/pages/admin-users.component.ts
import { Component, inject, signal, computed, ViewChild, AfterViewInit, effect, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatTableDataSource, MatTableModule } from '@angular/material/table';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatOptionModule } from '@angular/material/core';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { AdminService, AdminUserRow, RoleName } from '../admin.service';
import { EditUserComponent, EditUserResult } from '../dialogs/edit-user/edit-user.component';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';
import { RbacAdminService } from '../rbac/rbac-admin.service';

@Component({
  standalone: true,
  selector: 'app-admin-users',
  imports: [
    CommonModule, FormsModule,
    MatCardModule, MatTableModule, MatButtonModule, MatIconModule,
    MatFormFieldModule, MatInputModule, MatProgressBarModule, MatDialogModule,
    MatOptionModule, MatSelectModule,
    MatSnackBarModule, MatPaginatorModule
  ],
  templateUrl: './admin-users.component.html',
  styleUrls: ['./admin-users.component.scss'],
})
export class AdminUsersComponent {
  private admin = inject(AdminService);
  private rbac = inject(RbacAdminService);
  private dialog = inject(MatDialog);
  private snack = inject(MatSnackBar);

  loading = signal(true);
  error = signal('');
  q = signal('');

  dataSource = new MatTableDataSource<AdminUserRow>([]);
  @ViewChild(MatPaginator) paginator!: MatPaginator;

  users = signal<AdminUserRow[]>([]);
  deptFilter = signal<string>('');
  roleFilter = signal<RoleName | ''>('');

  depts = computed(() => [...new Set(this.users().map(u => u.department).filter(Boolean))].sort());
  roles = computed(() => [...new Set(this.users().flatMap(u => u.roles))].sort());

  filtered = computed(() => {
    const s = this.q().trim().toLowerCase();
    const dept = this.deptFilter();
    const role = this.roleFilter();
    return this.users().filter(u => {
      const matchesSearch = !s || [u.name, u.email, u.department, u.position, u.company].some(val => val?.toLowerCase().includes(s));
      const matchesDept = !dept || u.department === dept;
      const matchesRole = !role || u.roles.includes(role);
      return matchesSearch && matchesDept && matchesRole;
    });
  });

  displayedColumns = ['name', 'dept', 'direct', 'plus', 'roles', 'actions'];

  constructor() {
    // Hubungkan hasil filter ke dataSource tabel
    effect(() => {
      this.dataSource.data = this.filtered();
      if (this.paginator) {
        this.paginator.firstPage(); // Reset ke halaman 1 jika filter berubah
      }
    });
  }

  ngOnInit() {
    this.reload();
  }

  ngAfterViewInit() {
    this.dataSource.paginator = this.paginator;
  }

  onSearch(ev: Event) { this.q.set((ev.target as HTMLInputElement)?.value ?? ''); }

  visibleRoles(u: AdminUserRow) {
    return (u.roles || []).filter((r: RoleName) => r !== 'visitor') as RoleName[];
  }

  async reload() {
    this.loading.set(true);
    this.error.set('');
    try {
      const rows = await this.admin.getUsersWithRoles();
      rows.sort((a, b) => (a.name || '').localeCompare(b.name || ''));
      this.users.set(rows);
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to load users');
    } finally {
      this.loading.set(false);
    }
  }

  async editUser(u: AdminUserRow) {
    const ref = this.dialog.open(EditUserComponent, {
      width: '720px',
      data: {
        employee_id: u.employee_id,
        email: u.email,
        name: u.name,
        company: u.company,
        position: u.position,
        unit_id: u.unit_id ?? null
      },
    });

    const res: EditUserResult | undefined = await ref.afterClosed().toPromise();
    if (res === undefined) return; // User menekan 'Cancel'

    this.loading.set(true);
    this.error.set('');
    try {
      await Promise.all([
        this.admin.setSupervisors(u.employee_id, res.direct_id ?? null, res.plusone_id ?? null),
        this.admin.updateUserProfile(u.employee_id,  res.unit_id ?? null),
        this.rbac.setUserRolesByEmployee(u.employee_id, Array.from(res.roles))
      ]);

      this.snack.open('User updated successfully', 'OK', { duration: 2500 });
      await this.reload(); // Muat ulang data setelah semua berhasil disimpan

    } catch (e: any) {
      this.error.set(e?.message || 'Failed to save user data');
      this.snack.open(this.error(), 'Close', { duration: 4000 });
    } finally {
      this.loading.set(false);
    }
  }

  async deleteUser(u: AdminUserRow) {
    const dialogRef = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Delete User',
        message: `Are you sure you want to delete "${u.name || u.email }"?\nThis action cannot be undone.`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;

    this.loading.set(true);
    this.error.set('');
    try {
      await this.admin.deleteUser(u.employee_id);
      this.users.update(list => list.filter(x => x.employee_id !== u.employee_id));
      this.snack.open('User deleted', 'OK', { duration: 2000 });
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to delete user');
      this.snack.open(this.error(), 'Close', { duration: 3500 });
    } finally {
      this.loading.set(false);
    }
  }
}
