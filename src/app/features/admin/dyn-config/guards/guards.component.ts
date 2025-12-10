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
import { DynConfigService, GuardRow } from '../dyn-config.service';

@Component({
  standalone: true,
  selector: 'app-guards',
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
  ],
  templateUrl: './guards.component.html',
  styleUrls: ['./guards.component.scss']
})
export class GuardsComponent {
  private api = inject(DynConfigService);
  private snack = inject(MatSnackBar);

  loading = signal(false);
  guards = signal<GuardRow[]>([]);
  form: GuardRow = {
    guard_code: '',
    label: '',
    description: ''
  };
  isEditMode = signal(false);
  displayedColumns: string[] = ['code', 'label', 'description', 'actions'];

  constructor(){ this.refresh(); }

  async refresh() {
    this.loading.set(true);
    try {
      this.guards.set(await this.api.listGuards());
    } catch (e: any) {
      this.snack.open(`Error loading guards: ${e.message}`, 'Close');
      this.guards.set([]);
    } finally {
      this.loading.set(false);
    }
  }

  edit(g: GuardRow) {
    this.form = { ...g, description: g.description ?? '' };
    this.isEditMode.set(true);
  }

  reset() {
    this.form = { guard_code:'', label:'', description:'' };
    this.isEditMode.set(false);
  }

  async save() {
    if (!this.form.guard_code || !this.form.label) {
      this.snack.open('Code and Label are required.', 'Close');
      return;
    }
    this.loading.set(true);
    try {
      await this.api.upsertGuard({
        guard_code: this.form.guard_code.trim().toUpperCase(),
        label: this.form.label.trim(),
        description: this.form.description?.trim() || null
      });
      this.snack.open(`Guard ${this.form.guard_code} saved.`, 'OK', { duration: 2000 });
      this.reset();
      await this.refresh();
    } catch (e: any) {
      this.snack.open(`Error saving guard: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async remove(code: string) {
    if (!confirm(`Delete guard ${code}? This might break existing workflows.`)) return;
    this.loading.set(true);
    try {
      await this.api.deleteGuard(code);
      this.snack.open(`Guard ${code} deleted.`, 'OK', { duration: 2000 });
      await this.refresh();
      if (this.form.guard_code === code) {
        this.reset();
      }
    } catch (e: any) {
      this.snack.open(`Error deleting guard: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }
}
