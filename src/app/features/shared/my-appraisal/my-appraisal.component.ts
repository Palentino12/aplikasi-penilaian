// src/app/features/shared/my-appraisal/my-appraisal.component.ts
import { Component, Input, OnInit, computed, inject, signal, NgZone } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { Router } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { AdminService, PeriodRow } from '../../admin/admin.service';
import { RolesService } from '../../../core/roles.service';
import { AppraisalService } from '../../../core/appraisal.service';

type Audience = 'staff' | 'nonstaff';

@Component({
  selector: 'app-my-appraisal',
  standalone: true,
  imports: [
    CommonModule,
    MatCardModule,
    MatButtonModule,
    MatIconModule,
    MatProgressBarModule,
    MatTooltipModule,
    MatSnackBarModule,
    DatePipe
  ],
  templateUrl: './my-appraisal.component.html',
  styleUrls: ['./my-appraisal.component.scss'],
})
export class MyAppraisalComponent implements OnInit {
  @Input() audience: Audience | null = null;

  private api   = inject(AdminService);
  private roles = inject(RolesService);
  private router= inject(Router);
  private snack = inject(MatSnackBar);
  private zone  = inject(NgZone);
  private appr  = inject(AppraisalService);

  loading = signal<boolean>(false);
  error   = signal<string>('');
  early   = signal<PeriodRow | null>(null);
  scoring = signal<PeriodRow[]>([]);

  // Sinyal untuk menyimpan stage code dan label map
  private stageByPeriod = signal<Record<string, string | null>>({});
  private stageLabelMap = signal<Map<string, string>>(new Map());

  // Helper utk template
  stageOf = (periodId?: string | null): string | null =>
    (periodId ? (this.stageByPeriod()[periodId] ?? null) : null);

  periodsForTimeline = computed(() => {
    const items: Array<{ id: string; label: string; start?: string | null; end?: string | null; kind: 'early'|'scoring'|'success' }> = [];
    const e = this.early();
    if (e) items.push({ id: e.period_id, label: (e.name || 'Early Year').toLowerCase(), start: e.start_at, end: e.end_at, kind: 'early' });
    for (const p of this.scoring()) {
      items.push({ id: p.period_id, label: (p.name || '').toLowerCase(), start: p.start_at, end: p.end_at, kind: 'scoring' });
    }
    items.push({ id: 'success', label: 'Success', kind: 'success' });
    return items;
  });

  async ngOnInit() { await this.load(); }

  private async resolveAudience(): Promise<Audience> {
    if (this.audience === 'staff' || this.audience === 'nonstaff') return this.audience;
    const mine = await this.roles.myRoles();
    if (mine.includes('staff')) return 'staff';
    if (mine.includes('nonstaff')) return 'nonstaff';
    return 'nonstaff';
  }

 private async load() {
    try {
      this.loading.set(true);
      this.error.set('');

      const audience = await this.resolveAudience();
      const year = new Date().getFullYear();

      // Ambil data master
      const [periods, flags, stageLabels] = await Promise.all([
        this.api.listPeriods(year),
        this.api.getEditableFlags(year),
        this.appr.getAllStageLabels() // Ambil label stage
      ]);

      this.stageLabelMap.set(stageLabels); //  Simpan label

      // Terapkan logika 'editable'
      const okForAudience  = audience === 'staff' ? !!flags.staff : !!flags.nonstaff;
      const earlyCandidate = periods.find(p => p.plan_edit) || null;
      this.early.set(earlyCandidate && okForAudience ? earlyCandidate : null);

      // Filter periode scoring
      const scoring = periods
        .filter(p => !p.plan_edit)
        .sort((a, b) => (a.start_at || '').localeCompare(b.start_at || ''));
      this.scoring.set(scoring);

      //  Ambil current stage per period
      const periodIds = [
        ...(this.early() ? [this.early()!.period_id] : []),
        ...this.scoring().map(p => p.period_id)
      ].filter(Boolean) as string[];

      const entries: Array<Promise<[string, string | null]>> = periodIds.map(async pid => {
        const appraisalId = await this.api.ensureAppraisalForPeriod(pid);
        const st = await this.appr.getCurrentStage(appraisalId); // baca appraisal.dyn_stage
        return [pid, st] as [string, string | null];
      });

      const resolved = await Promise.all(entries);
      const nextMap: Record<string, string | null> = {};
      for (const [pid, st] of resolved) nextMap[pid] = st ?? null;

      this.stageByPeriod.set(nextMap); //  Simpan stage code

      // Prefetch komponen form
      import('../scoring-form/scoring-form.component').catch(() => {});
    } catch (e: any) {
      console.error(e);
      this.error.set(e?.message ?? 'Failed to load periods.');
    } finally {
      this.loading.set(false);
    }
  }

  getStageConfig(stage: string): { label: string, class: string } {
    // Format text: ganti underscore jadi spasi, uppercase
    const label = stage.replace(/_/g, ' ').toUpperCase();

    let cssClass = 'badge-gray';

    if (stage.includes('draft')) cssClass = 'badge-gray';
    else if (stage.includes('scoring')) cssClass = 'badge-blue'; // Fase penilaian
    else if (stage.includes('review')) cssClass = 'badge-purple'; // Fase review atasan
    else if (stage.includes('completed') || stage.includes('final')) cssClass = 'badge-green'; // Selesai
    else if (stage.includes('request_changes')) cssClass = 'badge-red'; // Revisi
    return { label, class: cssClass };
  }

  // Helper baru untuk mendapatkan label dari code
  getStageLabel(periodId: string | null): string | null {
    if (!periodId) return null;
    const code = this.stageByPeriod()[periodId]; // Ambil code, misal: 'scoring_self'
    if (!code) return 'Not Started';
    return this.stageLabelMap().get(code) ?? code; // Ambil label, misal: 'Self Scoring'
  }

  async onFillEarly() {
    try {
      this.loading.set(true);
      const e = this.early();
      if (!e) return;
      const appraisalId = await this.api.ensureAppraisalForPeriod(e.period_id);
      this.zone.run(() => this.router.navigate(['/my/plan', appraisalId]));
    } catch (err: any) {
      console.error(err);
      const msg = err?.message ?? 'Failed to open Early-Year form.';
      this.error.set(msg);
      this.snack.open(msg, 'Close', { duration: 5000, panelClass: 'snack-error' });
    } finally {
      this.loading.set(false);
    }
  }

  async onFillScoring(p: PeriodRow & { __loading?: boolean }) {
    p.__loading = true;
    try {
      await this.router.navigate(['/score/start', p.period_id]);
    } finally {
      p.__loading = false;
    }
  }
}
