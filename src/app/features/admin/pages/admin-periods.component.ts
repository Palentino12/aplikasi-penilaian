import { CommonModule } from '@angular/common';
import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatToolbarModule } from '@angular/material/toolbar';
import { MatCardModule } from '@angular/material/card';
import { MatTableModule } from '@angular/material/table';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatChipsModule } from '@angular/material/chips';
import { MatSlideToggleModule } from '@angular/material/slide-toggle';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatDatepickerModule } from '@angular/material/datepicker';
import { MatNativeDateModule } from '@angular/material/core';
import { AdminService, Audience, TemplateRow, PeriodRow } from '../admin.service';
import { PeriodDatesDialogComponent } from './period-dates.dialog';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';

type EditableInfo = {
  hasEditableStaff: boolean;
  hasEditableNonstaff: boolean;
  hasAnyEditable: boolean;
};

@Component({
  standalone: true,
  selector: 'app-admin-periods',
  templateUrl: './admin-periods.component.html',
  styleUrls: ['./admin-periods.component.scss'],
  imports: [
    CommonModule,
    FormsModule,
    MatToolbarModule,
    MatCardModule,
    MatTableModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatButtonModule,
    MatIconModule,
    MatChipsModule,
    MatSlideToggleModule,
    MatProgressBarModule,
    MatDialogModule,
    MatSnackBarModule,
    MatDatepickerModule,
    MatNativeDateModule,
  ],
})
export class AdminPeriodsComponent implements OnInit {
  private admin = inject(AdminService);
  private dialog = inject(MatDialog);
  private snack = inject(MatSnackBar);

  // state
  loading = signal<boolean>(false);
  error = signal<string>('');

  years = signal<number[]>([]);
  year = signal<number>(new Date().getFullYear());

  // pilih template sekali setahun
  staffTemplates = signal<TemplateRow[]>([]);
  nonstaffTemplates = signal<TemplateRow[]>([]);
  staffTemplateId = signal<string | null>(null);
  nonstaffTemplateId = signal<string | null>(null);

  // daftar periods dalam tahun terpilih
  periods = signal<PeriodRow[]>([]);

  // cache “editable info” agar tak bolak balik query
  private editableCache = new Map<string, EditableInfo>();

  // form: tambah period
  newPeriodName = signal<string>('');
  newPeriodStart = signal<string | null>(null); // ISO
  newPeriodEnd = signal<string | null>(null);   // ISO

  // helpers (untuk UI)
  staffTplName = computed(() => {
    const id = this.staffTemplateId();
    if (!id) return '—';
    return this.staffTemplates().find(t => t.template_id === id)?.name ?? '—';
  });
  nonstaffTplName = computed(() => {
    const id = this.nonstaffTemplateId();
    if (!id) return '—';
    return this.nonstaffTemplates().find(t => t.template_id === id)?.name ?? '—';
  });

  hasOpenOrActive = computed(() => this.periods().some(p => p.is_open || p.is_active));
  canSaveTemplates = computed(() =>
    !this.hasOpenOrActive() &&
    !!this.staffTemplateId() &&
    !!this.nonstaffTemplateId()
  );

  earliestStartISO = computed(() => {
    const dates = this.periods()
      .map(p => p.start_at)
      .filter((d): d is string => !!d);
    if (!dates.length) return null;
    return dates.slice().sort()[0]!;
  });

  // Auto-disable toggle PLAN jika tidak ada aspek editable di tahun berjalan
  planToggleDisabled = computed(() => {
    const sId = this.staffTemplateId();
    const nId = this.nonstaffTemplateId();
    // jika dua2nya null -> jelas disabled
    if (!sId && !nId) return true;

    const s = sId ? this.editableCache.get(sId) : undefined;
    const n = nId ? this.editableCache.get(nId) : undefined;

    // kalau cache belum ada, jangan disable dulu
    if (sId && !s) return false;
    if (nId && !n) return false;

    const hasAny = (s?.hasAnyEditable ?? false) || (n?.hasAnyEditable ?? false);
    return !hasAny;
  });

