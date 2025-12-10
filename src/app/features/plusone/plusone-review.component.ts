// src/app/features/plusone/plusone-review.component.ts
import { CommonModule, DatePipe } from '@angular/common';
import { Component, OnInit, inject, signal, computed } from '@angular/core';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { MatToolbarModule } from '@angular/material/toolbar';
import { MatCardModule } from '@angular/material/card';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { MatDividerModule } from '@angular/material/divider';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { FormsModule } from '@angular/forms';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatChipsModule } from '@angular/material/chips';
import { AdminService, ReviewPlan, ReviewAspect } from '../admin/admin.service';
import { AppraisalService } from '../../core/appraisal.service';

@Component({
  standalone: true,
  selector: 'app-plusone-review',
  templateUrl: './plusone-review.component.html',
  styleUrls: ['./plusone-review.component.scss'],
  imports: [
    CommonModule, RouterLink, FormsModule, DatePipe, MatDialogModule,
    MatToolbarModule, MatCardModule, MatButtonModule, MatIconModule,
    MatProgressBarModule, MatSnackBarModule, MatTooltipModule, MatDividerModule, MatDialogModule,
    MatFormFieldModule, MatInputModule, MatChipsModule
  ],
})
export class PlusoneReviewComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private api   = inject(AdminService);
  private snack = inject(MatSnackBar);
  private appr  = inject(AppraisalService);

  appraisalId = signal<number>(0);
  loading = signal<boolean>(false);
  error   = signal<string>('');
  plan    = signal<ReviewPlan | null>(null);
  access  = signal<{can_view:boolean; can_edit:boolean; can_submit:boolean}>({can_view:false,can_edit:false,can_submit:false});

  note = signal<string>('');

  private isEditable(a: ReviewAspect): boolean {
    return !!(a.editable_staff || a.editable_nonstaff);
  }

  aspectsToReview = computed(() => {
    const allAspects = this.plan()?.aspects ?? [];
    return allAspects.filter(aspect =>
      this.isEditable(aspect) || aspect.items.some(item => item.source === 'custom')
    );
  });

  ngOnInit(): void {
    const id = Number(this.route.snapshot.paramMap.get('appraisalId') || 0);
    if (id > 0) {
      this.appraisalId.set(id);
      this.load();
    } else {
      this.error.set('Invalid Appraisal ID provided in URL.');
    }
  }

  async load() {
    try {
      this.loading.set(true);
      this.error.set('');
      const [p, accessData] = await Promise.all([
        this.api.plusOneGetPlan(this.appraisalId()),
        this.appr.getStageAccess(this.appraisalId())
      ]);

      if (!p) throw new Error('Review plan could not be loaded.');
      this.plan.set(p);
      this.access.set(accessData);
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to load plan.');
    } finally {
      this.loading.set(false);
    }
  }

  usedOf = (a: ReviewAspect) => (a.items ?? []).reduce((s, it) => s + (Number(it.weight) || 0), 0);
  remainingOf = (a: ReviewAspect) => Math.max(0, (a.aspect_weight) - this.usedOf(a));

  async onApprove() {
    if (!this.access().can_submit) {
      this.snack.open('You do not have permission to submit.', 'Close');
      return;
    }
    if (!confirm('Approve this Early Plan?')) return;

    try {
      this.loading.set(true);
      await this.appr.advanceWorkflow(
        this.appraisalId(),
        `+1 Approved: ${this.note() || 'OK'}`,
        { decision: 'approve' }
      );
      this.snack.open('Plan approved successfully!', 'OK', { duration: 3000 });
      await this.load();
    } catch (e: any) {
      this.snack.open(e?.message || 'Approve failed', 'Close', { panelClass: ['snack-error'] });
    } finally {
      this.loading.set(false);
    }
  }

  async onRequestChanges() {
    if (!this.access().can_submit) {
      this.snack.open('You do not have permission to submit.', 'Close');
      return;
    }
    const c = (this.note() || '').trim();
    if (!c) {
      this.snack.open('Please provide a reason in the notes.', 'Close');
      return;
    }
    if (!confirm('Send this plan back for changes?')) return;

    try {
      this.loading.set(true);
      await this.appr.advanceWorkflow(
        this.appraisalId(),
        `+1 Request Changes: ${c}`,
        { decision: 'request_changes' }
      );
      this.snack.open('Sent back for revision.', 'OK', { duration: 3000 });
      this.note.set('');
      await this.load();
    } catch (e: any) {
      this.snack.open(e?.message || 'Action failed', 'Close', { panelClass: ['snack-error'] });
    } finally {
      this.loading.set(false);
    }
  }

  title = computed(() => this.plan()?.period?.label || 'Review');
  badge = computed(() => this.plan()?.status || 'loading');
}
