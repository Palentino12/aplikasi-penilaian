import { Component, OnInit, inject, signal, computed } from '@angular/core';
import { CommonModule, DecimalPipe } from '@angular/common';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { FormsModule } from '@angular/forms';
import { MatToolbarModule } from '@angular/material/toolbar';
import { MatCardModule } from '@angular/material/card';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { MatDividerModule } from '@angular/material/divider';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';
import { AppraisalService } from '../../../core/appraisal.service';
import { RolesService } from '../../../core/roles.service';
import { AdminService } from '../../admin/admin.service';
import { MatSelectModule } from '@angular/material/select';

@Component({
  selector: 'app-review-form',
  standalone: true,
  imports: [
    CommonModule, RouterLink, FormsModule, DecimalPipe,
    MatToolbarModule, MatCardModule, MatButtonModule, MatIconModule,
    MatProgressBarModule, MatSnackBarModule, MatTooltipModule, MatDividerModule,
    MatFormFieldModule, MatInputModule, MatDialogModule, MatSelectModule
  ],
  templateUrl: './review-form.component.html',
  styleUrls: ['./review-form.component.scss']
})
export class ReviewFormComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private router = inject(Router);
  private snack = inject(MatSnackBar);
  private apprService = inject(AppraisalService);
  private rolesService = inject(RolesService);
  private adminService = inject(AdminService);
  private dialog = inject(MatDialog);

  appraisalId = signal<number>(0);
  loading = signal(true);
  saving = signal(false);
  error = signal('');
  isPeriodOpen = true;

  pageTitle = signal('Review Appraisal');
  currentStage = signal<string | null>(null);

  // Update definisi signal access
  access = signal<{can_view:boolean; can_edit:boolean; can_submit:boolean; can_calibrate:boolean}>({
    can_view:false, can_edit:false, can_submit:false, can_calibrate:false
  });

  note = signal('');

  plan = signal<any | null>(null);
  displayTotalScore = signal<number>(0);

  scoreOptions = [
    { val: 1, label: '1 - Buruk',       desc: 'Tidak sesuai prosedur/waktu, tidak ada inisiatif.' },
    { val: 2, label: '2 - Kurang',      desc: 'Kadang gagal tepat waktu/sesuai harapan, kurang tanggung jawab.' },
    { val: 3, label: '3 - Cukup',       desc: 'Sesuai target, waktu & prosedur. Berinisiatif jika berhalangan.' },
    { val: 4, label: '4 - Baik',        desc: 'Melebihi harapan, lebih cepat, mengusulkan perbaikan.' },
    { val: 5, label: '5 - Sangat Baik', desc: 'Jauh melebihi harapan, sangat cepat, inovatif & solutif.' }
  ];

  async ngOnInit() {
    const id = Number(this.route.snapshot.paramMap.get('appraisalId') || 0);
    if (id <= 0) {
      this.error.set('Invalid Appraisal ID.');
      this.loading.set(false);
      return;
    }
    this.appraisalId.set(id);
    await this.load();
  }

  async load() {
    this.loading.set(true);
    this.error.set('');
    try {
      const stage = await this.apprService.getCurrentStage(this.appraisalId());
      const accessData = await this.apprService.getStageAccess(this.appraisalId(), stage || undefined);
      this.currentStage.set(stage);

      // Set access dengan data dari service
      this.access.set({
        can_view: accessData.can_view,
        can_edit: accessData.can_edit,
        can_submit: accessData.can_submit,
        can_calibrate: accessData.can_calibrate
      });

      if (!accessData.can_view) {
        throw new Error('You do not have permission to view this appraisal.');
      }

      const data = await this.adminService.hierarchyGetPlan(this.appraisalId());
      this.plan.set(data);

      this.recalculateTotal();

      // Set Judul Halaman
      const roles = await this.rolesService.myRoles();
      if (roles.includes('admin') && (stage === 'review_final' || stage === 'COMPLETED')) this.pageTitle.set('Final Review');
      else if (roles.includes('cLevel')) this.pageTitle.set('Directorate Review');
      else if (roles.includes('groupHead')) this.pageTitle.set('Group Review');
      else if (roles.includes('deptHead')) this.pageTitle.set('Department Review');
    } catch (e: any) {
      this.error.set(e.message || 'Failed to load review data.');
    } finally {
      this.loading.set(false);
    }
  }

  private calculateItemScore(item: any): number {
    if (item.score_superior_plus_1 != null && item.score_superior_plus_1 !== '') return Number(item.score_superior_plus_1);
    if (item.score_superior != null) return Number(item.score_superior);
    if (item.score_self != null) return Number(item.score_self);
    return 0;
  }

  private recalculateTotal() {
    const p = this.plan();
    if (!p) {
      this.displayTotalScore.set(0);
      return;
    }
    let total = 0;
    for (const aspect of p.aspects) {
      for (const item of aspect.items) {
        const weight = Number(item.weight || 0);
        const score = this.calculateItemScore(item);
        total += (score * weight);
      }
    }
    this.displayTotalScore.set(total / 100);
  }

  onScoreChange(item: any) {
    if (item.score_superior_plus_1 !== null && item.score_superior_plus_1 !== '') {
       let v = Number(item.score_superior_plus_1);
       if (Number.isNaN(v)) v = 0;
       if (v < 0) v = 0;
       if (v > 5) v = 5;
       item.score_superior_plus_1 = v;
    }
    this.recalculateTotal();
  }

  async saveCalibration() {
    if (!this.access().can_calibrate) return;
    const p = this.plan();
    try {
      this.saving.set(true);
      await this.adminService.updateCalibration(
        this.appraisalId(),
        p.calibrated_score,
        p.calibrated_note
      );
      this.snack.open('Calibration saved', 'OK', {duration: 1500});
    } catch(e) {
      this.snack.open('Error saving calibration', 'Close');
    } finally {
      this.saving.set(false);
    }
  }

  async saveDraft() {
    if (!this.plan() || this.saving() || !this.access().can_edit) return;
    this.saving.set(true);
    try {
      const promises: Promise<void>[] = [];

      for (const a of this.plan()!.aspects) {
        for (const it of a.items) {
          let rawId: string | null = null;
          if (it.source === 'custom') {
            rawId = it.dynamic_id || null;
          } else {
            rawId = it.subaspect_id || null;
          }

          if (!rawId) {
            console.warn('Item skipped (missing ID):', it.name);
            continue;
          }

          const scoreToSave = (it.score_superior_plus_1 === null || it.score_superior_plus_1 as any === '') ? null : Number(it.score_superior_plus_1);

          const target = {
            source: it.source as 'fixed' | 'custom',
            id: rawId
          };

          promises.push(this.adminService.setPlusOneResponse(
            this.appraisalId(),
            target,
            scoreToSave,
            it.comment_superior_plus_1 || ''
          ));
        }
      }
      if (this.plan()?.overall_comment_plusone !== undefined) {
          promises.push(this.adminService.savePlusOneOverallComment(
             this.appraisalId(), this.plan()!.overall_comment_plusone!
          ));
      }

      await Promise.all(promises);
      this.snack.open('Draft saved successfully.', 'OK', { duration: 2200 });

    } catch (e: any) {
      console.error(e);
      this.snack.open(`Error saving: ${e.message}`, 'Close');
    } finally {
      this.saving.set(false);
    }
  }

  async onApprove() {
    if (!this.access().can_submit || this.saving()) return;
    const ref = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Approve Appraisal',
        message: 'Are you sure you want to approve and advance this appraisal?',
        confirmText: 'Approve', color: 'primary'
      }
    });
    if (!await ref.afterClosed().toPromise()) return;

    this.saving.set(true);
    try {
      if (this.access().can_edit) await this.saveDraft();
      if (this.access().can_calibrate) await this.saveCalibration();

      const note = this.note() || 'Approved';
      await this.apprService.advanceWorkflow(this.appraisalId(), note, { decision: 'approve' });

      this.snack.open('Appraisal Approved!', 'OK', { duration: 3000 });
      this.router.navigate(['/review/list']);
    } catch (e: any) {
      this.snack.open(e.message || 'Failed to approve', 'Close');
    } finally {
      this.saving.set(false);
    }
  }

  async onReturn() {
    if (!this.access().can_submit || this.saving()) return;
    const note = this.note().trim();
    if (!note) {
      this.snack.open('A note is required to return an appraisal.', 'Close');
      return;
    }
    const ref = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Return for Revision',
        message: `Are you sure you want to return this appraisal?\n\nNote: ${note}`,
        confirmText: 'Return',
        color: 'warn'
      }
    });
    const confirmed = await ref.afterClosed().toPromise();
    if (!confirmed) return;

    this.saving.set(true);
    try {
      if (this.access().can_edit) {
        await this.saveDraft();
      }
      await this.apprService.advanceWorkflow(this.appraisalId(), note, { decision: 'request_changes' });

      this.snack.open('Appraisal Returned.', 'OK', { duration: 3000 });
      this.router.navigate(['/review/list']);
    } catch (e: any) {
      this.snack.open(e.message || 'Failed to return', 'Close');
    } finally {
      this.saving.set(false);
    }
  }
}