  async ngOnInit() {
    await this.loadYears();
    await this.loadAllForYear();
  }

  private toast(msg: string) {
    this.snack.open(msg, 'Dismiss', { duration: 3000 });
  }

  // ===== data loading =====
  private async loadYears() {
    try {
      this.loading.set(true);
      const ys = await this.admin.listYears();
      this.years.set(ys);
      if (!ys.includes(this.year())) this.year.set(ys[0] ?? new Date().getFullYear());
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to load years');
    } finally {
      this.loading.set(false);
    }
  }

  async onChangeYear(y: number) {
    this.year.set(y);
    await this.loadAllForYear();
  }
  reloadAll() { return this.loadAllForYear(); }

  private async primeEditable(templateId: string | null) {
    if (!templateId || this.editableCache.has(templateId)) return;

    try {
      const aspects = await this.admin.listTemplateAspects(templateId);
      const info = {
        hasEditableStaff: (aspects as any[]).some((a: any) => !!a.editable_staff),
        hasEditableNonstaff: (aspects as any[]).some((a: any) => !!a.editable_nonstaff),
        hasAnyEditable: (aspects as any[]).some((a: any) => !!a.editable_staff || !!a.editable_nonstaff),
      };
      this.editableCache.set(templateId, info);
    } catch {
      this.editableCache.set(templateId, {
        hasEditableStaff: false,
        hasEditableNonstaff: false,
        hasAnyEditable: false,
      });
    }
  }

  private async loadAllForYear() {
    try {
      this.loading.set(true);
      this.error.set('');

      const [staffTpls, nonStaffTpls] = await Promise.all([
        this.admin.listTemplates({ audience: 'staff' as Audience }),
        this.admin.listTemplates({ audience: 'nonstaff' as Audience }),
      ]);
      this.staffTemplates.set(staffTpls);
      this.nonstaffTemplates.set(nonStaffTpls);

      // meta template per tahun
      const meta = await this.admin.getYearTemplates(this.year());
      this.staffTemplateId.set(meta.staff_template_id ?? null);
      this.nonstaffTemplateId.set(meta.nonstaff_template_id ?? null);

      // seed cache editable
      await this.primeEditable(this.staffTemplateId());
      await this.primeEditable(this.nonstaffTemplateId());

      // periods dalam tahun ini
      const ps = await this.admin.listPeriods(this.year());
      this.periods.set(ps);
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to load data');
    } finally {
      this.loading.set(false);
    }
  }

  // ===== year templates (dipilih sekali/tahun) =====
  async saveYearTemplates() {
    try {
      if (!this.canSaveTemplates()) return;
      this.loading.set(true);
      await this.admin.assignYearTemplates({
        year: this.year(),
        staff_template_id: this.staffTemplateId(),
        nonstaff_template_id: this.nonstaffTemplateId(),
      });

      // refresh & cache info editable
      await this.primeEditable(this.staffTemplateId());
      await this.primeEditable(this.nonstaffTemplateId());

      this.toast('Templates saved');
      await this.loadAllForYear();
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to save templates for year');
      this.toast(this.error());
    } finally {
      this.loading.set(false);
    }
  }

  // ===== periods =====
  async createPeriod() {
    const nm = (this.newPeriodName() || '').trim();
    if (!nm) return;
    try {
      this.loading.set(true);
      await this.admin.upsertPeriod({
        year: this.year(),
        name: nm,
        start_at: this.newPeriodStart(),
        end_at: this.newPeriodEnd(),
      });
      const ps = await this.admin.listPeriods(this.year());
      this.periods.set(ps);
      this.newPeriodName.set('');
      this.newPeriodStart.set(null);
      this.newPeriodEnd.set(null);
      this.toast('Period created');
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to create period');
      this.toast(this.error());
    } finally {
      this.loading.set(false);
    }
  }

