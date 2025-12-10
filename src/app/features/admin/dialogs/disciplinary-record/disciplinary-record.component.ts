import { Component, inject, signal, computed } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, Validators, FormControl } from '@angular/forms';
import { MAT_DIALOG_DATA, MatDialogRef, MatDialogModule } from '@angular/material/dialog';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatIconModule } from '@angular/material/icon';
import { MatSelectModule } from '@angular/material/select';
import { toSignal } from '@angular/core/rxjs-interop';
import { startWith } from 'rxjs/operators';

export interface DisciplinaryRecordPayload {
  record_id?: string;
  employee_id: number;
  appraisal_id: number;
  absence_days: number;
  sick_days: number;
  warning_1: boolean;
  warning_2: boolean;
  warning_3: boolean;
  blockade: boolean;
}

export interface DisciplinaryDialogResult {
  action: 'draft' | 'submit';
  payload: DisciplinaryRecordPayload;
}

type UserOption = { employee_id: number; name: string | null; email: string };
type AppraisalOption = { appraisal_id: number; employee_name: string; period_label: string; employee_id: number };

export interface DisciplinaryDialogData {
  allUsers: UserOption[];
  allAppraisals: AppraisalOption[];
  record: Partial<DisciplinaryRecordPayload>;
}

@Component({
  standalone: true,
  selector: 'app-disciplinary-record',
  imports: [
    CommonModule, ReactiveFormsModule, MatDialogModule, MatButtonModule,
    MatFormFieldModule, MatInputModule, MatCheckboxModule, MatProgressBarModule,
    MatIconModule, MatSelectModule
  ],
  templateUrl: './disciplinary-record.component.html',
  styles: [`
    .form-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 12px 16px; }
    .checkbox-grid { grid-column: 1 / -1; display: flex; flex-wrap: wrap; gap: 16px; padding-top: 8px; }

    /* Style khusus agar search input terlihat sticky dan rapi */
    .search-option-container {
      position: sticky;
      top: 0;
      z-index: 100;
      background: white;
      padding: 0 !important;
      border-bottom: 1px solid #eee;
    }
    .search-option-container:hover {
      background: white !important;
    }

    .select-search-input {
      width: 100%;
      height: 48px;
      padding: 0 16px;
      box-sizing: border-box;
      border: none;
      outline: none;
    }
  `]
})
export class DisciplinaryRecordComponent {
  private fb = inject(FormBuilder);
  private ref = inject(MatDialogRef<DisciplinaryRecordComponent, DisciplinaryDialogResult>);
  public data: DisciplinaryDialogData = inject(MAT_DIALOG_DATA);

  saving = signal(false);

  form = this.fb.group({
    employee_id: [this.data.record.employee_id, Validators.required],
    appraisal_id: [this.data.record.appraisal_id, Validators.required],
    absence_days: [this.data.record.absence_days ?? 0, [Validators.required, Validators.min(0)]],
    sick_days: [this.data.record.sick_days ?? 0, [Validators.required, Validators.min(0)]],
    warning_1: [this.data.record.warning_1 ?? false],
    warning_2: [this.data.record.warning_2 ?? false],
    warning_3: [this.data.record.warning_3 ?? false],
    blockade: [this.data.record.blockade ?? false],
  });

  // Kontrol Search
  userSearchCtrl = new FormControl('');
  appraisalSearchCtrl = new FormControl('');

  // Signal untuk search value (reaktif)
  userQuery = toSignal(this.userSearchCtrl.valueChanges.pipe(startWith('')), { initialValue: '' });
  appraisalQuery = toSignal(this.appraisalSearchCtrl.valueChanges.pipe(startWith('')), { initialValue: '' });

  // Signal ID employee yang dipilih (untuk memfilter dropdown appraisal)
  selectedEmpId = toSignal(
    this.form.controls.employee_id.valueChanges.pipe(startWith(this.data.record.employee_id)),
    { initialValue: this.data.record.employee_id }
  );

  // Filter User List
  filteredUsers = computed(() => {
    const q = (this.userQuery() || '').toLowerCase();
    const users = this.data.allUsers || [];

    if (!q) return users;
    return users.filter(u =>
      (u.name || '').toLowerCase().includes(q) ||
      (u.email || '').toLowerCase().includes(q)
    );
  });

  // Filter Appraisal List (Hanya milik employee terpilih + search text)
  filteredAppraisals = computed(() => {
    const empId = Number(this.selectedEmpId());
    const q = (this.appraisalQuery() || '').toLowerCase();

    if (!empId) return []; // Belum pilih employee

    // Ambil appraisal milik user ini
    let list = this.data.allAppraisals.filter(a => a.employee_id === empId);

    // Filter text search
    if (q) {
      list = list.filter(a => (a.period_label || '').toLowerCase().includes(q));
    }
    return list;
  });

  onEmployeeSelect(empId: number) {
    // Reset pilihan appraisal saat employee berubah
    this.form.controls.appraisal_id.setValue(null);
    this.appraisalSearchCtrl.setValue('');
  }

  save(action: 'draft' | 'submit') {
    if (this.form.invalid) return;

    const raw = this.form.getRawValue();

    const payload: DisciplinaryRecordPayload = {
      record_id: this.data.record.record_id,
      employee_id: Number(raw.employee_id),
      appraisal_id: Number(raw.appraisal_id),
      absence_days: Number(raw.absence_days),
      sick_days: Number(raw.sick_days),
      warning_1: !!raw.warning_1,
      warning_2: !!raw.warning_2,
      warning_3: !!raw.warning_3,
      blockade: !!raw.blockade
    };

    this.ref.close({ action, payload });
  }

  close() { this.ref.close(); }
}
