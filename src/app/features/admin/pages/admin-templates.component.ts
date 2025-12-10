import { Component, OnInit, computed, inject, signal, WritableSignal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { RouterLink } from '@angular/router';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule }   from '@angular/material/icon';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule }  from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatTooltipModule } from '@angular/material/tooltip';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';
import { AdminService, Audience, TemplateRow } from '../admin.service';

@Component({
  standalone: true,
  selector: 'app-admin-templates',
  imports: [
    CommonModule,
    RouterLink,
    FormsModule,
    MatCardModule,
    MatButtonModule,
    MatIconModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatTooltipModule,
    MatProgressBarModule,
    MatDialogModule,
    MatSnackBarModule
  ],
  templateUrl: './admin-templates.component.html',
  styleUrls: ['./admin-templates.component.scss'],
})
export class AdminTemplatesComponent implements OnInit {
  private api = inject(AdminService);
  private dialog = inject(MatDialog);
  private snack = inject(MatSnackBar);

  newName: WritableSignal<string> = signal<string>('');
  newAudience: WritableSignal<Audience> = signal<Audience>('staff');
  audienceFilter: WritableSignal<'' | Audience> = signal<'' | Audience>('');
  q: WritableSignal<string> = signal<string>('');
  rows: WritableSignal<TemplateRow[]> = signal<TemplateRow[]>([]);
  loading = signal<boolean>(false);
  error = signal<string>('');
  canCreate = computed(() => this.newName().trim().length > 0);

  ngOnInit(): void { this.load(); }

  async load() {
    this.loading.set(true);
    this.error.set('');
    try {
      const aud = this.audienceFilter() || undefined;
      const list = await this.api.listTemplates(aud ? { audience: aud } : undefined);
      this.rows.set(list);
    } catch (e: any) {
      console.error(e);
      this.error.set(e?.message ?? 'Failed to load templates');
    } finally {
      this.loading.set(false);
    }
  }

  onNewNameInput(e: Event) { this.newName.set(((e.target as HTMLInputElement).value || '').trim()); }
  onNewAudienceChange(v: Audience) { this.newAudience.set(v); }
  onFilterAudienceChange(v: '' | Audience) { this.audienceFilter.set(v); this.load(); }
  onQInput(e: Event) { this.q.set(((e.target as HTMLInputElement).value || '').toLowerCase()); }
  filteredRows(): TemplateRow[] {
    const s = this.q().trim();
    if (!s) return this.rows();
    return this.rows().filter(t =>
      (t.name || '').toLowerCase().includes(s) ||
      (t.audience || '').toLowerCase().includes(s) ||
      (t.created_by_name || '').toLowerCase().includes(s) ||
      (t.edited_by_name || '').toLowerCase().includes(s)
    );
  }
  trackByTemplate = (_: number, r: TemplateRow) => r.template_id;
  async create() {
    if (!this.canCreate()) return;
    this.loading.set(true);
    this.error.set('');
    try {
      await this.api.createTemplate(this.newName().trim(), this.newAudience());
      this.newName.set('');
      await this.load();
    } catch (e: any) {
      console.error(e);
      this.error.set(e?.message ?? 'Failed to create template');
    } finally {
      this.loading.set(false);
    }
  }
  async rename(t: TemplateRow) {
    const next = prompt('Rename template', t.name);
    if (!next || next.trim() === t.name) return;
    try {
      await this.api.renameTemplate(t.template_id, next.trim());
      await this.load();
    } catch (e: any) {
      this.snack.open(e?.message ?? 'Rename failed', 'Close');
    }
  }
  async duplicate(t: TemplateRow) {
    if (!confirm(`Duplicate template "${t.name}"?`)) return;
    try {
      await this.api.duplicateTemplate(t.template_id);
      await this.load();
    } catch (e: any) {
      this.snack.open(e?.message ?? 'Duplicate failed', 'Close');
    }
  }

  async remove(t: TemplateRow) {
    const dialogRef = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Delete Template',
        message: `Are you sure you want to delete template "${t.name}"?`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;

    try {
      await this.api.deleteTemplate(t.template_id);
      this.rows.set(this.rows().filter(x => x.template_id !== t.template_id));
      this.snack.open('Template deleted', 'OK', { duration: 2000 });
    } catch (e: any) {
      this.snack.open(e?.message ?? 'Delete failed', 'Close');
    }
  }

  async toggleActive(t: TemplateRow) {
    try {
      await this.api.setTemplateActive(t.template_id, !(t.is_active ?? true));
      await this.load();
    } catch (e: any) {
      this.snack.open(e?.message ?? 'Update failed', 'Close');
    }
  }
}
