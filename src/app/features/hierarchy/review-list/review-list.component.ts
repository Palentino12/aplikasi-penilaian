import { Component, OnInit, inject, signal, computed, OnDestroy, ViewChild, AfterViewInit, effect } from '@angular/core';
import { CommonModule, DatePipe, DecimalPipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink, NavigationEnd } from '@angular/router';
import { Subscription } from 'rxjs';
import { filter } from 'rxjs/operators';
import { SelectionModel } from '@angular/cdk/collections';
import { MatCardModule } from '@angular/material/card';
import { MatTableDataSource, MatTableModule } from '@angular/material/table';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { MatSort, MatSortModule } from '@angular/material/sort';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatTooltipModule } from '@angular/material/tooltip';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { AdminService, PendingPlusOneRow } from '../../admin/admin.service';
import { RolesService } from '../../../core/roles.service';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';
import { AppraisalService } from '../../../core/appraisal.service';

@Component({
  selector: 'app-review-list',
  standalone: true,
  imports: [
    CommonModule, RouterLink, FormsModule, DatePipe, DecimalPipe,
    MatCardModule, MatTableModule, MatButtonModule, MatIconModule,
    MatProgressBarModule, MatSnackBarModule, MatFormFieldModule,
    MatInputModule, MatSelectModule, MatPaginatorModule, MatCheckboxModule,
    MatTooltipModule, MatDialogModule, MatSortModule
  ],
  templateUrl: './review-list.component.html',
  styleUrls: ['./review-list.component.scss']
})
export class ReviewListComponent implements OnInit, OnDestroy {
  private api   = inject(AdminService);
  private snack = inject(MatSnackBar);
  private appr  = inject(AppraisalService);
  private roles = inject(RolesService);
  private router = inject(Router);
  private dialog = inject(MatDialog);
  private navigationSubscription: Subscription;

  // UI state
  loading   = signal(true);
  error     = signal('');
  pageTitle = signal('Pending Reviews');

  isDeptHead = signal(false);
  isGroupHead = signal(false);
  isAdmin = signal(false);
  isCLevel = signal(false);

  dataSource = new MatTableDataSource<PendingPlusOneRow>([]);
  selection = new SelectionModel<PendingPlusOneRow>(true, []);

  @ViewChild(MatPaginator) paginator!: MatPaginator;
  @ViewChild(MatSort) sort!: MatSort;

  rawRows = signal<PendingPlusOneRow[]>([]);

  q = signal<string>('');
  statusFilter = signal<string>('');
  kindFilter   = signal<'all' | 'plan' | 'scoring'>('all');
  deptFilter   = signal<string>('');

  displayedColumns = ['select', 'employee', 'dept', 'period', 'total_score', 'calibrated_score', 'calibrated_note', 'submitted_at', 'actions'];

  statuses = computed(() =>
    [...new Set((this.rawRows() ?? []).map(r => r.status).filter(Boolean))].sort()
  );

  departments = computed(() =>
    [...new Set((this.rawRows() ?? []).map(r => r.employee_department).filter(Boolean))].sort()
  );

  constructor() {
    this.navigationSubscription = this.router.events.pipe(
      filter(event => event instanceof NavigationEnd)
    ).subscribe((event: any) => {
      if (event.urlAfterRedirects?.startsWith('/review/list')) {
        this.loadData();
      }
    });

    effect(() => {
      this.dataSource.data = this.filterData();
      this.selection.clear();
      if (this.paginator) this.paginator.firstPage();
    });
  }

  async ngOnInit() {
    await this.checkRoles();
    await this.loadData();
  }

  ngAfterViewInit() {
    this.dataSource.paginator = this.paginator;
    this.dataSource.sort = this.sort;
  }

  ngOnDestroy() { this.navigationSubscription.unsubscribe(); }

  async checkRoles() {
    const my = await this.roles.myRoles();
    this.isAdmin.set(my.includes('admin'));
    this.isGroupHead.set(my.includes('groupHead'));
    this.isDeptHead.set(my.includes('deptHead'));
    this.isCLevel.set(my.includes('cLevel'));
  }

  async loadData() {
    this.loading.set(true);
    this.selection.clear();
    try {
      if (this.isAdmin())            this.pageTitle.set('Final Review');
      else if (this.isCLevel())      this.pageTitle.set('Directorate Review');
      else if (this.isGroupHead())   this.pageTitle.set('Group Review');
      else if (this.isDeptHead())    this.pageTitle.set('Department Review');

      const data = await this.api.hierarchyListAllPending();
      this.rawRows.set(data ?? []);
      this.error.set('');
    } catch (e:any) {
      const msg = e?.message ?? 'Failed to load pending reviews.';
      this.error.set(msg);
    } finally {
      this.loading.set(false);
    }
  }

