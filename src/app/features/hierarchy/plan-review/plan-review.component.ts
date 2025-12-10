import { Component, OnInit, inject, signal, computed } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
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
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatChipsModule } from '@angular/material/chips';

import { AdminService, ReviewPlan, ReviewAspect } from '../../admin/admin.service';
import { AppraisalService } from '../../../core/appraisal.service';
import { RolesService, RoleName } from '../../../core/roles.service';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';

@Component({
  selector: 'app-plan-review',
  standalone: true,
  imports: [
    CommonModule, RouterLink, FormsModule, DatePipe,
    MatToolbarModule, MatCardModule, MatButtonModule, MatIconModule,
    MatProgressBarModule, MatSnackBarModule, MatTooltipModule, MatDividerModule, MatDialogModule,
    MatFormFieldModule, MatInputModule, MatChipsModule
  ],
  templateUrl: '../../plusone/plusone-review.component.html',
  styleUrls: ['../../plusone/plusone-review.component.scss']
})
export class PlanReviewComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private router = inject(Router);
  private api = inject(AdminService);
  private snack = inject(MatSnackBar);
  private appr = inject(AppraisalService);
  private rolesSvc = inject(RolesService);
  private dialog = inject(MatDialog);

  appraisalId = signal<number>(0);
  loading = signal<boolean>(false);
  error = signal<string>('');
  plan = signal<ReviewPlan | null>(null);

  access = signal<{ can_view: boolean; can_edit: boolean; can_submit: boolean }>({
    can_view: false, can_edit: false, can_submit: false
  });

  note = signal<string>('');
  private myRoles = signal<RoleName[]>([]);
  pageTitle = signal('Plan Review');
  reviewNote = signal<string | null>(null);

  private isEditable(a: ReviewAspect): boolean {
    return !!(a.editable_staff || a.editable_nonstaff);
  }

  aspectsToReview = computed(() => {
    const all = this.plan()?.aspects ?? [];
    return all.filter(a => this.isEditable(a) || a.items.some(it => it.source === 'custom'));
  });

  async ngOnInit() {
    const id = Number(this.route.snapshot.paramMap.get('appraisalId') || 0);
    if (!id) {
      this.error.set('Invalid Appraisal ID.');
      return;
    }
    this.appraisalId.set(id);
    await this.load();
  }

  async load() {
    try {
      this.loading.set(true);
      this.error.set('');

      this.myRoles.set(await this.rolesSvc.myRoles());

      // Pilih sumber data sesuai peran yang aktif
      let planPromise: Promise<ReviewPlan>;
      const roles = this.myRoles();

      if (roles.includes('deptHead') || roles.includes('groupHead')|| roles.includes('cLevel') || roles.includes('admin')) {
        this.pageTitle.set('Hierarchy Plan Review');
        planPromise = this.api.hierarchyGetPlan(this.appraisalId());
      } else if (roles.includes('direct_superior')) {
        this.pageTitle.set('Direct Superior Plan Review');
        planPromise = this.api.directGetPlan(this.appraisalId());
      } else {
        throw new Error('You do not have permission to review this appraisal.');
      }


      const [p, acc] = await Promise.all([
        planPromise,
        this.appr.getStageAccess(this.appraisalId())
      ]);

      if (!p) throw new Error('Review plan could not be loaded.');
      this.plan.set(p);
      this.access.set(acc);

      // jika status "returned", tampilkan review note
      this.reviewNote.set(p.status === 'returned' ? (p as any).plan_review_note ?? null : null);
    } catch (e:any) {
      this.error.set(e?.message || 'Failed to load plan.');
    } finally {
      this.loading.set(false);
    }
  }

  usedOf = (a: ReviewAspect) => (a.items ?? []).reduce((s, it) => s + (Number(it.weight) || 0), 0);
  remainingOf = (a: ReviewAspect) => Math.max(0, a.aspect_weight - this.usedOf(a));
  locked = computed(() => !this.access().can_edit);
  title = computed(() => this.plan()?.period?.label || this.pageTitle());
  badge = computed(() => this.plan()?.status || 'loading');

  async onApprove() {
    if (!this.access().can_submit) {
      this.snack.open('You do not have permission to submit.', 'Close');
      return;
    }
    const ref = this.dialog.open(ConfirmComponent, {
      data: {
        title: 'Approve Plan',
        message: 'Are you sure you want to approve this Early Plan?',
        confirmText: 'Approve',
        color: 'primary'
      }
    });
    const ok = await ref.afterClosed().toPromise();
    if (!ok) return;

    try {
      this.loading.set(true);
      await this.appr.advanceWorkflow(
        this.appraisalId(),
        `Plan Approved: ${this.note() || 'OK'}`,
        { decision: 'approve' }
      );
      this.snack.open('Plan approved successfully!', 'OK', { duration: 3000 });
      this.note.set('');
      await this.load();
      this.router.navigate(['/review/list']); // kembali ke list manager
    } catch (e:any) {
      this.snack.open(e?.message || 'Approve failed', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async onRequestChanges() {
    if (!this.access().can_submit) {
      this.snack.open('You do not have permission to submit.', 'Close');
      return;
    }
    const msg = (this.note() || '').trim();
    if (!msg) {
      this.snack.open('Please provide a reason in the notes.', 'Close');
      return;
    }

    const ref = this.dialog.open(ConfirmComponent, {
      data: {
        title: 'Request Changes',
        message: 'Are you sure you want to send this plan back for changes?',
        confirmText: 'Return',
        color: 'warn'
      }
    });
    const ok = await ref.afterClosed().toPromise();
    if (!ok) return;

    try {
      this.loading.set(true);
      await this.appr.advanceWorkflow(
        this.appraisalId(),
        `Request Changes: ${msg}`,
        { decision: 'request_changes' }
      );
      this.snack.open('Plan sent back to employee for revision.', 'OK', { duration: 3000 });
      this.note.set('');
      await this.load();
      this.router.navigate(['/review/list']);
    } catch (e:any) {
      this.snack.open(e?.message || 'Action failed', 'Close');
    } finally {
      this.loading.set(false);
    }
  }
}
