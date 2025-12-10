// src/app/features/admin/rbac/roles/roles.component.ts
import { Component, signal, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatTableModule } from '@angular/material/table';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { ConfirmComponent } from '../../../../shared/dialogs/confirm/confirm.component';

import { RbacAdminService, DynRole } from '../rbac-admin.service';

@Component({
  standalone: true,
  selector: 'app-roles',
  templateUrl: './roles.component.html',
  styleUrls: ['./roles.component.scss'],
  imports: [
    CommonModule,
    FormsModule,
    MatCardModule,
    MatFormFieldModule,
    MatInputModule,
    MatButtonModule,
    MatIconModule,
    MatTableModule,
    MatProgressBarModule,
    MatSnackBarModule,
    MatDialogModule,
  ],
})
export class RolesComponent {
  private api = inject(RbacAdminService);
  private snack = inject(MatSnackBar);
  private dialog = inject(MatDialog);
  loading = signal(false);
  roles = signal<DynRole[]>([]);
  editing = signal<DynRole>({ role_code: '', name: '', description: '' });
  isEditMode = signal(false);
  displayedColumns: string[] = ['code', 'name', 'description', 'actions'];

  constructor() {
    this.refresh();
  }

  async refresh() {
    this.loading.set(true);
    try {
      const detailedRoles = await this.api.listRolesWithDetails(); //
      this.roles.set(detailedRoles.map((r: DynRole) => ({ //
        role_code: r.role_code,
        name: r.name, // Map dari role_name
        description: r.description ?? '', // Handle null description
      })));
    } catch (e: any) {
      this.snack.open(`Error loading roles: ${e.message}`, 'Close');
      this.roles.set([]);
    } finally {
      this.loading.set(false);
    }
  }

  edit(r?: DynRole) {
    if (!r) {
      this.editing.set({ role_code: '', name: '', description: '' });
      this.isEditMode.set(false);
    } else {
      this.editing.set({
        role_code: r.role_code,
        name: r.name ?? '', // Handle null
        description: r.description ?? '', // Handle null
      });
      this.isEditMode.set(true);
    }
  }

  clearForm() {
    this.edit();
  }

  async save() {
    const currentEdit = this.editing();
    if (!currentEdit.role_code || !currentEdit.name) {
      this.snack.open('Code and Name are required.', 'Close');
      return;
    }
    this.loading.set(true);
    try {
      await this.api.upsertRole({ //
        role_code: currentEdit.role_code,
        name: currentEdit.name,
        description: currentEdit.description || null // Kirim null jika kosong
      });
      this.snack.open(`Role ${currentEdit.role_code} saved.`, 'OK', { duration: 2000 });
      await this.refresh();
      this.clearForm();
    } catch (error: any) {
      this.snack.open(`Error saving role: ${error.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async del(r: DynRole) {
    const dialogRef = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Delete Role',
        message: `Are you sure you want to delete role "${r.name}" (<code>${r.role_code}</code>)?\nThis cannot be undone.`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;

    this.loading.set(true);
    try {
      await this.api.deleteRole(r.role_code); //
      this.snack.open(`Role ${r.role_code} deleted.`, 'OK', { duration: 2000 });
      await this.refresh();
      if (this.editing().role_code === r.role_code) {
        this.clearForm();
      }
    } catch (error: any) {
      this.snack.open(`Error deleting role: ${error.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }
}
