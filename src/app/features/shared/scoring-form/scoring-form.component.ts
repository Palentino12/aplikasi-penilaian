import { Component, OnInit, inject, signal, computed } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, Router } from '@angular/router';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { AppraisalService } from '../../../core/appraisal.service';
import { AdminService } from '../../admin/admin.service';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';
import { MatDividerModule } from '@angular/material/divider';
import { MatSelectModule } from '@angular/material/select';

type ItemSource = 'fixed' | 'custom';
interface ScoringItem {
  source: ItemSource;
  subaspect_id?: string | null;
  dynamic_id?: string | null;
  name: string;
  description: string | null;
  weight: number;
  score_self: number | null;
  comment_self: string | null;
  self_overall_comment?: string | null;
}
interface ScoringAspect {
  aspect_id: string;
  name: string;
  aspect_weight: number;
  items: ScoringItem[];
}

@Component({
  selector: 'app-scoring-form',
  standalone: true,
  imports: [
    CommonModule, FormsModule,
    MatCardModule, MatButtonModule, MatIconModule,
    MatInputModule, MatFormFieldModule, MatSnackBarModule, MatProgressBarModule,
    MatDialogModule, MatDividerModule,
    MatSelectModule
  ],
  templateUrl: './scoring-form.component.html',
  styleUrls: ['./scoring-form.component.scss'],
})
export class ScoringFormComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private router = inject(Router);
  private snack = inject(MatSnackBar);
  private admin = inject(AdminService);
  private appraisal = inject(AppraisalService);
  private dialog = inject(MatDialog);

  loading = signal(true);
  saving  = signal(false);
  error   = signal('');
  appraisalId = signal<number>(0);
  periodName  = signal<string>('');
  aspects     = signal<ScoringAspect[]>([]);
  access      = signal<{ can_view:boolean; can_edit:boolean; can_submit:boolean }>({ can_view:false, can_edit:false, can_submit:false });
  overallComment = signal('');
  disciplinaryRecord = signal<any>(null);

  // DATA INDIKATOR KINERJA
  scoreOptions = [
    { val: 1, label: '1 - Buruk',       desc: 'Tidak sesuai prosedur/waktu, tidak ada inisiatif.' },
    { val: 2, label: '2 - Kurang',      desc: 'Kadang gagal tepat waktu/sesuai harapan, kurang tanggung jawab.' },
    { val: 3, label: '3 - Cukup',       desc: 'Sesuai target, waktu & prosedur. Berinisiatif jika berhalangan.' },
    { val: 4, label: '4 - Baik',        desc: 'Melebihi harapan, lebih cepat, mengusulkan perbaikan.' },
    { val: 5, label: '5 - Sangat Baik', desc: 'Jauh melebihi harapan, sangat cepat, inovatif & solutif.' }
  ];

  isFormValid = computed(() => {
    const all = this.aspects().flatMap(a => a.items);
    if (all.length === 0) return false;

    const allItemsValid = all.every(it =>
      it.score_self != null && (it.comment_self || '').trim().length > 0
    );
    const overallValid = (this.overallComment() || '').trim().length > 0;
    return allItemsValid && overallValid;
  });

  progress = computed(() => {
    const all = this.aspects().flatMap(a => a.items);
    const total  = all.length;
    if (total === 0) return 0;
    const filled = all.filter(it => it.score_self != null && (it.comment_self||'').trim()).length;
    return Math.round(filled / total * 100);
  });

  async ngOnInit() {
    const resolvedId = Number(this.route.snapshot.data['appraisalId'] || 0);
    const fromParam  = Number(this.route.snapshot.paramMap.get('appraisalId') || 0);
    let id = resolvedId || fromParam;
    if (!id) {
      const periodId = this.route.snapshot.paramMap.get('periodId');
      if (!periodId) { this.error.set('Invalid route.'); return; }
      id = Number(await this.admin.ensureAppraisalForPeriod(periodId));
    }
    this.appraisalId.set(id);
    await this.reload();
  }

  private async reload() {
    this.loading.set(true);
    this.error.set('');
    try {
      const form = await this.admin.getScoringForm(this.appraisalId());
      this.periodName.set(form.period ?? '');
      this.aspects.set((form.aspects || []) as ScoringAspect[]);
      // Set disciplinary record dari response
      this.disciplinaryRecord.set((form as any).disciplinary_record);
      this.access.set(await this.appraisal.getStageAccess(this.appraisalId()));
      this.overallComment.set((form as any).self_overall_comment || '');
    } catch (e:any) { /*...*/ }
    finally { this.loading.set(false); }
  }

  async saveDraft() {
    if (!this.access().can_edit || this.saving()) return;
    this.saving.set(true);
    try {
      const aId = this.appraisalId();
      const jobs: Promise<void>[] = [];
      for (const a of this.aspects()) {
        for (const it of a.items) {
          const score = it.score_self == null ? null : Number(it.score_self);
          const comment = (it.comment_self ?? '').trim() || null;
          const desc    = (it.description ?? '').trim() || null;

          if (it.source === 'fixed' && it.subaspect_id) {
            jobs.push(this.admin.saveSelfFixed(aId, it.subaspect_id, score, comment, desc));
          } else if (it.source === 'custom') {
            jobs.push(this.admin.saveSelfCustom(aId, a.aspect_id, it.name, score, comment, desc));
          }
        }
      }
      jobs.push(this.admin.saveSelfOverallComment(aId, this.overallComment()));
      await Promise.all(jobs);
      this.snack.open('Draft saved.', 'OK', { duration: 2000 });
    } finally { this.saving.set(false); }
  }

  async submit() {
    if (!this.access().can_submit || this.saving() || !this.isFormValid()) {
      if(!this.isFormValid()) {
        this.snack.open('Please fill all scores, comments, and the overall comment.', 'Close', { duration: 3500 });
      }
      return;
    }

    const dialogRef = this.dialog.open(ConfirmComponent, {
      data: {
        title: 'Submit Self-Scoring',
        message: 'Are you sure you want to submit your self-scoring?\nThis action cannot be undone.',
        confirmText: 'Submit',
        color: 'primary'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;

    this.saving.set(true);
    try {
      await this.saveDraft();
      await this.appraisal.advanceWorkflow(
        this.appraisalId(),
        `Employee submitted: ${this.overallComment() || 'N/A'}`,
        { decision: 'submit:self' }
      );
      this.snack.open(`Submitted successfully!`, 'OK', { duration: 2500 });
      await this.reload();
      this.router.navigate(['/my-appraisal'], { replaceUrl: true });
    } catch (e:any) {
      this.snack.open(e?.message ?? 'Submit failed.', 'Close', { duration: 4500 });
    } finally {
      this.saving.set(false);
    }
  }
}
