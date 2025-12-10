import { Component, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatTableModule } from '@angular/material/table';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { ConfirmComponent } from '../../../../shared/dialogs/confirm/confirm.component';

import { DynConfigService, BindingRow, StageRow } from '../dyn-config.service';
import { AdminService, PeriodRow } from '../../../admin/admin.service';

@Component({
  standalone: true,
  selector: 'app-binding-list',
  imports: [
    CommonModule, FormsModule, MatCardModule, MatFormFieldModule, MatInputModule,
    MatSelectModule, MatButtonModule, MatIconModule, MatTableModule,
    MatProgressBarModule, MatSnackBarModule, MatTooltipModule,
    MatDialogModule
  ],
  templateUrl: './binding-list.component.html',
  styleUrls: ['./binding-list.component.scss']
})
export class BindingListComponent {
  private svc = inject(DynConfigService);
  private adminSvc = inject(AdminService);
  private snack = inject(MatSnackBar);
  private dialog = inject(MatDialog);

  loading = signal(false);
  rows = signal<BindingRow[]>([]);
  stages = signal<StageRow[]>([]);
  periods = signal<PeriodRow[]>([]);

  edit: BindingRow = { period_id:'', first_stage:'' };
  isEditMode = signal(false);

  displayedColumns: string[] = ['period', 'stage', 'actions'];

  async ngOnInit(){
    this.loading.set(true);
    try {
      const [bindings, stages, periods] = await Promise.all([
        this.svc.listBinding(),
        this.svc.listStages(),
        this.adminSvc.listPeriods()
      ]);
      this.rows.set(bindings);
      this.stages.set(stages.sort((a: StageRow, b: StageRow) => a.stage_code.localeCompare(b.stage_code)));
      this.periods.set(periods.sort((a: PeriodRow, b: PeriodRow) => b.year - a.year || a.name.localeCompare(b.name)));
    } catch (e: any) {
      this.snack.open(`Error loading data: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  getPeriodName(periodId: string): string {
    const p = this.periods().find(p => p.period_id === periodId);
    return p ? `${p.year} - ${p.name}` : periodId;
  }

  async reload(){
    this.loading.set(true);
    try {
      this.rows.set(await this.svc.listBinding());
    } catch (e: any) {
      this.snack.open(`Error loading bindings: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  pick(b: BindingRow){
    this.edit = { ...b };
    this.isEditMode.set(true);
  }

  clearForm() {
    this.edit = { period_id:'', first_stage:'' };
    this.isEditMode.set(false);
  }

  async save(){
    if (!this.edit.period_id || !this.edit.first_stage) {
      this.snack.open('Period and First Stage are required.', 'Close');
      return;
    }
    this.loading.set(true);
    try {
      await this.svc.upsertBinding(this.edit);
      this.snack.open('Binding saved.', 'OK', { duration: 2000 });
      this.clearForm();
      await this.reload();
    } catch (e: any) {
      this.snack.open(`Error saving binding: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async del(period_id: string){
    const periodName = this.getPeriodName(period_id);
    const dialogRef = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Delete Binding',
        message: `Are you sure you want to delete the workflow binding for period "${periodName}"?`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;
    this.loading.set(true);
    try {
      await this.svc.delBinding(period_id);
      this.snack.open('Binding deleted.', 'OK', { duration: 2000 });
      await this.reload();
      if (this.edit.period_id === period_id) {
          this.clearForm();
      }
    } catch (e: any) {
      this.snack.open(`Error deleting binding: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }
}
