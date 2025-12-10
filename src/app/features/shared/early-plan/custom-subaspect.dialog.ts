import { CommonModule } from '@angular/common';
import { Component, Inject } from '@angular/core';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatTooltipModule } from '@angular/material/tooltip';
import { MatDividerModule } from '@angular/material/divider';

export interface CustomSubData {
  mode: 'create' | 'edit';
  aspectName: string;
  fixedWeight?: number | null;
  value?: { name: string; description?: string | null; weight?: number | null };
  cap?: number;
  remaining?: number;
  itemMaxWeight?: number;
}

export interface CustomSubResult {
  name: string;
  description: string | null;
  weight: number | null;
}

@Component({
  standalone: true,
  selector: 'app-custom-subaspect-dialog',
  imports: [
    CommonModule,
    ReactiveFormsModule,
    MatDialogModule,
    MatFormFieldModule,
    MatInputModule,
    MatButtonModule,
    MatIconModule,
    MatTooltipModule,
    MatDividerModule,
  ],
  template: `
    <h2 mat-dialog-title>
      {{ data.mode === 'edit' ? 'Edit Sub Aspect' : 'Add Sub Aspect' }}
    </h2>

    <div mat-dialog-content [formGroup]="form" class="dlg-body">
      <div class="meta">Aspect: <b>{{ data.aspectName }}</b></div>

      <mat-form-field appearance="outline" class="w-100">
        <mat-label>Sub Aspect Name</mat-label>
        <input matInput formControlName="name" autocomplete="off" />
        <mat-error *ngIf="form.get('name')?.hasError('required')">
          Name is required
        </mat-error>
        <mat-error *ngIf="form.get('name')?.hasError('maxlength')">
          Max 200 characters
        </mat-error>
      </mat-form-field>

      <mat-form-field appearance="outline" class="w-100">
        <mat-label>Description</mat-label>
        <textarea matInput formControlName="description" rows="4"></textarea>
        <mat-hint align="start">Optional</mat-hint>
      </mat-form-field>

      <mat-divider class="my-8"></mat-divider>

      <ng-container *ngIf="isFixedWeight; else editableWeight">
        <div class="fixed-weight">
          <div class="label">Weight (%)</div>
          <div class="value">{{ fixedWeight! | number:'1.0-2' }}</div>
          <div class="note">fixed by admin</div>
        </div>
      </ng-container>

      <ng-template #editableWeight>
        <mat-form-field appearance="outline" class="w-40">
          <mat-label>Weight (%)</mat-label>
          <input
            matInput
            type="number"
            formControlName="weight"
            [attr.min]="1"
            [attr.max]="weightMax"
          />
          <mat-error *ngIf="form.get('weight')?.hasError('required')">
            Weight is required
          </mat-error>
          <mat-error *ngIf="form.get('weight')?.hasError('min')">
            Must be greater than 0
          </mat-error>
          <mat-error *ngIf="form.get('weight')?.hasError('max')">
            Must be ≤ {{ weightMax }}%
          </mat-error>
          <mat-hint *ngIf="showLimits" align="start">
            Remaining: <b>{{ safeRemaining }}%</b>
            <span *ngIf="data.cap != null"> • Cap: <b>{{ data.cap }}%</b></span>
          </mat-hint>
        </mat-form-field>
      </ng-template>
    </div>

    <div mat-dialog-actions align="end">
      <button mat-button (click)="onCancel()">Cancel</button>
      <button
        mat-raised-button
        color="primary"
        (click)="onSubmit()"
        [disabled]="form.invalid"
      >
        {{ data.mode === 'edit' ? 'Save' : 'Add Sub Aspect' }}
      </button>
    </div>
  `,
  styles: [`
    .dlg-body { display: flex; flex-direction: column; gap: 12px; }
    .meta { color: #666; font-size: 12px; }
    .w-100 { width: 100%; }
    .w-40 { width: 240px; max-width: 100%; }
    .my-8 { margin: 8px 0; }
    .fixed-weight { display: grid; grid-template-columns: 120px auto; row-gap: 4px; align-items: center; }
    .fixed-weight .label { color: rgba(0,0,0,0.6); }
    .fixed-weight .value { font-weight: 600; }
    .fixed-weight .note { grid-column: 1 / -1; font-size: 12px; color: rgba(0,0,0,0.6); }
  `],
})
export class CustomSubAspectDialogComponent {
  form: FormGroup;

  readonly isFixedWeight: boolean;
  readonly fixedWeight: number | null;
  readonly weightMax: number;

  get safeRemaining(): number {
    const r = Number(this.data.remaining ?? this.weightMax ?? 0);
    return r < 0 ? 0 : r;
    }

  get showLimits(): boolean {
    return this.data.remaining != null || this.data.cap != null;
  }

  constructor(
    private fb: FormBuilder,
    private dialogRef: MatDialogRef<CustomSubAspectDialogComponent, CustomSubResult>,
    @Inject(MAT_DIALOG_DATA) public data: CustomSubData
  ) {
    this.isFixedWeight = this.data.fixedWeight !== undefined && this.data.fixedWeight !== null;
    this.fixedWeight   = this.isFixedWeight ? Number(this.data.fixedWeight) : null;

    const cap       = (this.data.cap == null ? 100 : Number(this.data.cap));
    const remaining = (this.data.remaining == null ? cap : Number(this.data.remaining));
    //Gunakan itemMaxWeight jika ada, jika tidak, baru gunakan 'remaining'
    this.weightMax  = Math.max(0, Math.min(Number(this.data.itemMaxWeight ?? remaining), cap, 100));
    const initialName  = (this.data.value?.name ?? '').toString();
    const initialDesc  = (this.data.value?.description ?? null) as (string | null);
    const initialW     = this.isFixedWeight ? null : (this.data.value?.weight ?? Math.min(this.weightMax, 100));

    this.form = this.fb.group({
      name: [initialName, [Validators.required, Validators.maxLength(200)]],
      description: [initialDesc],
      weight: [
        initialW,
        this.isFixedWeight ? [] : [Validators.required, Validators.min(1), Validators.max(this.weightMax)]
      ],
    });
  }

  onCancel() { this.dialogRef.close(); }

  onSubmit() {
    if (this.form.invalid) return;
    const v = this.form.value;
    const payload: CustomSubResult = {
      name: (v['name'] ?? '').toString().trim(),
      description: (v['description'] ?? null) as (string | null),
      weight: this.isFixedWeight ? this.fixedWeight : Number(v['weight'] ?? 0),
    };
    this.dialogRef.close(payload);
  }
}