  async reload() {
    await this.loadData();
  }

  private filterData() {
    const q = this.q().toLowerCase();
    const st = this.statusFilter();
    const kd = this.kindFilter();
    const dp = this.deptFilter();

    return (this.rawRows() ?? []).filter(r => {
      const matchesQ =
        !q ||
        (r.employee_name || '').toLowerCase().includes(q) ||
        (r.employee_position || '').toLowerCase().includes(q) ||
        (r.period_label || '').toLowerCase().includes(q);

      const matchesStatus = !st || r.status === st;
      const matchesKind = kd === 'all' || r.kind === kd;
      const matchesDept = !dp || r.employee_department === dp;

      return matchesQ && matchesStatus && matchesKind && matchesDept;
    });
  }

  isAllSelected() {
    const numSelected = this.selection.selected.length;
    const numRows = this.dataSource.data.length;
    return numSelected === numRows;
  }

  toggleAllRows() {
    if (this.isAllSelected()) {
      this.selection.clear();
      return;
    }
    this.selection.select(...this.dataSource.data);
  }

  async onCalibrationChange(row: PendingPlusOneRow, type: 'score' | 'note', event: any) {
    const val = event.target.value;

    // Logic Validasi
    if (type === 'score') {
      let num = val ? Number(val) : null;

      if (num !== null) {
        if (num < 1) num = 1;
        if (num > 5) num = 5;
        if (Number(val) !== num) event.target.value = num;
      }
      row.calibrated_score = num;
    }

    // Update note
    if (type === 'note') row.calibrated_note = val;

    try {
      await this.api.updateCalibration(
        row.appraisal_id,
        row.calibrated_score ?? null,
        row.calibrated_note ?? null
      );
      this.snack.open('Saved.', 'OK', { duration: 1000 });
    } catch (e: any) {
      this.snack.open('Failed to save.', 'Close');
    }
  }

  /** ACTIONS */

  async onApprove(row: PendingPlusOneRow) {
    const ref = this.dialog.open(ConfirmComponent, {
      data: {
        title: 'Approve Appraisal',
        message: `Approve appraisal for <b>${row.employee_name}</b>?`,
        confirmText: 'Approve', color: 'primary'
      }
    });
    if (await ref.afterClosed().toPromise()) {
      await this.processAction([row], 'approve');
    }
  }

  async onReturn(row: PendingPlusOneRow) {
    // Note: Return butuh alasan, di list view kita kasih default reason atau prompt
    const reason = prompt(`Reason for returning ${row.employee_name}'s appraisal:`);
    if (reason === null) return;
    if (!reason.trim()) {
      this.snack.open('Reason is required to return.', 'Close');
      return;
    }

    await this.processAction([row], 'request_changes', reason);
  }

  async onBulkApprove() {
    const selected = this.selection.selected;
    if (!selected.length) return;

    const ref = this.dialog.open(ConfirmComponent, {
      data: {
        title: 'Bulk Approve',
        message: `Approve <b>${selected.length}</b> selected appraisals?`,
        confirmText: 'Approve All', color: 'primary'
      }
    });
    if (await ref.afterClosed().toPromise()) {
      await this.processAction(selected, 'approve');
    }
  }

  async onBulkReturn() {
     const selected = this.selection.selected;
    if (!selected.length) return;

    const reason = prompt(`Reason for returning ${selected.length} appraisals:`);
    if (reason === null) return;
    if (!reason.trim()) {
      this.snack.open('Reason is required.', 'Close');
      return;
    }

    await this.processAction(selected, 'request_changes', reason);
  }

   private async processAction(rows: PendingPlusOneRow[], decision: 'approve'|'request_changes', note?: string) {
    this.loading.set(true);
    let success = 0;
    let fail = 0;
    for (const r of rows) {
      try {
        await this.appr.advanceWorkflow(r.appraisal_id, note ?? 'Bulk Action', { decision });
        success++;
      } catch (e) {
        console.error(e);
        fail++;
      }
    }

    this.snack.open(`Processed: ${success} success, ${fail} failed.`, 'OK', { duration: 4000 });
    await this.reload();
  }
}
