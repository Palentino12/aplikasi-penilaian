import { Component, OnInit, inject, signal, computed } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, Router } from '@angular/router';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatDividerModule } from '@angular/material/divider';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { AdminService, SuperiorScoringPlan, SuperiorScoringAspectItem } from '../../admin/admin.service';
import { AppraisalService } from '../../../core/appraisal.service';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';
import { MatSelectModule } from '@angular/material/select';

@Component({
  selector: 'app-scoring-form',
  standalone: true,
  imports: [
    CommonModule, FormsModule, MatCardModule, MatButtonModule, MatIconModule,
    MatInputModule, MatFormFieldModule, MatProgressBarModule, MatDividerModule,
    MatSnackBarModule, MatDialogModule,
    MatSelectModule
  ],
  templateUrl: './scoring-form.component.html',
  styleUrls: ['./scoring-form.component.scss']
})
export class ScoringFormComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private router = inject(Router);
  private snack = inject(MatSnackBar);
  private api   = inject(AdminService);
  private appr  = inject(AppraisalService);
  private dialog = inject(MatDialog);

  loading = signal(true);
  saving  = signal(false);
  error   = signal('');
  plan    = signal<SuperiorScoringPlan | null>(null);
  access  = signal<{can_view:boolean; can_edit:boolean; can_submit:boolean}>({can_view:false,can_edit:false,can_submit:false});
  overallComment = signal<string>('');
  disciplinaryRecord = signal<any>(null);
  appraisalId!: number;

  // DATA INDIKATOR
  scoreOptions = [
    { val: 1, label: '1 - Buruk',       desc: 'Tidak sesuai prosedur/waktu, tidak ada inisiatif.' },
    { val: 2, label: '2 - Kurang',      desc: 'Kadang gagal tepat waktu/sesuai harapan, kurang tanggung jawab.' },
    { val: 3, label: '3 - Cukup',       desc: 'Sesuai target, waktu & prosedur. Berinisiatif jika berhalangan.' },
    { val: 4, label: '4 - Baik',        desc: 'Melebihi harapan, lebih cepat, mengusulkan perbaikan.' },
    { val: 5, label: '5 - Sangat Baik', desc: 'Jauh melebihi harapan, sangat cepat, inovatif & solutif.' }
  ];

  isFormValid = computed(() => {
    const p = this.plan();
    if (!p) return false;
    const allItems = p.aspects.flatMap(a => a.items);
    if (allItems.length === 0) return false;
    const allItemsValid = allItems.every(item =>
      item.score_superior != null && (item.comment_superior || '').trim().length > 0
    );
    const overallValid = (this.overallComment() || '').trim().length > 0;
    return allItemsValid && overallValid;
  });

  async ngOnInit() {
    this.appraisalId = Number(this.route.snapshot.paramMap.get('appraisalId'));
    if (this.appraisalId > 0) this.reload();
    else this.error.set('Invalid Appraisal ID.');
  }

  private async reload() {
    this.loading.set(true);
    try {
      const plan = await this.api.getSuperiorScoring(this.appraisalId);
      this.plan.set(plan);
      this.overallComment.set(plan.overall_comment || '');
      this.disciplinaryRecord.set((plan as any).disciplinary_record);
      this.access.set(await this.appr.getStageAccess(this.appraisalId));
    } catch (e: any) {
      this.plan.set(null);
      this.error.set(e?.message ?? 'Failed to load scoring data.');
    } finally {
      this.loading.set(false);
    }
  }

  async saveDraft() {
    if (!this.access().can_edit || this.saving() || !this.plan()) return;
    this.saving.set(true);
    try {
      const promises: Promise<void>[] = [];
      for (const aspect of this.plan()!.aspects) {
        for (const item of aspect.items) {
          const id = item.source === 'custom' ? item.dynamic_id! : item.subaspect_id!;
          promises.push(
            this.api.setSuperiorResponse(this.appraisalId, { source: item.source, id }, item.score_superior!, item.comment_superior || '')
          );
        }
      }
      await this.api.saveSuperiorOverallComment(this.appraisalId, this.overallComment());
      await Promise.all(promises);
      this.snack.open('Draft saved.', 'OK', { duration: 2000 });
    } finally { this.saving.set(false); }
  }

  async submit() {
    if (!this.access().can_submit || this.saving() || !this.plan() || !this.isFormValid()) {
      if(!this.isFormValid()) {
        this.snack.open('Please fill all scores, comments, and the overall comment.', 'Close', { duration: 3500 });
      }
      return;
    }

    const dialogRef = this.dialog.open(ConfirmComponent, {
      data: {
        title: 'Submit Scoring',
        message: 'Are you sure you want to submit your scoring for this employee?',
        confirmText: 'Submit',
        color: 'primary'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;

    this.saving.set(true);
    try {
      await this.saveDraft();
      const note = `Superior Comment: ${this.overallComment() || 'N/A'}`;
      await this.appr.advanceWorkflow(
        this.appraisalId,
        note,
        { decision: 'submit:superior', overall_comment: this.overallComment() || '' }
      );
      this.snack.open(`Submitted successfully!`, 'OK', { duration: 2500 });
      await this.reload();
      this.router.navigate(['/superior/review']);
    } catch (e:any) {
      this.snack.open(e?.message ?? 'Submit failed.', 'Close', { duration: 4500 });
    } finally { this.saving.set(false); }
  }

  selfDesc(it: any): string | null { return it?.description_self ?? it?.description ?? null; }
  selfComment(it: any): string | null { return it?.comment_self ?? null; }
  selfScore(it: any): number | null { return typeof it?.score_self === 'number' ? it.score_self : null; }
  trackItem = (_: number, it: SuperiorScoringAspectItem) => it.subaspect_id ?? it.dynamic_id ?? _;
}
