import { Component, OnInit, inject, signal, ViewChild, AfterViewInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatTableDataSource, MatTableModule } from '@angular/material/table';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { ConfirmComponent } from '../../../../shared/dialogs/confirm/confirm.component';
import { DynConfigService, StageRow } from '../dyn-config.service';

@Component({
  standalone: true,
  selector: 'app-stage-list',
  imports: [
    CommonModule,
    FormsModule,
    MatCardModule,
    MatFormFieldModule,
    MatInputModule,
    MatCheckboxModule,
    MatButtonModule,
    MatIconModule,
    MatTableModule,
    MatProgressBarModule,
    MatSnackBarModule,
    MatDialogModule,
    ],
  templateUrl: './stage-list.component.html',
  styleUrls: ['./stage-list.component.scss']
})
export class StageListComponent {
  private svc = inject(DynConfigService);
  private snack = inject(MatSnackBar);
  private dialog = inject(MatDialog);

  loading = signal(false);
  rows = signal<StageRow[]>([]);
  edit: StageRow = { stage_code: '', label: '', is_terminal: false };
  isEditMode = signal(false);

  displayedColumns: string[] = ['code', 'label', 'terminal', 'actions'];

  async ngOnInit(){ await this.reload(); }

  async reload(){
    this.loading.set(true);
    try {
        this.rows.set(await this.svc.listStages());
    } catch (e: any) {
        this.snack.open(`Error loading stages: ${e.message}`, 'Close');
    } finally {
        this.loading.set(false);
    }
  }

  pick(s: StageRow){
    this.edit = { ...s };
    this.isEditMode.set(true);
  }

  clearForm() {
    this.edit = { stage_code: '', label: '', is_terminal: false };
    this.isEditMode.set(false);
  }

  async save(){
    if (!this.edit.stage_code || !this.edit.label) {
      this.snack.open('Code and Label are required.', 'Close');
      return;
    }
    this.loading.set(true);
    try {
      await this.svc.upsertStage(this.edit);
      this.snack.open(`Stage ${this.edit.stage_code} saved.`, 'OK', { duration: 2000 });
      await this.reload();
      this.clearForm();
    } catch (error: any) {
        this.snack.open(`Error saving stage: ${error.message}`, 'Close');
    } finally {
        this.loading.set(false);
    }
  }

  async del(code: string){
    const dialogRef = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Delete Stage',
        message: `Are you sure you want to delete stage "<code>${code}</code>"?\nThis might break workflows if the stage is still in use.`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;

    this.loading.set(true);
    try {
        await this.svc.delStage(code);
        this.snack.open(`Stage ${code} deleted.`, 'OK', { duration: 2000 });
        await this.reload();
        if (this.edit.stage_code === code) {
            this.clearForm();
        }
    } catch (error: any) {
        this.snack.open(`Error deleting stage: ${error.message}`, 'Close');
    } finally {
        this.loading.set(false);
    }
  }
}