  async toggleOpen(p: PeriodRow, v: boolean) {
    try {
      this.loading.set(true);
      await this.admin.setPeriodOpen(p.period_id, v);
      this.periods.set(
        this.periods().map(x => (x.period_id === p.period_id ? { ...x, is_open: v } : x))
      );
      this.toast(`Period "${p.name}" ${v ? 'opened' : 'closed'}`);
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to update Open status');
      this.toast(this.error());
    } finally {
      this.loading.set(false);
    }
  }

  async toggleActive(p: PeriodRow, v: boolean) {
    try {
      this.loading.set(true);
      await this.admin.setActivePeriod(p.period_id, v);
      this.periods.set(
        this.periods().map(x => (x.period_id === p.period_id ? { ...x, is_active: v } : x))
      );
      this.toast(`Active = ${v ? 'ON' : 'OFF'}`);
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to update Active status');
      this.toast(this.error());
    } finally {
      this.loading.set(false);
    }
  }

  async togglePlanEdit(p: PeriodRow, v: boolean) {
    // Simpan state lama untuk rollback jika gagal
    const oldState = !v;
    // Update UI Optimistic
    // Update signal periods dengan state baru 'v'
    this.periods.set(
      this.periods().map(x => x.period_id === p.period_id ? { ...x, plan_edit: v } : x)
    );

    try {
      // Panggil Backend
      await this.admin.setPlanEdit(p.period_id, v);
      this.toast(`Plan Edit ${v ? 'enabled' : 'disabled'} for "${p.name}"`);
    } catch (e: any) {
      console.error(e);
      // JIKA ERROR: Revert UI (Kembalikan ke oldState)
      this.periods.set(
        this.periods().map(x => x.period_id === p.period_id ? { ...x, plan_edit: oldState } : x)
      );

      // Tampilkan pesan error dari backend
      const msg = e.error?.message || e.message || 'Failed to update Plan Edit';
      this.snack.open(msg, 'Close', { duration: 5000, panelClass: ['warn-snackbar'] });
    }
  }

  async editDates(p: PeriodRow) {
    const ref = this.dialog.open(PeriodDatesDialogComponent, {
      data: { start_at: p.start_at ?? null, end_at: p.end_at ?? null },
      width: '520px',
    });
    const res = await ref.afterClosed().toPromise();
    if (!res) return;

    try {
      this.loading.set(true);
      await this.admin.setPeriodDates(p.period_id, res.start_at ?? null, res.end_at ?? null);
      this.periods.set(
        this.periods().map(x =>
          x.period_id === p.period_id ? { ...x, start_at: res.start_at ?? null, end_at: res.end_at ?? null } : x
        )
      );
      this.toast('Dates updated');
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to set dates');
      this.toast(this.error());
    } finally {
      this.loading.set(false);
    }
  }

  async deletePeriod(p: PeriodRow) {
    const dialogRef = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Delete Period',
        message: `Are you sure you want to delete period "${p.name}" (${p.year})?`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;
    try {
      this.loading.set(true);
      await this.admin.deletePeriod(p.period_id);
      this.periods.set(this.periods().filter(x => x.period_id !== p.period_id));
      this.toast('Period deleted');
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to delete period');
      this.toast(this.error());
    } finally {
      this.loading.set(false);
    }
  }

  // alias agar template lama kompatibel
  openDates(p: PeriodRow) { return this.editDates(p); }
  delete(p: PeriodRow) { return this.deletePeriod(p); }

  // Datepicker handlers: native Date -> ISO
  onStartDateChange(d: Date | null) {
    this.newPeriodStart.set(d ? new Date(d).toISOString() : null);
  }
  onEndDateChange(d: Date | null) {
    this.newPeriodEnd.set(d ? new Date(d).toISOString() : null);
  }
}
