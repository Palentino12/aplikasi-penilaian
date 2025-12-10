import { Component, OnInit, inject, signal, computed } from '@angular/core';
import { ActivatedRoute, Router } from '@angular/router';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatDividerModule } from '@angular/material/divider';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';
import { AdminService } from '../../admin/admin.service';
import { AppraisalService } from '../../../core/appraisal.service';
import { MatSelectModule } from '@angular/material/select';

export interface PlusOneItem {
  subaspect_id?: string | null;
  dynamic_id?: string | null;
  name: string;
  description_self: string | null;
  weight: number;
  score_self: number | null;
  comment_self: string | null;
  score_superior: number | null;
  comment_superior: string | null;
  score_superior_plus_1: number | null;
  comment_superior_plus_1: string | null;
  source: 'fixed' | 'custom';
}
export interface PlusOneAspect {
  aspect_id: string;
  name: string;
  order_index: number;
  items: PlusOneItem[];
}
export interface PlusOneScoringPlan {
  appraisal_id: number;
  employee: { employee_id: number; name: string; position?: string; department?: string };
  period:   { period_id: string; label: string };
  overall_comment_self?: string | null ;
  overall_comment_superior?: string | null;
  overall_comment_plusone?: string | null;
  disciplinary_record?: any;
  aspects: PlusOneAspect[];
}

@Component({
  standalone: true,
  selector: 'app-plusone-scoring',
  templateUrl: './plusone-scoring.component.html',
  styleUrls: ['./plusone-scoring.component.scss'],
  imports: [
    CommonModule, FormsModule,
    MatCardModule, MatButtonModule, MatIconModule,
    MatInputModule, MatFormFieldModule, MatDividerModule,
    MatProgressBarModule, MatTooltipModule,
    MatSnackBarModule, MatDialogModule,
    MatSelectModule
  ]
})
export class PlusOneScoringComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private router = inject(Router);
  private api   = inject(AdminService);
  private appr  = inject(AppraisalService);
  private snack = inject(MatSnackBar);
  private dialog = inject(MatDialog);

  appraisalId = 0;

  loading = signal(true);
  saving  = signal(false);
  error   = signal('');
  plan    = signal<PlusOneScoringPlan | null>(null);
  overallNote = signal('');
  access  = signal<{can_view:boolean; can_edit:boolean; can_submit:boolean}>({can_view:false,can_edit:false,can_submit:false});
  disciplinaryRecord = signal<any>(null);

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
      item.score_superior_plus_1 != null && (item.comment_superior_plus_1 || '').trim().length > 0
    );
    const overallValid = (this.overallNote() || '').trim().length > 0;
    return allItemsValid && overallValid;
  });

  ngOnInit(): void {
    this.appraisalId = Number(this.route.snapshot.paramMap.get('appraisalId') || 0);
    if (this.appraisalId > 0) this.reload();
    else this.error.set('Invalid Appraisal ID.');
  }

  private async reload() {
    this.loading.set(true);
    try {
      const data = await this.api.plusOneGetScoring(this.appraisalId) as PlusOneScoringPlan;
      this.plan.set(data);
      this.overallNote.set(data.overall_comment_plusone || '');
      this.disciplinaryRecord.set((data as any).disciplinary_record);
      this.access.set(await this.appr.getStageAccess(this.appraisalId));
    } catch (e: any) {
      this.plan.set(null);
      this.error.set(e?.message ?? 'Data construction failed.');
    } finally {
      this.loading.set(false);
    }
  }

  async saveDraft() {
    if (!this.plan() || this.saving() || !this.access().can_edit) return;
    this.saving.set(true);
    try {
      const promises: Promise<void>[] = [];
      for (const a of this.plan()!.aspects) {
        for (const it of a.items) {
          const target = it.source === 'custom'
            ? { source: 'custom' as const, id: it.dynamic_id! }
            : { source: 'fixed'  as const, id: it.subaspect_id! };

          promises.push(this.api.setPlusOneResponse(
            this.appraisalId, target,
            it.score_superior_plus_1,
            it.comment_superior_plus_1 || ''
          ));
        }
      }
      promises.push(this.api.savePlusOneOverallComment(this.appraisalId, this.overallNote()));
      await Promise.all(promises);
      this.snack.open('Draft saved.', 'OK', { duration: 2200 });
    } finally { this.saving.set(false); }
  }

  async submit() {
    if (!this.plan() || this.saving() || !this.access().can_submit || !this.isFormValid()) {
      if (!this.isFormValid()) {
        this.snack.open('Please fill all scores, comments, and the overall comment.', 'Close', { duration: 3500 });
      }
      return;
    }

    const dialogRef = this.dialog.open(ConfirmComponent, {
      data: {
        title: 'Submit +1 Scoring',
        message: 'Are you sure you want to submit your scores?\nThis will advance to the next review stage.',
        confirmText: 'Submit',
        color: 'primary'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;

    this.saving.set(true);
    try {
      await this.saveDraft();
      const note = `+1 Comment: ${this.overallNote() || 'N/A'}`;
      await this.appr.advanceWorkflow(
        this.appraisalId,
        note,
        { decision: 'submit:plusone', overall_comment_plusone: this.overallNote() }
      );
      this.snack.open(`Submitted successfully!`, 'OK', { duration: 2500 });
      this.router.navigate(['/plusone/reviews']);
    } catch (e: any) {
       this.snack.open(e?.message ?? 'Submit failed.', 'Close', { duration: 4500 });
    } finally { this.saving.set(false); }
  }
}
