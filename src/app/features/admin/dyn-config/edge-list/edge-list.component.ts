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
import { DynConfigService, EdgeRow, GuardRow, StageRow } from '../dyn-config.service';

@Component({
  standalone: true,
  selector: 'app-edge-list',
  imports: [
    CommonModule, FormsModule, MatCardModule, MatFormFieldModule, MatInputModule,
    MatSelectModule, MatButtonModule, MatIconModule, MatTableModule,
    MatProgressBarModule, MatSnackBarModule, MatTooltipModule,
    MatDialogModule
  ],
  templateUrl: './edge-list.component.html',
  styleUrls: ['./edge-list.component.scss']
})
export class EdgeListComponent {
  private svc = inject(DynConfigService);
  private snack = inject(MatSnackBar);
  private dialog = inject(MatDialog);

  loading = signal(false);
  rows = signal<EdgeRow[]>([]);
  guards = signal<GuardRow[]>([]);
  stages = signal<StageRow[]>([]);

  edit: EdgeRow = { from_stage:'', to_stage:'', guard_code: null, priority: 10 };
  isEditMode = signal(false);

  displayedColumns: string[] = ['from', 'to', 'guard', 'priority', 'actions'];

  async ngOnInit(){
    this.loading.set(true);
    try {
      const [edges, guards, stages] = await Promise.all([
        this.svc.listEdges(),
        this.svc.listGuards(),
        this.svc.listStages()
      ]);
      this.rows.set(edges);
      this.guards.set(guards);
      this.stages.set(stages.sort((a, b) => a.stage_code.localeCompare(b.stage_code)));
    } catch (e: any) {
      this.snack.open(`Error loading data: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async reload(){
    this.loading.set(true);
    try {
      this.rows.set(await this.svc.listEdges());
    } catch (e: any) {
      this.snack.open(`Error loading edges: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  pick(e: EdgeRow){
    this.edit = { ...e };
    this.isEditMode.set(true);
  }

  clearForm() {
    this.edit = { from_stage:'', to_stage:'', guard_code: null, priority: 10 };
    this.isEditMode.set(false);
  }

  async save(){
    if (!this.edit.from_stage || !this.edit.to_stage) {
      this.snack.open('From Stage and To Stage are required.', 'Close');
      return;
    }
    this.loading.set(true);
    try {
      await this.svc.upsertEdge(this.edit);
      this.snack.open('Edge saved.', 'OK', { duration: 2000 });
      this.clearForm();
      await this.reload();
    } catch (e: any) {
      this.snack.open(`Error saving edge: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async del(e: Pick<EdgeRow,'from_stage'|'to_stage'>){
    const dialogRef = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Delete Edge',
        message: `Delete edge from <code>${e.from_stage}</code> to <code>${e.to_stage}</code>?`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });

    const confirmed = await dialogRef.afterClosed().toPromise();
    if (!confirmed) return;

    this.loading.set(true);
    try {
      await this.svc.delEdge(e);
      this.snack.open('Edge deleted.', 'OK', { duration: 2000 });
      await this.reload();
        if (this.edit.from_stage === e.from_stage && this.edit.to_stage === e.to_stage) {
          this.clearForm();
        }
    } catch (e: any) {
      this.snack.open(`Error deleting edge: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }
}
