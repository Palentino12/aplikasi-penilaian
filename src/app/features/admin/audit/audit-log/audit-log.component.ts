import { Component, OnInit, inject, signal, ViewChild, AfterViewInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { MatTableModule, MatTableDataSource } from '@angular/material/table';
import { MatIconModule } from '@angular/material/icon';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { DynConfigService, AuditRow } from '../../dyn-config/dyn-config.service';
import { SupabaseClient } from '@supabase/supabase-js';

@Component({
  standalone: true,
  selector: 'app-audit-log',
  imports: [
    CommonModule, FormsModule, DatePipe,
    MatCardModule, MatFormFieldModule, MatInputModule,
    MatButtonModule, MatTableModule, MatIconModule, MatPaginatorModule
  ],
  template: `
  <div class="page audit-page">
    <mat-card class="page-header-card">
      <h1 class="page-title">Workflow Audit Log</h1>
    </mat-card>

    <mat-card class="filter-card">
      <form (ngSubmit)="load()" class="filter-form">
        <mat-form-field appearance="outline">
          <mat-label>Appraisal ID</mat-label>
          <input matInput [(ngModel)]="filters.appraisalId" name="appraisalId" type="number" placeholder="e.g. 123" />
        </mat-form-field>

        <mat-form-field appearance="outline">
          <mat-label>From Date</mat-label>
          <input matInput type="date" [(ngModel)]="filters.from" name="from" />
        </mat-form-field>

        <mat-form-field appearance="outline">
          <mat-label>To Date</mat-label>
          <input matInput type="date" [(ngModel)]="filters.to" name="to" />
        </mat-form-field>

        <div class="actions">
          <button mat-raised-button color="primary" type="submit">
            <mat-icon>search</mat-icon> Load
          </button>
        </div>
      </form>
    </mat-card>

    <div class="table-wrap mat-elevation-z4">
      <table mat-table [dataSource]="dataSource">

        <ng-container matColumnDef="appraisal_id">
          <th mat-header-cell *matHeaderCellDef> Appraisal </th>
          <td mat-cell *matCellDef="let r"> #{{ r.appraisal_id }} </td>
        </ng-container>

        <ng-container matColumnDef="transition">
          <th mat-header-cell *matHeaderCellDef> Transition </th>
          <td mat-cell *matCellDef="let r">
            <div class="transition-cell">
              <span class="badge from">{{ r.from_stage || 'Start' }}</span>
              <mat-icon>arrow_right_alt</mat-icon>
              <span class="badge to">{{ r.to_stage || 'End' }}</span>
            </div>
          </td>
        </ng-container>

        <ng-container matColumnDef="note">
          <th mat-header-cell *matHeaderCellDef> Note </th>
          <td mat-cell *matCellDef="let r" class="note-cell"> {{ r.note || '—' }} </td>
        </ng-container>

        <ng-container matColumnDef="acted_at">
          <th mat-header-cell *matHeaderCellDef> Time </th>
          <td mat-cell *matCellDef="let r">
            {{ r.acted_at | date:'dd MMM yyyy, HH:mm' }}
          </td>
        </ng-container>

        <ng-container matColumnDef="acted_by">
          <th mat-header-cell *matHeaderCellDef> By </th>
          <td mat-cell *matCellDef="let r">
            <div class="user-cell">
              <span class="name">{{ getUserName(r.acted_by) }}</span>
              </div>
          </td>
        </ng-container>

        <tr mat-header-row *matHeaderRowDef="displayedColumns"></tr>
        <tr mat-row *matRowDef="let row; columns: displayedColumns;"></tr>

        <tr class="mat-row" *matNoDataRow>
          <td class="mat-cell empty-state" [attr.colspan]="displayedColumns.length">
            No audit logs found.
          </td>
        </tr>
      </table>
      <mat-paginator [pageSizeOptions]="[10, 20]" showFirstLastButtons></mat-paginator>
    </div>
  </div>
  `,
  styles: [`
    .page { padding: 16px; display: flex; flex-direction: column; gap: 16px; }
    .page-header-card { padding: 12px 16px; }
    .page-title { margin: 0; font-size: 20px; font-weight: 700; }

    .filter-card { padding: 16px; }
    .filter-form {
      display: flex; flex-wrap: wrap; gap: 12px; align-items: center;
      mat-form-field { flex: 1 1 150px; margin-bottom: -16px; }
      .actions { margin-left: auto; }
    }

    .table-wrap {
      overflow-x: auto;
      border-radius: 8px;
      background: white;
    }
    table { width: 100%; min-width: 900px; }

    .transition-cell { display: flex; align-items: center; gap: 6px; font-size: 12px; }
    .badge { padding: 2px 8px; border-radius: 4px; background: #f1f5f9; border: 1px solid #e2e8f0; font-family: monospace;}
    .badge.from { color: #64748b; }
    .badge.to { color: #0f172a; font-weight: 600; background: #e0f2fe; border-color: #bae6fd; }

    .note-cell { max-width: 300px; white-space: normal; line-height: 1.4; }

    .user-cell { display: flex; flex-direction: column; }
    .user-cell .name { font-weight: 600; font-size: 13px; }
    .user-cell .uuid { font-size: 10px; color: #94a3b8; font-family: monospace; }

    .empty-state { text-align: center; padding: 40px; color: #94a3b8; font-style: italic; }
  `]
})
export class AuditLogComponent implements OnInit {
  private api = inject(DynConfigService);
  private sb = inject(SupabaseClient); // Inject Supabase untuk fetch user map

  dataSource = new MatTableDataSource<AuditRow>([]); // Ganti rows signal dengan DataSource
  @ViewChild(MatPaginator) paginator!: MatPaginator;

  filters = {
    appraisalId: null as number | null,
    from: '',
    to: ''
  };
  userMap = new Map<string, string>(); // Cache UUID -> Name

  displayedColumns = ['appraisal_id', 'transition', 'note', 'acted_at', 'acted_by'];

  constructor(){ }

  ngOnInit() {
    this.load();
    this.loadUserMap();
  }
  ngAfterViewInit() {
    this.dataSource.paginator = this.paginator;
  }

  async load(){
    const data = await this.api.listAudit({ appraisalId: this.filters.appraisalId ?? null,
      from: this.filters.from || undefined,
      to: this.filters.to || undefined });
    this.dataSource.data = data;
  }

  // Fetch mapping UUID (auth_user_id) -> Name dari tabel User
  async loadUserMap() {
    const { data } = await this.sb
      .from('User')
      .select('auth_user_id, name');

    if (data) {
      data.forEach((u: any) => {
        if (u.auth_user_id) {
          this.userMap.set(u.auth_user_id, u.name || 'Unknown');
        }
      });
    }
  }

  getUserName(uuid: string | null): string {
    if (!uuid) return 'System';
    return this.userMap.get(uuid) || 'Unknown User';
  }
}
