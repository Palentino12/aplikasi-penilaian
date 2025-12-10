import { Component, inject, signal, OnInit } from '@angular/core';
import { CommonModule, JsonPipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatDividerModule } from '@angular/material/divider';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';

import { DynConfigService, StageRow } from '../dyn-config.service';
import { StageTesterService, StageAccess } from '../../../../core/stage-tester.service';

@Component({
  standalone: true,
  selector: 'app-stage-tester',
  imports: [
    CommonModule,
    FormsModule,
    JsonPipe,
    MatCardModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatButtonModule,
    MatIconModule,
    MatDividerModule,
    MatSnackBarModule,
  ],
  templateUrl: './stage-tester.component.html',
  styleUrls: ['./stage-tester.component.scss'],
})
export class StageTesterComponent implements OnInit {
  private api = inject(DynConfigService);
  private tester = inject(StageTesterService);
  private snack = inject(MatSnackBar);

  loading = signal(false);
  stages = signal<StageRow[]>([]);

  appraisalId: number | null = null;
  stage: string | null = null;

  result = signal<StageAccess | null>(null);
  nextStageResult: string | null | undefined = undefined;

  async ngOnInit() {
    this.loading.set(true);
    try {
      this.stages.set(await this.api.listStages());
    } catch (e: any) {
      this.snack.open(`Error loading stages: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async check() {
    if (!this.appraisalId) {
      this.snack.open('Appraisal ID is required.', 'Close', { duration: 2500 });
      return;
    }
    this.loading.set(true);
    this.result.set(null);
    try {
      const access = await this.tester.stageAccess(this.appraisalId, this.stage || undefined);
      this.result.set(access);
    } catch (e: any) {
      this.snack.open(`Error checking access: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async preview() {
    if (!this.appraisalId) {
      this.snack.open('Appraisal ID is required.', 'Close', { duration: 2500 });
      return;
    }
    this.loading.set(true);
    this.nextStageResult = undefined;
    try {
      const next = await this.tester.previewNextStage(this.appraisalId);
      this.nextStageResult = next;
      if (!next) this.snack.open('No next stage (maybe terminal).', 'Close', { duration: 2500 });
    } catch (e: any) {
      this.snack.open(`Error previewing next stage: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async advance() {
    if (!this.appraisalId) {
      this.snack.open('Appraisal ID is required.', 'Close', { duration: 2500 });
      return;
    }
    if (!confirm(`Advance workflow for Appraisal ID ${this.appraisalId}?`)) return;

    this.loading.set(true);
    this.nextStageResult = undefined;
    this.result.set(null);
    try {
      const nextStageResult = await this.tester.advance(this.appraisalId, 'tester:advance');
      const stageName = typeof nextStageResult === 'string'
        ? nextStageResult
        : (nextStageResult as any)?.to_stage;

      this.snack.open(`Workflow advanced. New stage: ${stageName || '(unknown)'}`, 'OK', {
        duration: 3000,
      });
      this.nextStageResult = stageName;

      await this.check(); // refresh akses
    } catch (e: any) {
      this.snack.open(`Error advancing workflow: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }
}
