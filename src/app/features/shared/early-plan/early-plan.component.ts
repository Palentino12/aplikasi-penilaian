import { Component, OnInit, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute } from '@angular/router';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { AdminService, EarlyPlanAspect, EarlyPlanItem } from '../../admin/admin.service';
import { CustomSubAspectDialogComponent, CustomSubData, CustomSubResult } from './custom-subaspect.dialog';
import { AppraisalService } from '../../../core/appraisal.service';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';

@Component({
  standalone: true,
  selector: 'app-early-plan',
  templateUrl: './early-plan.component.html',
  styleUrls: ['./early-plan.component.scss'],
  imports: [
    CommonModule, FormsModule, MatCardModule, MatButtonModule, MatIconModule,
    MatDialogModule, MatSnackBarModule, MatProgressBarModule, MatTooltipModule,
  ],
})
export class EarlyPlanComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private api = inject(AdminService);
  private dialog = inject(MatDialog);
  private snack = inject(MatSnackBar);
  private appraisal = inject(AppraisalService);

  locked = signal<boolean>(false);
  appraisalId = signal<number>(0);
  loading = signal<boolean>(false);
  error = signal<string>('');
  aspects = signal<EarlyPlanAspect[]>([]);
  reviewNote = signal<string | null>(null);
  access  = signal<{can_view:boolean; can_edit:boolean; can_submit:boolean}>({can_view:false,can_edit:false,can_submit:false});
  stage = signal<string | null>(null);

  async ngOnInit() {
    const id = Number(this.route.snapshot.paramMap.get('appraisalId') || 0);
    this.appraisalId.set(id);
    await this.load();
  }

  async load() {
    try {
      this.loading.set(true);
      this.error.set('');

      const currentStage = await this.appraisal.currentOrFirstStage(this.appraisalId());
      this.stage.set(currentStage);

      const [planData, accessData] = await Promise.all([
        this.api.getEarlyPlan(this.appraisalId()),
        this.appraisal.getStageAccess(this.appraisalId(), currentStage) // <-- Gunakan stage
      ]);

      this.aspects.set(planData.aspects);
      // Ambil status akses dari workflow
      this.access.set(accessData);

      // Kunci form jika tidak bisa edit, atau jika status dari data lama 'submitted'/'approved'
      this.locked.set(!accessData.can_edit);

      if (planData.plan_status === 'returned') {
        this.reviewNote.set(planData.plan_review_note);
      } else {
        this.reviewNote.set(null);
      }
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to load plan.');
    } finally {
      this.loading.set(false);
    }
  }

  async onAdd(a: EarlyPlanAspect) {
    const cap = this.capOf(a);
    const used = this.sumUsed(a);
    const remainingCreate = Math.max(0, cap - used);

    const globalRemaining = remainingCreate;
    const itemMaxWeight = remainingCreate;

    const ref = this.dialog.open(CustomSubAspectDialogComponent, {
      width: '560px',
      disableClose: true,
      data: <CustomSubData>{
        mode: 'create',
        aspectName: a.name,
        value: { name: '', description: '', weight: remainingCreate > 0 ? 1 : 0 },
        remaining: remainingCreate,
        globalRemaining: globalRemaining,
        itemMaxWeight: itemMaxWeight
      },
    });

    const res = await ref.afterClosed().toPromise() as CustomSubResult | undefined;
    if (!res) return;

    const w = Number(res.weight);
    if (!res.name.trim()) {
        this.snack.open('Name is required', 'Close');
        return;
    }
    if (!Number.isFinite(w) || w <= 0) {
        this.snack.open('Weight must be > 0', 'Close');
        return;
    }
   if (w > itemMaxWeight) { // Validasi thd itemMaxWeight
        this.snack.open(`Weight exceeds remaining capacity (${itemMaxWeight}%)`, 'Close');
        return;
    }

    try {
      this.loading.set(true);
      const row = await this.api.addStaffCustom(
        this.appraisalId(), a.aspect_id, res.name, res.description || null, w
      );
      this.aspects.update(aspects =>
        aspects.map(x =>
          x.aspect_id !== a.aspect_id
            ? x
            : { ...x, items: [...(x.items ?? []), row] }
        )
      );
      this.snack.open('Sub-aspect added', 'OK', { duration: 2000 });
    } catch (e: any) {
      this.snack.open(e?.message || 'Add failed', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async onEdit(a: EarlyPlanAspect, it: EarlyPlanItem) {
    const cap = this.capOf(a);
    const used = this.sumUsed(a);

    const globalRemaining = Math.max(0, cap - used);
    const itemMaxWeight = Math.max(0, cap - (used - (Number(it.weight) || 0)));


    const ref = this.dialog.open(CustomSubAspectDialogComponent, {
      width: '560px',
      disableClose: true,
      data: <CustomSubData>{
        mode: 'edit',
        aspectName: a.name,
        value: { name: it.name, description: it.description ?? '', weight: it.weight },
        cap,
        remaining: globalRemaining,
        itemMaxWeight: itemMaxWeight
      },
    });

    const res = await ref.afterClosed().toPromise() as CustomSubResult | undefined;
    if (!res) return;

    const w = Number(res.weight);
    if (!res.name.trim()) {
      this.snack.open('Name is required', 'Close');
      return;
    }
    if (!Number.isFinite(w) || w <= 0) {
      this.snack.open('Weight must be > 0', 'Close');
      return;
    }
    if (w > itemMaxWeight) { // Validasi thd itemMaxWeight
      this.snack.open(`Weight exceeds remaining capacity (${itemMaxWeight}%)`, 'Close');
      return;
    }

    try {
      this.loading.set(true);
      await this.api.updateStaffCustom(
        this.appraisalId(),
        a.aspect_id,
        (it.name || '').trim(),
        (res.name || '').trim(),
        res.description ?? null,
        w
      );
      await this.load();
      this.snack.open('Updated successfully', 'OK', { duration: 2000 });
    } catch (e: any) {
      this.snack.open(e?.message || 'Update failed', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async onDelete(a: EarlyPlanAspect, it: EarlyPlanItem) {
    const ref = this.dialog.open(ConfirmComponent, {
      data: {
        title: 'Delete Sub-Aspect',
        message: `Are you sure you want to delete "${it.name}"?`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });
    const confirmed = await ref.afterClosed().toPromise();
    if (!confirmed) return;
    try {
      this.loading.set(true);
      await this.api.deleteStaffCustom(this.appraisalId(), a.aspect_id, it.name);
      await this.load();
      this.snack.open('Deleted', 'OK', { duration: 2000 });
    } catch (e: any) {
      this.snack.open(e?.message || 'Delete failed', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  onSaveDraft() {
    this.snack.open('Saved as draft', 'OK', { duration: 1500 });
  }

  async onSubmit() {
    if (this.stage() !== 'plan_draft' || !this.access().can_submit) {
        // Jika stage bukan plan_draft, jangan lakukan apa-apa
        // Ini mencegah submit ganda
        return;
    }
    const ref = this.dialog.open(ConfirmComponent, {
      data: {
        title: 'Submit Plan',
        message: 'Are you sure you want to submit this plan for review?\nThis action cannot be undone.',
        confirmText: 'Submit',
        color: 'primary'
      }
    });
    const confirmed = await ref.afterClosed().toPromise();
    if (!confirmed) return;
    this.loading.set(true);
    try {
      const validation = await this.api.validateCustomWeights(this.appraisalId());
      if (!validation.ok) {
        const issues = validation.issues.map((i: any) => `${i.aspect_name} (expected ${i.expected}%, used ${i.actual}%)`).join('; ');
        throw new Error(`Total weight mismatch. Details: ${issues}`);
      }
      //  Menggunakan advanceWorkflow
      await this.appraisal.advanceWorkflow(
        this.appraisalId(),
        'Employee submitted plan',
        { decision: 'submit' }
      );
      this.locked.set(true); // Kunci UI secara manual setelah submit
      this.snack.open('Plan submitted successfully for review!', 'OK', { duration: 3000 });
      await this.load(); // Muat ulang untuk status terbaru

    } catch (e: any) {
      this.snack.open(e?.message || 'Submit failed', 'Close', { duration: 5000, panelClass: 'snack-error' });
    } finally {
      this.loading.set(false);
    }
  }

  isEditableAspect = (a: EarlyPlanAspect): boolean => true;
  sumUsed = (a: EarlyPlanAspect): number => (a.items ?? []).reduce((s, it) => s + (Number(it.weight) || 0), 0);
  capOf = (a: EarlyPlanAspect): number => a.aspect_weight ?? 100;
  remainingOf = (a: EarlyPlanAspect): number => Math.max(0, this.capOf(a) - this.sumUsed(a));
  isLocked = (): boolean => this.locked();
}
